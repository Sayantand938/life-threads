import '../../core/config/app_config.dart';
import '../repositories/finance_store.dart';
import '../repositories/session_store.dart';
import '../entities/entities.dart';
import 'parsing/parsing.dart';
import 'bot_engine.dart';
import '../../core/formatting/bot_text.dart';

/// The Finance Tracker Bot: money in, money out, and a day's entries.
///
/// Amounts are written plainly (12, 12.5, 12.50) and stored in minor units, so
/// a total never drifts. Both entry commands take the same trailing marks as
/// `/start`: one `@category`, any number of `#tags`, created on the spot when
/// they are new.
class FinanceBot extends BotEngine {
  FinanceBot(this._store);

  final SessionStore _store;

  @override
  String get title => 'Finance Tracker';

  @override
  List<BotCommand> get commands => const [
    BotCommand(
      'income',
      '/income <amount> <label> [@category] [#tag…]',
      'record money in',
    ),
    BotCommand(
      'expense',
      '/expense <amount> <label> [@category] [#tag…]',
      'record money out',
    ),
    BotCommand(
      'list',
      '/list [day|from..to] [#tag|@category…] [and|or]',
      "a day's entries",
    ),
    BotCommand('summary', '/summary [week|month]', 'totals by category'),
    BotCommand(
      'edit',
      '/edit <id> [income|expense] <amount> <label> [@category] [#tag…]',
      "fix an entry's amount, kind and marks",
    ),
    BotCommand('rm', '/rm <id>', 'delete an entry'),
    BotCommand('undo', '/undo', 'put back the last delete or edit'),
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'income': (args, now) => [_record(TransactionKind.income, args, now)],
    'expense': (args, now) => [_record(TransactionKind.expense, args, now)],
    'list': (args, now) => _list(args, now),
    'summary': (args, now) => [_summary(args, now)],
    'edit': (args, _) => [_edit(args)],
    'rm': (args, _) => [_rm(args)],
    'undo': (_, _) => [undoLast(_store)],
  };

  @override
  String get helpNote =>
      'Amounts are plain numbers, e.g. 12.50. A #tag or @category is created\n'
      'the first time you write it (/tag add and /category add still work).\n'
      '/list reads a day or a range and filters it:\n'
      '/list #focus @work and — both; or — either.\n'
      'Ids come from /list: /edit <id> <amount> <label> fixes an entry, and\n'
      '/rm <id> deletes one. /undo puts back the last delete or edit, and\n'
      '/summary adds this week or month up by category.';

  BotReply _record(TransactionKind kind, String args, DateTime now) {
    final words = wordsOf(args);
    final amount = words.isEmpty ? null : parseAmount(words.first);
    if (amount == null) {
      return BotReply(
        'Usage: /${kind.name} <amount> <label> [@category] [#tag…]',
      );
    }

    final marks = parseMarks(
      args.substring(args.indexOf(words.first) + words.first.length),
    );
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per entry — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }
    final resolved = resolveMarks(_store, marks);

    final label = marks.words.isEmpty ? 'untitled' : marks.words.join(' ');
    final entry = _store.finance.add(
      kind,
      amount,
      label,
      now,
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    return BotReply(
      'Recorded ${BotText.money(entry.amount)} ${kind.name} '
      '"${entry.label}"${BotText.marks(entry.category, entry.tags)}'
      '${createdNote(resolved.created)}.',
      icon: kind == TransactionKind.income
          ? ReplyIcon.income
          : ReplyIcon.expense,
    );
  }

