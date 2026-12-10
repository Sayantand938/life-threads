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
