import '../../entities/taxonomy.dart';
import '../../repositories/session_store.dart';
import 'command_words.dart';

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
