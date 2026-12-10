import 'dart:convert';

import 'reply_card.dart';

/// The list a bot puts in a reply: one [ReplyCard] per entry and, when the list
/// has one, a total under a rule.
class ReplyList {
  const ReplyList(
    this.cards, {
    required this.bot,
    this.date,
    this.range,
    this.summary,
    this.footer,
  });

  final List<ReplyCard> cards;

  /// The bot that produced the list, e.g. `time_tracker`.
  final String bot;

  /// The day the list covers, `YYYY-MM-DD`; a todo list has no day.
  final String? date;

  /// The span a summary covers, `2026-12-01..2026-12-06`; a list of one day
  /// uses [date] instead.
  final String? range;

  /// The numbers the cards add up to: minutes, income and expense, a count.
  final Map<String, Object?>? summary;

  final ReplyCard? footer;

  /// What the copy button hands the clipboard: the day, its totals and every
  /// entry with its own fields, so a model can read the numbers rather than
  /// parse the picture.
  Map<String, Object?> toJson() => {
    'bot': bot,
    'date': date,
    'range': ?range,
    'summary': ?summary,
    'entries': [for (final card in cards) card.toJson()],
  };

  /// [toJson] indented, the way it goes on the clipboard.
  String get json => const JsonEncoder.withIndent('  ').convert(toJson());
}
