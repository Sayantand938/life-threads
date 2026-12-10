/// One entry in a bot's list reply. The title wraps as far as it needs on the
/// left, the entry's figure stays pinned top-right, and the badges under the
/// title — [meta] first, then `@category` and every `#tag` — wrap onto new lines
/// on a narrow phone.
///
/// [data] carries the same entry as plain fields (minutes, amounts, timestamps)
/// so `/list` can hand the day to a model as JSON as well as draw it.
class ReplyCard {
  const ReplyCard(
    this.title, {
    this.figure,
    this.meta = const [],
    this.category,
    this.tags = const [],
    this.data = const {},
  });

  /// The point of the entry: a task, a session label, a transaction label.
  final String title;

  /// Right-aligned on the title's line when the entry has one: a duration, an
  /// amount, or a status.
  final String? figure;

  /// The badges before the labels, already formatted: the day's clock range,
  /// a todo's id.
  final List<String> meta;

  /// The `@category` name without its sigil, when the entry has one.
  final String? category;

  /// The `#tag` names without their sigil.
  final List<String> tags;

  /// The unformatted fields of the entry, merged into its JSON object.
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {
    'title': title,
    'figure': ?figure,
    'category': category,
    'tags': tags,
    ...data,
  };
}
