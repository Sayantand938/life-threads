import '../config/app_config.dart';
import '../data/session_store.dart';
import '../models/models.dart';
import 'args.dart';
import 'bot_engine.dart';
import 'bot_text.dart';

/// The Time Tracker Bot: slash commands over the stored sessions.
///
/// Sessions keep an absolute start and end, so one that runs past midnight
/// stays a single row; `/list` splits it when it displays a day. Tags are
/// written `#like-this` and there is at most one `@category` per session; an
/// unknown one is created on the spot rather than refused.
class TimeBot extends BotEngine {
  TimeBot(this._store);

  final SessionStore _store;

  @override
  String get title => 'Time Tracker';

  @override
  List<BotCommand> get commands => const [
    BotCommand('start', '/start <label> [#tag] [@category]', 'start a timer'),
    BotCommand('stop', '/stop', 'stop it and keep it'),
    BotCommand('status', '/status', 'what is running now'),
    BotCommand('cancel', '/cancel', 'drop the running timer'),
    BotCommand('again', '/again <id>', 'repeat a finished entry now'),
    BotCommand(
      'edit',
      '/edit <id> <label> [#tag…] [@category]',
      "fix an entry's label and marks",
    ),
    BotCommand(
      'edit',
      '/edit <id> start|end HH:MM [+1]',
      "fix an entry's times",
    ),
    BotCommand(
      'list',
      '/list [day|from..to] [#tag|@category…] [and|or]',
      "a day's sessions",
    ),
    BotCommand('rm', '/rm <id>', 'delete a finished entry'),
    BotCommand('undo', '/undo', 'put back the last delete, edit or stop'),
    BotCommand('tag', '/tag <list|add|rename|delete> [name]', 'manage #tags'),
    BotCommand(
      'category',
      '/category <list|add|rename|delete> [name]',
      'manage @categories',
    ),
    BotCommand('help', '/help', 'this message'),
  ];

  @override
  Map<String, BotHandler> get handlers => {
    'start': (args, now) => [_start(args, now)],
    'stop': (_, now) => [_stop(now)],
    'cancel': (_, now) => [_cancel(now)],
    'again': (args, now) => [_again(args, now)],
    'edit': (args, _) => [_edit(args)],
    'rm': (args, _) => [_rm(args)],
    'undo': (_, _) => [undoLast(_store)],
    'status': (_, now) => [_status(now)],
    'list': (args, now) => _list(args, now),
    'tag': (args, _) => [BotReply(_manage(Taxonomy.tag, args))],
    'category': (args, _) => [BotReply(_manage(Taxonomy.category, args))],
  };

  @override
  String get helpNote =>
      'One session runs at a time; one @category per session, any number of\n'
      '#tags. A #tag or @category is created the first time you write it\n'
      '(/tag add and /category add still work).\n'
      'A session that crosses midnight is kept whole and split across days.\n'
      '/list filters: /list #focus @work and — both; or — either.\n'
      'Ids come from /list: /edit <id> <label> changes the label and its\n'
      'marks, /edit <id> start|end HH:MM [+1] moves a time, /rm <id> deletes\n'
      'a finished entry, /again <id> repeats it now. /undo puts back the last\n'
      'delete, edit or stop.';

  // Sessions ---------------------------------------------------------------

  BotReply _start(String args, DateTime now) {
    final running = _store.running();
    if (running != null) return _alreadyRunning(running, now);

    final marks = parseMarks(args);
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per session — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }
    final resolved = resolveMarks(_store, marks);

    final label = marks.words.isEmpty ? 'untitled' : marks.words.join(' ');
    final session = _store.start(
      label,
      now,
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    return BotReply(
      'Started "${session.label}"${_marks(session)} at '
      '${BotText.clock(now)}${createdNote(resolved.created)}.',
      icon: AppConfig.startIcon,
    );
  }

  static BotReply _alreadyRunning(
    TimeSession running,
    DateTime now,
  ) => BotReply(
    'Already timing "${running.label}" since ${BotText.clock(running.start)} '
    '(${BotText.duration(running.durationAt(now))}).\n'
    '/stop to keep it, /cancel to drop it.',
  );

  BotReply _stop(DateTime now) {
    final running = _store.running();
    if (running == null) {
      return const BotReply('No timer running. /start <label> to begin one.');
    }
    final end = now.isBefore(running.start) ? running.start : now;
    _store.stop(running.id!, end);
    _store.undo.record('/stop "${running.label}"', () {
      // only if nothing else has started: one timer at a time
      if (!_store.reopen(running.id!)) return null;
      return '"${running.label}" is running again';
    });
    return BotReply(
      'Stopped "${running.label}"${_marks(running)} — '
      '${BotText.duration(end.difference(running.start))} '
      '(${BotText.clock(running.start)} → ${BotText.clock(end)}).'
      '${_midnightNote(running, end)}',
      icon: AppConfig.stopIcon,
    );
  }

