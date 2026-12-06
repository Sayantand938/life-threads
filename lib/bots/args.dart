import 'bot_engine.dart';
import 'bot_text.dart';
import '../config/app_config.dart';
import '../data/session_store.dart';
import '../models/models.dart';

/// The words of a command's argument string, empty ones dropped.
List<String> wordsOf(String args) =>
    args.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

/// One argument string split into what a bot needs: the plain [words] (the
/// label or task), and the `#tag` / `@category` names written inline.
typedef Marks = ({
  List<String> words,
  List<String> tags,
  List<String> categories,
});

Marks parseMarks(String args) {
  final words = <String>[];
  final tags = <String>[];
  final categories = <String>[];
  for (final word in wordsOf(args)) {
    if (word.length > 1 && word.startsWith('#')) {
      tags.add(word.substring(1));
    } else if (word.length > 1 && word.startsWith('@')) {
      categories.add(word.substring(1));
    } else {
      words.add(word);
    }
  }
  return (words: words, tags: tags, categories: categories);
}

/// The ids behind the marks, creating any label the store does not know yet.
///
/// `@abc` is a category and `#def` a tag; the user wrote them, so they exist —
/// refusing the entry over a name it has never seen cost more than the name did.
/// [created] lists what this call invented (`#def`), so the reply can say so.
/// The caller rejects more than one `@category` before asking.
({List<int> tagIds, int? categoryId, List<String> created}) resolveMarks(
  SessionStore store,
  Marks marks,
) {
  final created = <String>[];

  int ensure(Taxonomy kind, String name) {
    // Collate nocase in the table, so `@Work` finds `@work` and no second row
    // is written for a name that differs only in case.
    final existing = store.label(kind, name);
    if (existing != null) return existing.id;
    final added = store.addLabel(kind, name);
    created.add('${kind.sigil}${added.name}');
    return added.id;
  }

  return (
    tagIds: [for (final name in marks.tags) ensure(Taxonomy.tag, name)],
    categoryId: marks.categories.isEmpty
        ? null
        : ensure(Taxonomy.category, marks.categories.single),
    created: created,
  );
}

/// " — created #def, @abc" for the labels a command invented, or nothing.
String createdNote(List<String> created) =>
    created.isEmpty ? '' : ' — created ${created.join(', ')}';

/// The ids behind labels that already exist. Restoring an entry names the
/// labels it carried; unlike [resolveMarks] this must not invent one, because
/// nobody just typed it.
({List<int> tagIds, int? categoryId}) existingMarks(
  SessionStore store, {
  String? category,
  List<String> tags = const [],
}) => (
  tagIds: [
    for (final tag in tags)
      if (store.label(Taxonomy.tag, tag) case final label?) label.id,
  ],
  categoryId: switch (category) {
    final name? => store.label(Taxonomy.category, name)?.id,
    null => null,
  },
);

/// `/undo` in every bot: the last destructive action, or nothing. The closure
/// already refuses (a `/stop` cannot be undone under a running timer), which is
/// the one case where the reply is not about the undo itself.
BotReply undoLast(SessionStore store) {
  final last = store.undo.take();
  if (last == null) return const BotReply('Nothing to undo.');
  final done = last.restore();
  if (done == null) {
    return const BotReply('Something is running — /stop it first.');
  }
  return BotReply('Undid ${last.what} — $done.', icon: AppConfig.undoIcon);
}

/// What `/list` narrows to: the `#tag` / `@category` [terms], whether matching
/// any of them is enough ([any], from the `or` keyword — the last `and`/`or`
/// word wins), and the [rest] of the words, which is the day or the scope.
///
/// A lone `#` or `@` names nothing, so it is dropped: it must not turn a day
/// into "no day" and empty the list.
typedef Filters = ({List<String> terms, bool any, List<String> rest});

Filters filtersOf(List<String> words) {
  final terms = <String>[];
  final rest = <String>[];
  var any = false;
  for (final word in words) {
    final lower = word.toLowerCase();
    if (lower == 'and' || lower == 'or') {
      any = lower == 'or';
    } else if (word.length > 1 &&
        (word.startsWith('#') || word.startsWith('@'))) {
      terms.add(word);
    } else if (word != '#' && word != '@') {
      rest.add(word);
    }
  }
  return (terms: terms, any: any, rest: rest);
}

