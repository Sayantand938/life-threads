import '../config/app_config.dart';
import '../data/session_store.dart';
import '../models/models.dart';
import 'args.dart';
import 'bot_engine.dart';
import 'bot_text.dart';

/// The Todo List Bot: put tasks on the list, tick them off, delete them.
///
/// A task takes the same trailing marks as `/start`: one `@category`, any
/// number of `#tags`, created on the spot when they are new. `/list` shows the
/// open items by default and filters them with `#tag` / `@category` and `and` /
/// `or`.
class TodoBot extends BotEngine {
  TodoBot(this._store);

  final SessionStore _store;

  /// `/list` scopes: false is open only, true done only, null both.
  static const _scopes = <String, bool?>{
    'open': false,
    'done': true,
    'all': null,
  };

  @override
  String get title => 'Todo List';

  @override
  List<BotCommand> get commands => const [
    BotCommand(
      'add',
      '/add <task> [@category] [#tag…]',
      'put a task on the list',
    ),
    BotCommand(
      'list',
      '/list [open|done|all] [#tag|@category…] [and|or]',
      'the list',
    ),
    BotCommand('done', '/done <id>', 'tick one off'),
    BotCommand('undone', '/undone <id>', 'put a finished one back'),
    BotCommand(
      'edit',
      '/edit <id> <task> [@category] [#tag…]',
      "rewrite a task's text and marks",
    ),
    BotCommand('rm', '/rm <id>', 'delete one'),
    BotCommand('undo', '/undo', 'put back the last delete or edit'),
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'add': (args, now) => [_add(args, now)],
    'list': (args, now) => _list(args),
    'done': (args, now) => [_done(args, now)],
    'undone': (args, _) => [_undone(args)],
    'edit': (args, _) => [_edit(args)],
    'rm': (args, _) => [_rm(args)],
    'undo': (_, _) => [undoLast(_store)],
  };

  @override
  String get helpNote =>
      'Ids come from /list. A #tag or @category is created the first time you\n'
      'write it (/tag add and /category add still work). /list shows open\n'
      'items; add done or all for the rest.\n'
      '/edit <id> <task> rewrites a task, /done <id> ticks it off, /undone\n'
      '<id> puts it back on the list, /rm <id> deletes it. /undo puts back the\n'
      'last delete or edit.';

  BotReply _add(String args, DateTime now) {
    final marks = parseMarks(args);
    if (marks.words.isEmpty) {
      return const BotReply('Usage: /add <task> [@category] [#tag…]');
    }
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per todo — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }
    final resolved = resolveMarks(_store, marks);

    final todo = _store.todos.add(
      marks.words.join(' '),
      now,
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    return BotReply(
      'Added #${todo.id} "${todo.text}"'
      '${BotText.marks(todo.category, todo.tags)}'
      '${createdNote(resolved.created)}.',
      icon: AppConfig.addIcon,
    );
  }

  List<BotReply> _list(String args) {
    final filters = filtersOf(wordsOf(args));
    final scope = filters.rest.isEmpty
        ? 'open'
        : filters.rest.first.toLowerCase();
    if (!_scopes.containsKey(scope)) {
      return const [BotReply('I read /list as open, done or all.')];
    }

    final todos = [
      for (final todo in _store.todos.list(done: _scopes[scope]))
        if (matchesMarks(
          todo.category,
          todo.tags,
          filters.terms,
          any: filters.any,
        ))
          todo,
    ];
    if (todos.isEmpty) {
      return [
        BotReply(
          filters.terms.isEmpty ? 'Nothing on the list.' : 'Nothing matches.',
        ),
      ];
    }

    final cards = [
      for (final todo in todos)
        ReplyCard(
          '${todo.isDone ? '✓ ' : ''}${todo.text}',
          figure: todo.isDone ? 'done' : 'open',
          meta: ['#${todo.id}'],
          category: todo.category,
          tags: todo.tags,
          data: {
            'id': todo.id,
            'status': todo.isDone ? 'done' : 'open',
            'created': todo.createdAt.toIso8601String(),
            'done_at': todo.doneAt?.toIso8601String(),
          },
        ),
    ];
    return [
      BotReply(
        '$scope${filterNote(filters)} — ${_count(todos.length)}',
        list: ReplyList(
          cards,
          bot: 'todo_list',
          summary: {'scope': scope, 'count': todos.length},
        ),
      ),
    ];
  }

  BotReply _done(String args, DateTime now) {
    final todo = _byId(args);
    if (todo == null) {
      return BotReply('No todo ${args.trim()}. /list shows the ids.');
    }
    if (todo.isDone) return BotReply('#${todo.id} is already done.');
    _store.todos.complete(todo.id!, now);
    return BotReply('Done: "${todo.text}".', icon: AppConfig.doneIcon);
  }

  BotReply _undone(String args) {
    final todo = _byId(args);
    if (todo == null) {
      return BotReply('No todo ${args.trim()}. /list shows the ids.');
    }
    if (!todo.isDone) return BotReply('#${todo.id} is already open.');
    _store.todos.reopen(todo.id!);
    return BotReply(
      '#${todo.id} "${todo.text}" is open again.',
      icon: AppConfig.undoneIcon,
    );
  }

  BotReply _edit(String args) {
    final words = wordsOf(args);
    if (words.isEmpty) {
      return const BotReply('Usage: /edit <id> <task> — /list shows the ids.');
    }
    final todo = _byId(words.first);
    if (todo == null) {
      return BotReply('No todo "${words.first}". /list shows the ids.');
    }

    final marks = parseMarks(words.skip(1).join(' '));
    if (marks.words.isEmpty) {
      return const BotReply('Usage: /edit <id> <task> [@category] [#tag…]');
    }
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per todo — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }
    final resolved = resolveMarks(_store, marks);

    _store.todos.edit(
      todo.id!,
      marks.words.join(' '),
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    // recorded only after the write, so a refused edit cannot be "undone"
    _store.undo.record('/edit #${todo.id}', () {
      final marks = existingMarks(
        _store,
        category: todo.category,
        tags: todo.tags,
      );
      _store.todos.edit(
        todo.id!,
        todo.text,
        categoryId: marks.categoryId,
        tagIds: marks.tagIds,
      );
      return '#${todo.id} is back to "${todo.text}"';
    });
    final updated = _store.todos.find(todo.id!)!;
    return BotReply(
      'Updated #${updated.id} — "${updated.text}"'
      '${BotText.marks(updated.category, updated.tags)}'
      '${createdNote(resolved.created)}.',
      icon: AppConfig.editIcon,
    );
  }

  BotReply _rm(String args) {
    final todo = _byId(args);
    if (todo == null) {
      return BotReply('No todo ${args.trim()}. /list shows the ids.');
    }
    _store.todos.remove(todo.id!);
    _store.undo.record('/rm "${todo.text}"', () {
      final marks = existingMarks(
        _store,
        category: todo.category,
        tags: todo.tags,
      );
      final back = _store.todos.restoreTask(
        todo.text,
        todo.createdAt,
        doneAt: todo.doneAt,
        categoryId: marks.categoryId,
        tagIds: marks.tagIds,
      );
      return 'back as #${back.id}';
    });
    return BotReply(
      'Deleted #${todo.id} "${todo.text}".',
      icon: AppConfig.discardIcon,
    );
  }

  Todo? _byId(String args) {
    final id = int.tryParse(args.trim());
    return id == null ? null : _store.todos.find(id);
  }

  static String _count(int count) => count == 1 ? '1 item' : '$count items';
}