  BotReply _cancel(DateTime now) {
    final running = _store.running();
    if (running == null) {
      return const BotReply('No timer running, nothing to cancel.');
    }
    _store.delete(running.id!);
    return BotReply(
      'Discarded "${running.label}"${_marks(running)} after '
      '${BotText.duration(running.durationAt(now))}. Nothing was saved.',
      icon: AppConfig.discardIcon,
    );
  }

  /// `/again <id>` repeats a finished entry: the same label and marks, starting
  /// now. It never backdates — the old entry keeps its own times.
  BotReply _again(String args, DateTime now) {
    final session = _byId(args);
    if (session == null) {
      return BotReply('No session "${args.trim()}". /list shows the ids.');
    }
    final running = _store.running();
    if (running != null) return _alreadyRunning(running, now);

    final marks = existingMarks(
      _store,
      category: session.category,
      tags: session.tags,
    );
    final started = _store.start(
      session.label,
      now,
      categoryId: marks.categoryId,
      tagIds: marks.tagIds,
    );
    return BotReply(
      'Started "${started.label}"${_marks(started)} again at '
      '${BotText.clock(now)}.',
      icon: AppConfig.reopenIcon,
    );
  }

  /// `/edit <id> <label> [#tag…] [@category]` relabels an entry, and
  /// `/edit <id> start|end HH:MM [+1]` moves one of its times. The entry is
  /// found by id, which `/list` prints on every card.
  BotReply _edit(String args) {
    final words = wordsOf(args);
    if (words.isEmpty) {
      return const BotReply('Usage: /edit <id> <label> — /list shows the ids.');
    }
    final session = _byId(words.first);
    if (session == null) {
      return BotReply('No session "${words.first}". /list shows the ids.');
    }

    final rest = words.skip(1).toList();
    final verb = rest.isEmpty ? '' : rest.first.toLowerCase();
    if (verb == 'start' || verb == 'end') {
      return _retime(session, verb, rest.skip(1).toList());
    }

    final marks = parseMarks(rest.join(' '));
    if (marks.words.isEmpty) {
      return const BotReply(
        'Usage: /edit <id> <label> [#tag…] [@category], or '
        '/edit <id> start|end HH:MM.',
      );
    }
    if (marks.categories.length > 1) {
      return BotReply(
        'One category per session — got '
        '${marks.categories.map((name) => '@$name').join(' ')}.',
      );
    }

    final resolved = resolveMarks(_store, marks);
    _store.relabel(
      session.id!,
      marks.words.join(' '),
      categoryId: resolved.categoryId,
      tagIds: resolved.tagIds,
    );
    // recorded only after the write, so a refused edit cannot be "undone"
    _store.undo.record('/edit #${session.id}', () {
      final old = existingMarks(
        _store,
        category: session.category,
        tags: session.tags,
      );
      _store.relabel(
        session.id!,
        session.label,
        categoryId: old.categoryId,
        tagIds: old.tagIds,
      );
      return '#${session.id} is back to "${session.label}"';
    });
    final updated = _store.find(session.id!)!;
    return BotReply(
      'Updated #${updated.id} — "${updated.label}"${_marks(updated)}'
      '${createdNote(resolved.created)}.',
      icon: AppConfig.editIcon,
    );
  }

  BotReply _retime(TimeSession session, String field, List<String> words) {
    final clock = words.isEmpty ? null : _clock(words.first);
    if (clock == null ||
        words.length > 2 ||
        (words.length == 2 && words[1] != '+1')) {
      return BotReply(
        'Use /edit ${session.id} $field HH:MM, with +1 after it for the '
        'next day.',
      );
    }

    // the date comes from the entry, so only the wall clock is typed
    final day = BotText.dayStart(session.start);
    final at = DateTime(
      day.year,
      day.month,
      day.day + (words.length == 2 ? 1 : 0),
      clock.$1,
      clock.$2,
    );
    final start = field == 'start' ? at : session.start;
    final end = field == 'end' ? at : session.end;
    if (end != null && !end.isAfter(start)) {
      return BotReply(
        'The end (${BotText.clock(end)}) must be after the start '
        '(${BotText.clock(start)}). Add +1 if it ends the next day.',
      );
    }

    final id = session.id!;
    _store.retime(
      id,
      start: field == 'start' ? at : null,
      end: field == 'end' ? at : null,
    );
    _store.undo.record('/edit #$id $field', () {
      final was = field == 'start' ? session.start : session.end;
      // an edit that finished a running entry is undone by running it again
      if (was == null) {
        if (!_store.reopen(id)) return null;
        return '#$id is running again';
      }
      _store.retime(
        id,
        start: field == 'start' ? was : null,
        end: field == 'end' ? was : null,
      );
      return '#$id is back at ${BotText.clock(was)}';
    });
    final updated = _store.find(id)!;
    final stoppedAt = updated.end;
    final span = stoppedAt == null
        ? 'running'
        : '${BotText.duration(stoppedAt.difference(updated.start))} '
              '(${BotText.clock(updated.start)} → '
              '${BotText.clock(stoppedAt)})';
    return BotReply(
      'Moved #$id "${updated.label}" — $span.',
      icon: AppConfig.editIcon,
    );
  }

