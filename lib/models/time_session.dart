/// One tracked span, as stored. `end` is null while the session is running.
class TimeSession {
  const TimeSession({
    this.id,
    required this.label,
    required this.start,
    this.end,
    this.category,
    this.tags = const [],
  });

  /// Database row id; null for a session that has not been stored.
  final int? id;
  final String label;
  final DateTime start;
  final DateTime? end;

  /// `@category` name, when the session has one.
  final String? category;

  /// `#tag` names, alphabetical.
  final List<String> tags;

  bool get isRunning => end == null;

  /// Running sessions are measured up to [now].
  Duration durationAt(DateTime now) {
    final span = (end ?? now).difference(start);
    return span.isNegative ? Duration.zero : span;
  }
}
