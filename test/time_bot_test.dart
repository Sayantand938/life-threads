import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

/// Times are local wall-clock, exactly what the bot sees from DateTime.now().
DateTime at(int day, int hour, int minute) =>
    DateTime(2026, 12, day, hour, minute);

void main() {
  late SessionStore store;
  late TimeBot bot;

  setUp(() {
    store = SessionStore.memory();
    bot = TimeBot(store);
  });

  /// A reply flattened to one string: its text plus every list entry, so a test
  /// reads the same whether the bot answers in prose or in cards.
  String say(String text, DateTime now) => bot
      .handle(text, now: now)
      .expand(
        (reply) => [
          reply.text,
          for (final card in reply.list?.cards ?? const <ReplyCard>[])
            '${card.title} | ${card.figure ?? ''} | '
                '${[...card.meta, if (card.category case final category?) '@$category', for (final tag in card.tags) '#$tag'].join(' · ')}',
          if (reply.list?.footer case final footer?)
            '${footer.title} | ${footer.figure ?? ''}',
        ],
      )
      .join('\n');

  test('start opens a session and reports the clock time', () {
    expect(
      say('/start deep work', at(6, 9, 30)),
      contains('Started "deep work" at 09:30'),
    );
  });

  test('a space after the slash is not part of the command', () {
    expect(
      say('/ start spaced out', at(6, 9, 30)),
      contains('Started "spaced out"'),
    );
    expect(say(' /stop', at(6, 10, 0)), contains('Stopped "spaced out"'));
  });

  test('start without a label falls back to untitled', () {
    expect(say('/start', at(6, 9, 30)), contains('"untitled"'));
  });

  test('only one session runs at a time', () {
    say('/start deep work', at(6, 9, 0));
    final second = say('/start email', at(6, 9, 30));
    expect(second, contains('Already timing "deep work"'));
    expect(second, contains('30m'));
    expect(say('/status', at(6, 9, 30)), contains('"deep work"'));

    say('/stop', at(6, 10, 0));
    expect(say('/start email', at(6, 10, 5)), contains('Started "email"'));
  });

  test('stop keeps the entry and reports its length', () {
    say('/start deep work', at(6, 9, 30));
    final stopped = say('/stop', at(6, 11, 0));
    expect(stopped, contains('Stopped "deep work"'));
    expect(stopped, contains('1h 30m'));
    expect(stopped, contains('09:30 → 11:00'));
    expect(stopped, isNot(contains('Crossed midnight')));
    expect(say('/status', at(6, 11, 0)), contains('Nothing running'));
  });

  test('stop and cancel refuse when nothing is running', () {
    expect(say('/stop', at(6, 9, 0)), contains('No timer running'));
    expect(say('/cancel', at(6, 9, 0)), contains('No timer running'));
  });

  test('cancel throws the session away', () {
    say('/start scratch', at(6, 9, 0));
    expect(say('/cancel', at(6, 9, 20)), contains('Discarded "scratch"'));
    expect(say('/list', at(6, 9, 21)), contains('Nothing tracked today yet'));
    expect(say('/status', at(6, 9, 21)), contains('No sessions yet'));
  });

  test('list shows the sessions of today as cards', () {
    say('/start deep work', at(6, 9, 30));
    say('/stop', at(6, 10, 45));
    say('/start email', at(6, 11, 0));
    say('/stop', at(6, 11, 30));

    final listing = say('/list', at(6, 12, 0));
    expect(listing, contains('2026-12-06'));
    // title, figure and the muted line, one entry per card
    expect(listing, contains('deep work | 1:15 | #1 · 09:30-10:45'));
    expect(listing, contains('email | 0:30 | #2 · 11:00-11:30'));
    expect(listing, contains('Total | 1:45'));
    expect(listing, isNot(contains('~')));
  });

  test('yesterday is not today', () {
    say('/start yesterday', at(5, 20, 0));
    say('/stop', at(5, 21, 0));
    expect(say('/list', at(6, 9, 0)), contains('Nothing tracked today yet'));
  });

  test('a session crossing midnight is split, not lost or double counted', () {
    say('/start overnight', at(5, 23, 0));
    final stopped = say('/stop', at(6, 1, 30));

    // the stop message accounts for the whole span and says where it landed
    expect(stopped, contains('2h 30m'));
    expect(stopped, contains('Crossed midnight'));
    expect(stopped, contains('1h 30m of it falls on 2026-12-06'));

    // today counts only its 90 minutes, marked as clipped
    final today = say('/list', at(6, 11, 0));
    expect(today, contains('~00:00-01:30'));
    expect(today, contains('1:30'));
    expect(today, contains('overnight'));
    expect(today, contains('crosses midnight'));

    // ... and it still counts as yesterday's work
    expect(say('/list', at(5, 23, 30)), contains('23:00-00:00'));
  });

  test('a running session shows up in list and status', () {
    say('/start deep work', at(6, 9, 30));
    expect(say('/status', at(6, 10, 30)), contains('1h 00m so far'));
    final table = say('/list', at(6, 10, 30));
    expect(table, contains('09:30-10:30'));
    expect(table, contains('(running)'));
  });

  // Tags and categories ----------------------------------------------------

  test('a session carries its tag and category everywhere it is shown', () {
    say('/tag add focus', at(6, 8, 0));
    say('/category add work', at(6, 8, 1));

    final started = say('/start deep work #focus @work', at(6, 9, 0));
    expect(started, contains('Started "deep work" @work #focus'));

    expect(say('/status', at(6, 9, 30)), contains('@work #focus'));

    final stopped = say('/stop', at(6, 10, 0));
    expect(stopped, contains('Stopped "deep work" @work #focus'));

    final table = say('/list', at(6, 10, 1));
    expect(table, contains('deep work'));
    expect(table, contains('@work'));
    expect(table, contains('#focus'));
  });

  test('an unknown tag or category is created and the session starts', () {
    final started = say('/start doing some work @abc #def', at(6, 9, 0));
    expect(started, contains('Started "doing some work" @abc #def at 09:00'));
    expect(started, contains('— created #def, @abc.'));

    // created once: the next entry under the same names invents nothing
    say('/stop', at(6, 9, 30));
    expect(
      say('/start again @abc #def', at(6, 10, 0)),
      isNot(contains('created')),
    );

    // and it is a label now, case-insensitively, with no second row
    expect(say('/tag list', at(6, 10, 1)), contains('#def — 2 entries'));
    expect(
      say('/category add abc', at(6, 10, 2)),
      contains('already a category'),
    );
  });

  test('one category per session', () {
    say('/category add work', at(6, 8, 0));
    say('/category add home', at(6, 8, 1));
    expect(
      say('/start a @work @home', at(6, 9, 0)),
      contains('One category per session'),
    );
  });

  test('tags can be added, listed, renamed and deleted', () {
    expect(say('/tag add focus', at(6, 8, 0)), contains('Added #focus.'));
    expect(say('/tag add focus', at(6, 8, 1)), contains('already a tag'));
    expect(say('/tag list', at(6, 8, 2)), contains('#focus — 0 entries'));
    expect(say('/tag', at(6, 8, 2)), contains('#focus'));

    say('/start deep work #focus', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    expect(say('/tag list', at(6, 10, 1)), contains('#focus — 1 entry'));

    // renaming follows the past sessions, because sessions point at the label
    expect(
      say('/tag rename focus deep', at(6, 10, 2)),
      contains('Renamed #focus → #deep'),
    );
    expect(say('/list', at(6, 10, 3)), contains('#deep'));
    expect(say('/list', at(6, 10, 3)), isNot(contains('#focus')));

    // deleting drops the label, not the session
    expect(
      say('/tag delete deep', at(6, 10, 4)),
      contains('It was on 1 entry'),
    );
    final after = say('/list', at(6, 10, 5));
    expect(after, contains('deep work'));
    expect(after, isNot(contains('#deep')));
    expect(say('/tag list', at(6, 10, 6)), contains('No tags yet'));
  });

  test('categories can be added, renamed and deleted', () {
    expect(say('/category add work', at(6, 8, 0)), contains('Added @work.'));
    say('/start standup @work', at(6, 9, 0));
    say('/stop', at(6, 9, 30));

    expect(
      say('/category rename work office', at(6, 9, 31)),
      contains('Renamed @work → @office'),
    );
    expect(say('/list', at(6, 9, 32)), contains('@office'));

    expect(
      say('/category delete office', at(6, 9, 33)),
      contains('It was on 1 entry'),
    );
    final after = say('/list', at(6, 9, 34));
    expect(after, contains('standup'));
    expect(after, isNot(contains('@office')));
  });

  test('tag and category subcommands explain themselves when misused', () {
    expect(say('/tag dance', at(6, 8, 0)), contains('Usage: /tag list'));
    expect(say('/tag add', at(6, 8, 1)), contains('Usage: /tag list'));
    expect(
      say('/tag rename onlyone', at(6, 8, 2)),
      contains('Usage: /tag list'),
    );
    expect(
      say('/tag delete missing', at(6, 8, 3)),
      contains('No tag #missing'),
    );
    expect(
      say('/category rename missing x', at(6, 8, 4)),
      contains('No category @missing'),
    );
  });

  // Days -------------------------------------------------------------------

  test('list filters by tag and category, with and and or', () {
    say('/tag add focus', at(6, 8, 0));
    say('/tag add admin', at(6, 8, 0));
    say('/category add work', at(6, 8, 0));

    say('/start deep work #focus @work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    say('/start email #admin', at(6, 10, 30));
    say('/stop', at(6, 11, 0));

    final byTag = say('/list #focus', at(6, 12, 0));
    expect(byTag, contains('deep work'));
    expect(byTag, isNot(contains('email')));
    // the header says which filter produced the table
    expect(byTag, contains('· #focus'));

    final byCategory = say('/list @work', at(6, 12, 0));
    expect(byCategory, contains('deep work'));
    expect(byCategory, isNot(contains('email')));

    expect(
      say('/list #focus and #admin', at(6, 12, 0)),
      contains('Nothing tracked today yet'),
    );

    final either = say('/list #focus or #admin', at(6, 12, 0));
    expect(either, contains('deep work'));
    expect(either, contains('email'));
    expect(either, contains('#focus or #admin'));

    // a lone sigil names nothing, so it filters nothing out
    expect(say('/list #', at(6, 12, 0)), contains('deep work'));
    expect(say('/list today @', at(6, 12, 0)), contains('email'));
  });

  test('the day list is cards, not a padded string', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 30));

    final reply = bot.handle('/list', now: at(6, 11, 0)).first;
    expect(reply.text, '2026-12-06');
    final list = reply.list!;
    expect(list.cards.single.title, 'deep work');
    expect(list.cards.single.figure, '1:30');
    expect(list.cards.single.meta, ['#1', '09:00-10:30']);
    expect(list.footer?.title, 'Total');
    expect(list.footer?.figure, '1:30');
  });

  // Editing and deleting -----------------------------------------------

  /// The id a card carries — what /edit and /rm take.
  ReplyCard cardAt(String day, String title) => bot
      .handle('/list $day', now: at(6, 12, 0))
      .first
      .list!
      .cards
      .firstWhere((card) => card.title.startsWith(title));

  test('every card carries the id /edit and /rm take', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));

    final card = cardAt('', 'deep work');
    expect(card.meta.first, '#1');
    expect(card.data['id'], 1);
  });

  test('/edit relabels an entry and replaces its marks', () {
    say('/tag add old', at(6, 8, 0));
    say('/category add work', at(6, 8, 1));
    say('/start deep work #old @work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));

    final edited = say('/edit 1 deep focus #focus', at(6, 10, 5));
    expect(edited, contains('Updated #1 — "deep focus" #focus'));

    final listing = say('/list', at(6, 10, 6));
    expect(listing, contains('deep focus'));
    // the marks are replaced, not added to, and the times are untouched
    expect(listing, isNot(contains('#old')));
    expect(listing, isNot(contains('@work')));
    expect(listing, contains('09:00-10:00'));
    // a label named for the first time is created, like /start does
    expect(listing, contains('#focus'));
  });

  test('/edit refuses an entry it cannot find and a bad clock', () {
    expect(say('/edit 9 deep work', at(6, 9, 0)), contains('No session "9"'));
    expect(say('/edit', at(6, 9, 0)), contains('Usage: /edit <id>'));
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    expect(say('/edit 1 start 9', at(6, 10, 1)), contains('Use /edit 1 start'));
    expect(say('/edit 1 end 25:00', at(6, 10, 2)), contains('Use /edit 1 end'));
  });

  test('/edit moves a time, and refuses an end before the start', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));

    expect(
      say('/edit 1 end 10:30', at(6, 10, 5)),
      contains('Moved #1 "deep work" — 1h 30m (09:00 → 10:30)'),
    );
    expect(say('/list', at(6, 10, 6)), contains('09:00-10:30'));

    expect(
      say('/edit 1 start 11:00', at(6, 10, 7)),
      contains('must be after the start'),
    );
    // +1 keeps an overnight entry whole, one row with an absolute end
    expect(
      say('/edit 1 end 01:00 +1', at(6, 10, 8)),
      contains('16h 00m (09:00 → 01:00)'),
    );
  });

  test('/edit works on the running session without touching its times', () {
    say('/start deep work', at(6, 9, 0));
    expect(
      say('/edit 1 deep focus', at(6, 9, 30)),
      contains('Updated #1 — "deep focus"'),
    );
    expect(say('/status', at(6, 9, 31)), contains('"deep focus"'));
    expect(say('/status', at(6, 9, 31)), contains('started 09:00'));
  });

  test('/rm deletes a finished entry and leaves the running one alone', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    say('/start email', at(6, 11, 0));

    expect(say('/rm 2', at(6, 11, 5)), contains('/cancel discards it'));
    expect(say('/rm 9', at(6, 11, 6)), contains('No session 9'));
    expect(say('/rm', at(6, 11, 6)), contains('Usage: /rm <id>'));

    expect(
      say('/rm 1', at(6, 11, 7)),
      contains('Deleted #1 "deep work" — 1h 00m (09:00 → 10:00)'),
    );
    final after = say('/list', at(6, 11, 8));
    expect(after, isNot(contains('deep work')));
    expect(after, contains('email'));
  });

  test('/again repeats a finished entry with its marks, starting now', () {
    say('/tag add focus', at(6, 8, 0));
    say('/category add work', at(6, 8, 1));
    say('/start deep work @work #focus', at(6, 9, 0));
    say('/stop', at(6, 10, 0));

    expect(
      say('/again 1', at(6, 11, 0)),
      contains('Started "deep work" @work #focus again at 11:00'),
    );

    // a new row from now, with the same label and marks
    final running = store.running()!;
    expect(running.id, isNot(1));
    expect(running.label, 'deep work');
    expect(running.category, 'work');
    expect(running.tags, ['focus']);
    expect(running.start, at(6, 11, 0));

    // the entry it repeated keeps its own times
    expect(store.find(1)!.end, at(6, 10, 0));
  });

  test('/again is refused under a timer, and needs an id that exists', () {
    expect(say('/again 9', at(6, 9, 0)), contains('No session "9"'));

    say('/start deep work', at(6, 9, 0));
    expect(say('/again 1', at(6, 9, 30)), contains('Already timing'));
  });

  test('list reads a range one day at a time', () {
    say('/start monday work', at(1, 9, 0));
    say('/stop', at(1, 10, 0));
    say('/start tuesday work', at(2, 9, 0));
    say('/stop', at(2, 10, 0));

    final range = bot.handle('/list 2026-12-01..02', now: at(6, 12, 0));
    expect(range, hasLength(2));
    expect(range.first.text, contains('2026-12-01'));
    expect(range.first.list!.cards.single.title, 'monday work');
    expect(range.last.text, contains('2026-12-02'));
    expect(range.last.list!.cards.single.title, 'tuesday work');

    // a quiet range is one line, not a reply per empty day
    expect(
      say('/list 2026-12-03..05', at(6, 12, 0)),
      contains('Nothing tracked from 2026-12-03 to 2026-12-05'),
    );
  });

  test('a range is capped at 31 days and needs both ends', () {
    // 31 days is the most one list may draw
    expect(
      say('/list 2026-12-01..31', at(6, 12, 0)),
      contains('Nothing tracked from 2026-12-01 to 2026-12-31'),
    );
    expect(
      say('/list 2026-12-01..2027-01-01', at(6, 12, 0)),
      contains('up to 31 days'),
    );
    // half a range, a backwards one, an impossible day and a bare year
    for (final bad in [
      '..2026-12-05',
      '2026-12-05..',
      '2026-12-31..01',
      '2026-12-01..90',
      '2026-02-31..2026-03-02',
    ]) {
      expect(
        say('/list $bad', at(6, 12, 0)),
        contains('up to 31 days'),
        reason: bad,
      );
    }
  });

  test('/undo brings a deleted entry back with its marks', () {
    say('/category add work', at(6, 8, 0));
    say('/tag add focus', at(6, 8, 1));
    say('/start deep work @work #focus', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    say('/rm 1', at(6, 10, 1));

    expect(
      say('/undo', at(6, 10, 2)),
      contains('Undid /rm "deep work" — back as #2.'),
    );
    final listing = say('/list', at(6, 10, 3));
    expect(listing, contains('deep work'));
    expect(listing, contains('09:00-10:00'));
    expect(listing, contains('@work'));
    expect(listing, contains('#focus'));

    // one level only
    expect(say('/undo', at(6, 10, 4)), contains('Nothing to undo'));
  });

  test('/undo of a stop runs the entry again, unless a timer already does', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    expect(
      say('/undo', at(6, 10, 1)),
      contains('Undid /stop "deep work" — "deep work" is running again.'),
    );
    expect(store.running()!.id, 1);

    // a second timer has started since: the undo refuses rather than leave two
    say('/stop', at(6, 10, 2));
    say('/start email', at(6, 10, 3));
    expect(
      say('/undo', at(6, 10, 4)),
      contains('Something is running — /stop it first.'),
    );
    expect(store.running()!.label, 'email');
  });

  test('/undo of an edit puts the old label and time back', () {
    say('/start deep work @work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    say('/edit 1 deep focus', at(6, 10, 1));
    expect(say('/undo', at(6, 10, 2)), contains('#1 is back to "deep work"'));
    expect(say('/list', at(6, 10, 3)), contains('@work'));
    expect(say('/list', at(6, 10, 3)), isNot(contains('deep focus')));

    say('/edit 1 end 11:00', at(6, 10, 4));
    expect(
      say('/undo', at(6, 10, 5)),
      contains('Undid /edit #1 end — #1 is back at 10:00.'),
    );
    expect(say('/list', at(6, 10, 6)), contains('09:00-10:00'));
  });

  test('a refused command leaves the last undo alone', () {
    say('/start deep work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));
    say('/rm 1', at(6, 10, 1));

    expect(say('/edit 9 nope', at(6, 10, 2)), contains('No session "9"'));
    expect(say('/undo', at(6, 10, 3)), contains('back as #2'));
  });

  test('list takes today, yesterday and a date', () {
    say('/start yesterday work', at(5, 20, 0));
    say('/stop', at(5, 21, 0));
    say('/start today work', at(6, 9, 0));
    say('/stop', at(6, 10, 0));

    expect(say('/list', at(6, 11, 0)), contains('today work'));
    expect(say('/list today', at(6, 11, 0)), contains('today work'));
    expect(say('/list yesterday', at(6, 11, 0)), contains('yesterday work'));
    expect(say('/list yesterday', at(6, 11, 0)), isNot(contains('today work')));
    expect(say('/list 2026-12-05', at(6, 11, 0)), contains('yesterday work'));
    expect(
      say('/list 2026-12-04', at(6, 11, 0)),
      contains('Nothing tracked on 2026-12-04'),
    );
  });

  test('an unreadable day is refused', () {
    expect(
      say('/list someday', at(6, 11, 0)),
      contains('today, yesterday or YYYY-MM-DD'),
    );
    expect(
      say('/list 2026-02-31', at(6, 11, 0)),
      contains('today, yesterday or YYYY-MM-DD'),
    );
    expect(
      say('/list 6/12/2026', at(6, 11, 0)),
      contains('today, yesterday or YYYY-MM-DD'),
    );
  });

  // Replies carry icons ----------------------------------------------------

  test('replies carry icons, not glyphs in the text', () {
    final started = bot.handle('/start deep work', now: at(6, 9, 0)).single;
    expect(started.icon, AppConfig.startIcon);
    expect(started.text, startsWith('Started "deep work"'));

    expect(
      bot.handle('/status', now: at(6, 9, 30)).single.icon,
      AppConfig.statusIcon,
    );
    expect(
      bot.handle('/stop', now: at(6, 10, 0)).single.icon,
      AppConfig.stopIcon,
    );

    bot.handle('/start scratch', now: at(6, 11, 0));
    final cancelled = bot.handle('/cancel', now: at(6, 11, 5)).single;
    expect(cancelled.icon, AppConfig.discardIcon);

    // no emoji left anywhere in the copy
    final emoji = RegExp(
      '[\u{2190}-\u{27BF}\u{1F300}-\u{1FAFF}]',
      unicode: true,
    );
    for (final reply in [started, cancelled]) {
      expect(emoji.hasMatch(reply.text), isFalse, reason: reply.text);
    }
  });

  // Help -------------------------------------------------------------------

  test('help covers every command, unknown input is handled', () {
    final help = say('/help', at(6, 9, 0));
    for (final command in [
      '/start',
      '/stop',
      '/status',
      '/cancel',
      '/again',
      '/edit',
      '/rm',
      '/undo',
      '/list',
      '/tag',
      '/category',
      '/help',
    ]) {
      expect(help, contains(command));
    }
    expect(say('logged two hours', at(6, 9, 0)), contains('/help'));
    expect(say('/dance', at(6, 9, 0)), contains('Unknown command /dance'));
    expect(say('/START loud', at(6, 9, 0)), contains('Started "loud"'));
  });
}
