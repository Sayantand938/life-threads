import '../../../core/formatting/bot_text.dart';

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
