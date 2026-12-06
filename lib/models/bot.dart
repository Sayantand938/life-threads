/// A conversation partner listed in the sidebar. Only the identity is modelled
/// for now; behaviour comes later.
class Bot {
  const Bot({required this.name, required this.tagline});

  final String name;
  final String tagline;

  /// Avatar letter, e.g. "T" for "Time Tracker Bot".
  String get initial => name[0];
}
