import '../config/app_config.dart';
import '../data/session_store.dart';
import '../models/models.dart';
import 'args.dart';
import 'bot_engine.dart';
import 'bot_text.dart';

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
      '/list [day] [#tag|@category…] [and|or]',
      "a day's entries",
    ),
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'income': (args, now) => [_record(TransactionKind.income, args, now)],
    'expense': (args, now) => [_record(TransactionKind.expense, args, now)],
    'list': (args, now) => _list(args, now),
  };

  @override
  String get helpNote =>
      'Amounts are plain numbers, e.g. 12.50. A #tag or @category is created\n'
      'the first time you write it (/tag add and /category add still work).\n'
      '/list reads a day and filters it:\n'
      '/list #focus @work and — both; or — either.';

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
          ? AppConfig.incomeIcon
          : AppConfig.expenseIcon,
    );
  }

  List<BotReply> _list(String args, DateTime now) {
    final filters = filtersOf(wordsOf(args));
    final day = parseDay(filters.rest.join(' '), now);
    if (day == null) {
      return const [BotReply('I read days as today, yesterday or YYYY-MM-DD.')];
    }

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
    if (entries.isEmpty) {
      return [
        BotReply(
          BotText.sameDay(day, now)
              ? 'Nothing recorded today yet.'
              : 'Nothing recorded on ${BotText.day(day)}.',
        ),
      ];
    }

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
          meta: [BotText.clock(entry.at)],
          category: entry.category,
          tags: entry.tags,
          data: {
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
