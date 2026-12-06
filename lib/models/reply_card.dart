/// One entry in a bot's list reply. Two lines at most: what the entry is on the
/// left with its figure on the right, then the details muted underneath — so it
/// reads the same in a chat column on a phone as on a wide window.
class ReplyCard {
  const ReplyCard(this.title, {this.figure, this.meta = const []});

  /// The point of the entry: a task, a session label, a transaction label.
  final String title;

  /// Right-aligned on the title's line when the entry has a number: a duration
  /// or an amount.
  final String? figure;

  /// The muted second line, already formatted: the day's time, `@category` and
  /// `#tags`.
  final List<String> meta;
}

/// The list a bot puts in a reply: one [ReplyCard] per entry and, when the list
/// has one, a total under a rule.
class ReplyList {
  const ReplyList(this.cards, {this.footer});

  final List<ReplyCard> cards;
  final ReplyCard? footer;
}
