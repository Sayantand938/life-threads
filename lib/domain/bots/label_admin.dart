import '../repositories/session_store.dart';
import '../entities/entities.dart';
import 'parsing/parsing.dart';
import 'bot_command.dart';

/// `/tag` and `/category`: the `#tag` / `@category` registry is shared by all
/// three bots, so its admin command lives here and not inside the one bot that
/// happens to advertise it. The Time Tracker declares [labelCommands] and
/// routes both to [manageLabels].
///
/// Labels are managed by id, so a rename follows every past entry. A delete
/// drops the link only: the entries keep their data.
const labelCommands = <BotCommand>[
  BotCommand('tag', '/tag <list|add|rename|delete> [name]', 'manage #tags'),
  BotCommand(
    'category',
    '/category <list|add|rename|delete> [name]',
    'manage @categories',
  ),
];

/// The reply to `/tag …` or `/category …`.
String manageLabels(SessionStore store, Taxonomy kind, String args) {
  final words = wordsOf(args);
  final verb = words.isEmpty ? 'list' : words.first.toLowerCase();
  final names = words.skip(1).map(kind.bare).toList();
  return switch (verb) {
    'list' => _show(store, kind),
    'add' => _add(store, kind, names),
    'rename' => _rename(store, kind, names),
    'delete' => _delete(store, kind, names),
    _ => _usage(kind),
  };
}

String _usage(Taxonomy kind) =>
    'Usage: /${kind.name} list | add <name> | '
    'rename <old> <new> | delete <name>';

String _show(SessionStore store, Taxonomy kind) {
  final labels = store.labels(kind);
  if (labels.isEmpty) {
    return 'No ${kind.plural} yet. /${kind.name} add <name>';
  }
  return labels
      .map(
        (label) =>
            '${kind.sigil}${label.name} — '
            '${_entries(store.labelUse(kind, label.id))}',
      )
      .join('\n');
}

String _add(SessionStore store, Taxonomy kind, List<String> names) {
  if (names.length != 1) return _usage(kind);
  final existing = store.label(kind, names.single);
  if (existing != null) {
    return '${kind.sigil}${existing.name} is already a ${kind.name}.';
  }
  final added = store.addLabel(kind, names.single);
  return 'Added ${kind.sigil}${added.name}.';
}

String _rename(SessionStore store, Taxonomy kind, List<String> names) {
  if (names.length != 2) return _usage(kind);
  final existing = store.label(kind, names.first);
  if (existing == null) {
    return 'No ${kind.name} ${kind.sigil}${names.first}.';
  }
  final clash = store.label(kind, names.last);
  if (clash != null && clash.id != existing.id) {
    return '${kind.sigil}${clash.name} already exists.';
  }
  store.renameLabel(kind, existing.id, names.last);
  return 'Renamed ${kind.sigil}${existing.name} → '
      '${kind.sigil}${names.last} (past entries follow).';
}

String _delete(SessionStore store, Taxonomy kind, List<String> names) {
  if (names.length != 1) return _usage(kind);
  final existing = store.label(kind, names.single);
  if (existing == null) {
    return 'No ${kind.name} ${kind.sigil}${names.single}.';
  }
  final uses = store.labelUse(kind, existing.id);
  store.deleteLabel(kind, existing.id);
  return 'Deleted ${kind.sigil}${existing.name}.'
      '${uses == 0 ? '' : ' It was on ${_entries(uses)}; '
                'the entries keep their times.'}';
}

String _entries(int count) => count == 1 ? '1 entry' : '$count entries';