/// True when an entry carrying [category] and [tags] passes the filter: every
/// term, or — with `or` — any one of them.
bool matchesMarks(
  String? category,
  List<String> tags,
  List<String> terms, {
  required bool any,
}) {
  if (terms.isEmpty) return true;
  bool hit(String term) {
    final name = term.substring(1).toLowerCase();
    if (term.startsWith('@')) return category?.toLowerCase() == name;
    return tags.any((tag) => tag.toLowerCase() == name);
  }

  return any ? terms.any(hit) : terms.every(hit);
}

/// " · #focus or @work" for the header of a filtered list; empty without terms.
String filterNote(Filters filters) => filters.terms.isEmpty
    ? ''
    : ' · ${filters.terms.join(filters.any ? ' or ' : ' and ')}';

/// One line for a `/list` day or range that cannot be read, shared by the bots.
const dayUsage =
    'I read days as today, yesterday or YYYY-MM-DD — or a range like '
    '2026-12-01..07, up to 31 days.';

/// The span a `/list` covers: one day, or `from..to` inclusive, with [to] the
/// start of the day after the last. Null when it is not a day or a range, when
/// the range runs backwards, or when it is longer than 31 days — a list is one
/// reply per day, so a typo must not fill the chat.
({DateTime from, DateTime to})? parseDays(String args, DateTime now) {
  final text = args.trim().toLowerCase();
  final parts = text.split('..');
  if (parts.length == 1) {
    final day = parseDay(text, now);
    return day == null ? null : (from: day, to: _tomorrow(day));
  }
  // half a range names no span, and an empty side reads as "today" otherwise
  if (parts.length != 2 || parts.any((part) => part.isEmpty)) return null;

  final from = parseDay(parts.first, now);
  if (from == null) return null;
  final last = _lastDay(parts.last, from, now);
  if (last == null || last.isBefore(from)) return null;
  if (last.isAfter(DateTime(from.year, from.month, from.day + 30))) {
    return null;
  }
  return (from: from, to: _tomorrow(last));
}

/// The day after [day], by the calendar, so a DST change cannot shift it.
DateTime _tomorrow(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// The right end of a range: a full date, or a bare day number in [from]'s
/// month (`2026-12-01..07`).
DateTime? _lastDay(String text, DateTime from, DateTime now) {
  final bare = RegExp(r'^(\d{1,2})$').firstMatch(text);
  if (bare == null) return parseDay(text, now);
  final day = int.parse(bare[1]!);
  final date = DateTime(from.year, from.month, day);
  return date.day == day ? date : null;
}

/// "Nothing tracked today yet." / "Nothing tracked from A to B.", with the
/// bot's own verb (tracked, recorded).
String nothingIn(
  ({DateTime from, DateTime to}) range,
  DateTime now,
  String verb,
) {
  final last = DateTime(range.to.year, range.to.month, range.to.day - 1);
  if (!BotText.sameDay(range.from, last)) {
    return 'Nothing $verb from ${BotText.day(range.from)} to '
        '${BotText.day(last)}.';
  }
  return BotText.sameDay(range.from, now)
      ? 'Nothing $verb today yet.'
      : 'Nothing $verb on ${BotText.day(range.from)}.';
}

/// `today`, `yesterday` or `YYYY-MM-DD`; null when [args] is not a day.
DateTime? parseDay(String args, DateTime now) {
  final text = args.trim().toLowerCase();
  final today = BotText.dayStart(now);
  if (text.isEmpty || text == 'today') return today;
  if (text == 'yesterday') {
    return DateTime(today.year, today.month, today.day - 1);
  }

  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  // DateTime rolls 2026-02-31 into March, so check it round-trips
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// Where an amount stops: ₹10,000,000,000 in minor units. Anything beyond it is
/// a typo, and multiplying it by 100 would overflow the int and wrap negative.
const _maxMinor = 1000000000000;

/// "12", "12.5", "12.50" as minor units (cents/paise); null for anything else,
/// for zero, and for more than [_maxMinor], so a misread amount is never
/// recorded.
int? parseAmount(String text) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final units = int.tryParse(match[1]!);
  // the ceiling is checked before the ×100, which would otherwise wrap
  if (units == null || units > _maxMinor ~/ 100) return null;
  final minor = units * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  return minor == 0 || minor > _maxMinor ? null : minor;
}