  /// `/edit <id> [income|expense] <amount> <label> [@category] [#tag…]`
  /// replaces an entry's figures; the date stays, so a correction cannot move
  /// money to another day's total. The kind is kept unless one is written.
  BotReply _edit(String args) {
    final words = wordsOf(args);
    if (words.isEmpty) {
      return const BotReply(
        'Usage: /edit <id> <amount> <label> — /list shows the ids.',
      );
    }
    final id = int.tryParse(words.first);
    final entry = id == null ? null : _store.finance.find(id);
    if (entry == null) {
      return BotReply('No entry "${words.first}". /list shows the ids.');
    }

    final rest = words.skip(1).toList();
    var kind = entry.kind;
    if (rest.isNotEmpty &&
        (rest.first.toLowerCase() == 'income' ||
            rest.first.toLowerCase() == 'expense')) {
      kind = TransactionKind.values.byName(rest.removeAt(0).toLowerCase());
    }
    final amount = rest.isEmpty ? null : parseAmount(rest.first);
    if (amount == null) {
      return BotReply(
        'Usage: /edit ${entry.id} [income|expense] <amount> <label> '
        '[@category] [#tag…]',
      );
    }

    final marks = parseMarks(rest.skip(1).join(' '));
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per entry — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }
    final resolved = resolveMarks(_store, marks);

    final label = marks.words.isEmpty ? 'untitled' : marks.words.join(' ');
    _store.finance.update(
      entry.id!,
      kind,
      amount,
      label,
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    // recorded only after the write, so a refused edit cannot be "undone"
    _store.undo.record('/edit #${entry.id}', () {
      final old = existingMarks(
        _store,
        category: entry.category,
        tags: entry.tags,
      );
      _store.finance.update(
        entry.id!,
        entry.kind,
        entry.amount,
        entry.label,
        categoryId: old.categoryId,
        tagIds: old.tagIds,
      );
      return '#${entry.id} is back to "${entry.label}"';
    });
    final updated = _store.finance.find(entry.id!)!;
    return BotReply(
      'Updated #${updated.id} — ${BotText.money(updated.signedAmount)} '
      '${updated.kind.name} "${updated.label}"'
      '${BotText.marks(updated.category, updated.tags)}'
      '${createdNote(resolved.created)}.',
      icon: updated.kind == TransactionKind.income
          ? ReplyIcon.income
          : ReplyIcon.expense,
    );
  }

  BotReply _rm(String args) {
    final text = args.trim();
    if (text.isEmpty) {
      return const BotReply('Usage: /rm <id> — /list shows the ids.');
    }
    final id = int.tryParse(text);
    final entry = id == null ? null : _store.finance.find(id);
    if (entry == null) {
      return BotReply('No entry $text. /list shows the ids.');
    }
    _store.finance.remove(entry.id!);
    _store.undo.record('/rm "${entry.label}"', () {
      final marks = existingMarks(
        _store,
        category: entry.category,
        tags: entry.tags,
      );
      final back = _store.finance.add(
        entry.kind,
        entry.amount,
        entry.label,
        entry.at,
        categoryId: marks.categoryId,
        tagIds: marks.tagIds,
      );
      return 'back as #${back.id}';
    });
    return BotReply(
      'Deleted #${entry.id} — ${BotText.money(entry.signedAmount)} '
      '${entry.kind.name} "${entry.label}"'
      '${BotText.marks(entry.category, entry.tags)} '
      '(${BotText.clock(entry.at)}).',
      icon: ReplyIcon.discard,
    );
  }

