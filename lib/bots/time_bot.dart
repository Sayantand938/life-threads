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
    BotCommand(
      'list',
      '/list [day] [#tag|@category…] [and|or]',
      "a day's sessions",
    ),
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
      '/list filters: /list #focus @work and — both; or — either.';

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
    final day = parseDay(filters.rest.join(' '), now);
    if (day == null) {
      return const [BotReply('I read days as today, yesterday or YYYY-MM-DD.')];
    }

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
    if (sessions.isEmpty) {
      return [
        BotReply(
          BotText.sameDay(day, now)
              ? 'Nothing tracked today yet.'
              : 'Nothing tracked on ${BotText.day(day)}.',
        ),
      ];
    }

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
            '${clipped ? '~' : ''}${BotText.clock(from)}-${BotText.clock(to)}',
          ],
          category: session.category,
          tags: session.tags,
          data: {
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