  BotReply _rm(String args) {
    final text = args.trim();
    if (text.isEmpty) {
      return const BotReply('Usage: /rm <id> — /list shows the ids.');
    }
    final session = _byId(text);
    if (session == null) {
      return BotReply('No session $text. /list shows the ids.');
    }
    if (session.isRunning) {
      return BotReply(
        '#${session.id} is running — /stop keeps it, /cancel discards it.',
      );
    }
    _store.delete(session.id!);
    _store.undo.record('/rm "${session.label}"', () {
      final marks = existingMarks(
        _store,
        category: session.category,
        tags: session.tags,
      );
      final back = _store.restoreSession(
        session.label,
        session.start,
        session.end!,
        categoryId: marks.categoryId,
        tagIds: marks.tagIds,
      );
      return 'back as #${back.id}';
    });
    return BotReply(
      'Deleted #${session.id} "${session.label}"${_marks(session)} — '
      '${BotText.duration(session.end!.difference(session.start))} '
      '(${BotText.clock(session.start)} → ${BotText.clock(session.end!)}).',
      icon: AppConfig.discardIcon,
    );
  }

  TimeSession? _byId(String args) {
    final id = int.tryParse(args.trim());
    return id == null ? null : _store.find(id);
  }

  /// "09:30" as (hour, minute) on a 24-hour clock; null for anything else.
  static (int, int)? _clock(String text) {
    final match = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').firstMatch(text);
    return match == null ? null : (int.parse(match[1]!), int.parse(match[2]!));
  }

  BotReply _status(DateTime now) {
    final running = _store.running();
    if (running != null) {
      return BotReply(
        '"${running.label}"${_marks(running)} — started '
        '${BotText.clock(running.start)}, '
        '${BotText.duration(running.durationAt(now))} so far.',
        icon: AppConfig.statusIcon,
      );
    }
    final last = _store.lastFinished();
    if (last == null) {
      return const BotReply(
        'Nothing running. No sessions yet — /start <label> to begin one.',
      );
    }
    return BotReply(
      'Nothing running.\nLast: "${last.label}"${_marks(last)} — '
      '${BotText.duration(last.durationAt(now))}, '
      'stopped at ${BotText.clock(last.end!)}.',
      icon: AppConfig.statusIcon,
    );
  }

  List<BotReply> _list(String args, DateTime now) {
    final filters = filtersOf(wordsOf(args));
    final range = parseDays(filters.rest.join(' '), now);
    if (range == null) return const [BotReply(dayUsage)];

    // one plate per day: a range fills the chat with replies, not one merged
    // list, so every day keeps its own total
    final replies = <BotReply>[];
    for (
      var day = range.from;
      day.isBefore(range.to);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      replies.addAll(_day(day, filters, now));
    }
    if (replies.isEmpty) {
      return [BotReply(nothingIn(range, now, 'tracked'))];
    }
    return replies;
  }