  /// `/summary [week|month]` adds the ledger up by category. Week is the
  /// current one from Monday, month the current calendar month; both run
  /// to the end of today, so today's entries count however the clock was
  /// set when they (or this) landed. Money that belongs to no category is
  /// its own `—` row.
  BotReply _summary(String args, DateTime now) {
    final scope = args.trim().toLowerCase();
    final month = scope == 'month';
    if (!month && scope.isNotEmpty && scope != 'week') {
      return const BotReply('Usage: /summary [week|month]');
    }

    final from = month
        ? DateTime(now.year, now.month)
        : DateTime(now.year, now.month, now.day - (now.weekday - 1));
    // totals is [from, to): ending at `now` itself would drop an entry
    // timestamped exactly now (a test with a fixed clock, or a summary
    // asked in the same instant as the entry) — so run to tomorrow.
    final totals = _store.finance.totals(
      from,
      DateTime(now.year, now.month, now.day + 1),
    );
    final label = month ? 'month' : 'week';
    if (totals.isEmpty) return BotReply('Nothing recorded this $label.');

    final byCategory = <String, ({int income, int expense})>{};
    var income = 0;
    var expense = 0;
    for (final row in totals) {
      final sum = byCategory[row.category] ?? (income: 0, expense: 0);
      if (row.kind == TransactionKind.income) {
        income += row.minor;
        byCategory[row.category] = (
          income: sum.income + row.minor,
          expense: sum.expense,
        );
      } else {
        expense += row.minor;
        byCategory[row.category] = (
          income: sum.income,
          expense: sum.expense + row.minor,
        );
      }
    }

    final range = '${BotText.day(from)}..${BotText.day(now)}';
    return BotReply(
      'This $label — $range',
      list: ReplyList(
        [
          for (final MapEntry(key: category, value: sum) in byCategory.entries)
            ReplyCard(
              category,
              figure: BotText.money(sum.income - sum.expense),
              meta: [
                'In ${BotText.money(sum.income)}',
                'Out ${BotText.money(sum.expense)}',
              ],
              category: category == FinanceStore.uncategorised
                  ? null
                  : category,
              data: {
                'income_minor': sum.income,
                'expense_minor': sum.expense,
                'net_minor': sum.income - sum.expense,
                'currency': AppConfig.currency,
              },
            ),
        ],
        bot: 'finance_tracker',
        range: range,
        summary: {
          'scope': label,
          'income': BotText.money(income),
          'expense': BotText.money(expense),
          'net': BotText.money(income - expense),
          'income_minor': income,
          'expense_minor': expense,
        },
        footer: ReplyCard('Net', figure: BotText.money(income - expense)),
      ),
    );
  }

  List<BotReply> _list(String args, DateTime now) {
    final filters = filtersOf(wordsOf(args));
    final range = parseDays(filters.rest.join(' '), now);
    if (range == null) return const [BotReply(dayUsage)];

    // one plate per day: a range fills the chat with replies, not one merged
    // list, so every day keeps its own total
    final replies = <BotReply>[];
    for (
      var day = range.from;
      day.isBefore(range.to);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      replies.addAll(_day(day, filters, now));
    }
    if (replies.isEmpty) {
      return [BotReply(nothingIn(range, now, 'recorded'))];
    }
    return replies;
  }

  /// One day of cards with its In/Out line. Empty when the day has nothing.
  List<BotReply> _day(DateTime day, Filters filters, DateTime now) {
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    final entries = [
      for (final entry in _store.finance.between(day, dayEnd))
        if (matchesMarks(
          entry.category,
          entry.tags,
          filters.terms,
          any: filters.any,
        ))
          entry,
    ];
    if (entries.isEmpty) return const [];

    var income = 0;
    var expense = 0;
    final cards = <ReplyCard>[];
    for (final entry in entries) {
      if (entry.kind == TransactionKind.income) {
        income += entry.amount;
      } else {
        expense += entry.amount;
      }
      cards.add(
        ReplyCard(
          entry.label,
          figure: BotText.money(entry.signedAmount),
          meta: ['#${entry.id}', BotText.clock(entry.at)],
          category: entry.category,
          tags: entry.tags,
          data: {
            'id': entry.id,
            'kind': entry.kind.name,
            'amount_minor': entry.signedAmount,
            'currency': AppConfig.currency,
            'at': entry.at.toIso8601String(),
          },
        ),
      );
    }

    return [
      BotReply(
        '${BotText.day(day)}${filterNote(filters)}',
        list: ReplyList(
          cards,
          bot: 'finance_tracker',
          date: BotText.day(day),
          summary: {
            'income': BotText.money(income),
            'expense': BotText.money(expense),
            'net': BotText.money(income - expense),
            'income_minor': income,
            'expense_minor': expense,
          },
          footer: ReplyCard('Net', figure: BotText.money(income - expense)),
        ),
      ),
      BotReply('In ${BotText.money(income)} · Out ${BotText.money(expense)}'),
    ];
  }
}