  /// One day of cards, clipped where a session crosses midnight. Empty when
  /// the day has nothing to show.
  List<BotReply> _day(DateTime day, Filters filters, DateTime now) {
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    final sessions = [
      for (final session in _store.overlapping(day, dayEnd, now))
        if (matchesMarks(
          session.category,
          session.tags,
          filters.terms,
          any: filters.any,
        ))
          session,
    ];
    if (sessions.isEmpty) return const [];

    final cards = <ReplyCard>[];
    var total = Duration.zero;
    var anyClipped = false;

    for (final session in sessions) {
      final end = session.end ?? now;
      // clip to the day so an overnight session counts only its share
      final from = session.start.isBefore(day) ? day : session.start;
      final to = end.isAfter(dayEnd) ? dayEnd : end;
      final clipped = from != session.start || to != end;
      anyClipped |= clipped;
      total += to.difference(from);
      cards.add(
        ReplyCard(
          session.isRunning ? '${session.label} (running)' : session.label,
          figure: BotText.durationShort(to.difference(from)),
          meta: [
            if (session.id case final id?) '#$id',
            '${clipped ? '~' : ''}${BotText.clock(from)}-${BotText.clock(to)}',
          ],
          category: session.category,
          tags: session.tags,
          data: {
            'id': session.id,
            'running': session.isRunning,
            'start': from.toIso8601String(),
            'end': session.isRunning ? null : to.toIso8601String(),
            'minutes': to.difference(from).inMinutes,
            'clipped_to_day': clipped,
          },
        ),
      );
    }

    return [
      BotReply(
        '${BotText.day(day)}${filterNote(filters)}',
        list: ReplyList(
          cards,
          bot: 'time_tracker',
          date: BotText.day(day),
          summary: {
            'minutes': total.inMinutes,
            'total': BotText.durationShort(total),
          },
          footer: ReplyCard('Total', figure: BotText.durationShort(total)),
        ),
      ),
      if (anyClipped)
        const BotReply(
          '~ crosses midnight: only the part inside this day is counted.',
        ),
    ];
  }

  // Labels -----------------------------------------------------------------

  String _manage(Taxonomy kind, String args) {
    final words = wordsOf(args);
    final verb = words.isEmpty ? 'list' : words.first.toLowerCase();
    final names = words.skip(1).map(kind.bare).toList();
    return switch (verb) {
      'list' => _show(kind),
      'add' => _add(kind, names),
      'rename' => _rename(kind, names),
      'delete' => _delete(kind, names),
      _ => _usage(kind),
    };
  }

  static String _usage(Taxonomy kind) =>
      'Usage: /${kind.name} list | add <name> | '
      'rename <old> <new> | delete <name>';

  String _show(Taxonomy kind) {
    final labels = _store.labels(kind);
    if (labels.isEmpty) {
      return 'No ${kind.plural} yet. /${kind.name} add <name>';
    }
    return labels
        .map(
          (label) =>
              '${kind.sigil}${label.name} — '
              '${_entries(_store.labelUse(kind, label.id))}',
        )
        .join('\n');
  }

  String _add(Taxonomy kind, List<String> names) {
    if (names.length != 1) return _usage(kind);
    final existing = _store.label(kind, names.single);
    if (existing != null) {
      return '${kind.sigil}${existing.name} is already a ${kind.name}.';
    }
    final added = _store.addLabel(kind, names.single);
    return 'Added ${kind.sigil}${added.name}.';
  }

  String _rename(Taxonomy kind, List<String> names) {
    if (names.length != 2) return _usage(kind);
    final existing = _store.label(kind, names.first);
    if (existing == null) {
      return 'No ${kind.name} ${kind.sigil}${names.first}.';
    }
    final clash = _store.label(kind, names.last);
    if (clash != null && clash.id != existing.id) {
      return '${kind.sigil}${clash.name} already exists.';
    }
    _store.renameLabel(kind, existing.id, names.last);
    return 'Renamed ${kind.sigil}${existing.name} → '
        '${kind.sigil}${names.last} (past entries follow).';
  }

  String _delete(Taxonomy kind, List<String> names) {
    if (names.length != 1) return _usage(kind);
    final existing = _store.label(kind, names.single);
    if (existing == null) {
      return 'No ${kind.name} ${kind.sigil}${names.single}.';
    }
    final uses = _store.labelUse(kind, existing.id);
    _store.deleteLabel(kind, existing.id);
    return 'Deleted ${kind.sigil}${existing.name}.'
        '${uses == 0 ? '' : ' It was on ${_entries(uses)}; '
                  'the entries keep their times.'}';
  }

  static String _entries(int count) =>
      count == 1 ? '1 entry' : '$count entries';

  /// "@work #focus", or empty when a session carries no labels.
  static String _marks(TimeSession session) =>
      BotText.marks(session.category, session.tags);

  /// Tells the user how an overnight session was split, if it was.
  String _midnightNote(TimeSession session, DateTime end) {
    if (BotText.sameDay(session.start, end)) return '';
    final dayStart = BotText.dayStart(end);
    final today = end.difference(
      session.start.isAfter(dayStart) ? session.start : dayStart,
    );
    return '\nCrossed midnight — ${BotText.duration(today)} of it falls on '
        '${BotText.day(end)}, the rest on ${BotText.day(session.start)}.';
  }
}
