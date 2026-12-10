import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

DateTime at(int day, int hour, int minute) =>
    DateTime(2026, 12, day, hour, minute);

void main() {
  late SessionStore store;
  late FinanceBot bot;
  late TimeBot labels;

  setUp(() {
    store = SqliteSessionStore.memory();
    bot = FinanceBot(store);
    // the label registry is shared, and /tag and /category belong to the time bot
    labels = TimeBot(store);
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

  void label(String command) => labels.handle(command, now: at(6, 8, 0));

  test('income and expense are recorded, with the labels they were given', () {
    label('/category add work');
    label('/tag add morning');

    expect(
      say('/income 1500 salary @work #morning', at(6, 9, 30)),
      contains('Recorded ₹1500.00 income "salary" @work #morning'),
    );
    expect(
      say('/expense 12.5 coffee', at(6, 9, 40)),
      contains('Recorded ₹12.50 expense "coffee"'),
    );

    final entries = store.finance.between(at(6, 0, 0), DateTime(2026, 12, 7));
    expect(entries.map((entry) => entry.signedAmount), [150000, -1250]);
    expect(entries.first.tags, ['morning']);
  });

  test('an amount must be a plain positive number', () {
    for (final bad in ['abc', '0', '-5', '1.234', '']) {
      expect(
        say('/expense $bad tea', at(6, 9, 0)),
        contains('Usage: /expense <amount>'),
        reason: 'amount "$bad"',
      );
    }
  });

  test('an amount too large to store is refused, not wrapped', () {
    // both used to escape the bot: int.parse overflow, then a ×100 wrap that
    // left a negative amount for the check constraint to reject
    for (final huge in ['999999999999999999999', '92233720368547759']) {
      expect(
        say('/expense $huge house', at(6, 9, 0)),
        contains('Usage: /expense <amount>'),
        reason: 'amount "$huge"',
      );
    }
    expect(store.finance.between(at(6, 0, 0), DateTime(2026, 12, 7)), isEmpty);

    // the ceiling itself is still a real amount
    expect(
      say('/income 10000000000 gift', at(6, 9, 0)),
      contains('Recorded ₹10000000000.00 income'),
    );
  });

  test('a new label is created on the spot, and only one category fits', () {
    final recorded = say('/income 10 gift #nope @nowhere', at(6, 9, 0));
    expect(recorded, contains('Recorded ₹10.00 income "gift"'));
    expect(recorded, contains('@nowhere #nope'));
    expect(recorded, contains('— created #nope, @nowhere.'));
    expect(
      say('/income 10 gift @a @b', at(6, 9, 0)),
      contains('One category per entry'),
    );
  });

  test('the ledger is cards, not a padded string', () {
    say('/income 100 pay', at(6, 9, 0));
    say('/expense 40 lunch', at(6, 12, 0));

    final reply = bot.handle('/list', now: at(6, 13, 0)).first;
    expect(reply.text, '2026-12-06');
    final list = reply.list!;
    expect(list.cards.map((card) => card.title), ['pay', 'lunch']);
    expect(list.cards.last.figure, '-₹40.00');
    expect(list.footer?.title, 'Net');
    expect(list.footer?.figure, '₹60.00');
  });

  test('list totals a day and takes a day like the time bot', () {
    say('/income 100 pay', at(6, 9, 0));
    say('/expense 40 lunch', at(6, 12, 0));
    say('/expense 9 dinner', at(5, 20, 0));

    final today = say('/list', at(6, 13, 0));
    expect(today, contains('pay'));
    expect(today, contains('lunch'));
    expect(today, isNot(contains('dinner')));
    expect(today, contains('Net'));
    expect(today, contains('₹60.00'));
    expect(today, contains('In ₹100.00 · Out ₹40.00'));

    expect(say('/list yesterday', at(6, 13, 0)), contains('dinner'));
    expect(say('/list 2026-02-31', at(6, 13, 0)), contains('I read days as'));
    expect(say('/list sometime', at(6, 13, 0)), contains('I read days as'));
  });

  // Editing and deleting -----------------------------------------------

  test('every card carries the id /edit and /rm take', () {
    say('/income 100 pay', at(6, 9, 0));

    final card = bot
        .handle('/list', now: at(6, 13, 0))
        .first
        .list!
        .cards
        .single;
    expect(card.meta, ['#1', '09:00']);
    expect(card.data['id'], 1);
  });

  test('/edit fixes an amount and label, and replaces the marks', () {
    label('/category add work');
    label('/tag add old');
    say('/expense 40 lunch @work #old', at(6, 12, 0));

    final edited = say('/edit 1 45 dinner #food', at(6, 12, 5));
    expect(edited, contains('Updated #1 — -₹45.00 expense "dinner" #food'));

    final listing = say('/list', at(6, 12, 6));
    expect(listing, contains('dinner'));
    expect(listing, contains('-₹45.00'));
    // the marks are replaced, the day and the kind are kept
    expect(listing, isNot(contains('#old')));
    expect(listing, isNot(contains('@work')));
    expect(listing, contains('12:00'));
  });

  test('/edit can change the kind, and refuses a bad amount', () {
    say('/expense 40 lunch', at(6, 12, 0));

    // the expense was really money in: the net total flips, not just the label
    expect(
      say('/edit 1 income 40 refund', at(6, 12, 5)),
      contains('Updated #1 — ₹40.00 income "refund"'),
    );
    expect(say('/list', at(6, 12, 6)), contains('Net | ₹40.00'));

    expect(say('/edit 1 0 lunch', at(6, 12, 7)), contains('Usage: /edit 1'));
    expect(say('/edit 1 lots lunch', at(6, 12, 8)), contains('Usage: /edit 1'));
    expect(say('/edit', at(6, 12, 9)), contains('Usage: /edit <id>'));
  });

  test('/rm deletes an entry and takes its amount out of the total', () {
    say('/income 100 pay', at(6, 9, 0));
    say('/expense 40 lunch', at(6, 12, 0));

    expect(say('/rm 9', at(6, 13, 0)), contains('No entry 9'));
    expect(say('/rm', at(6, 13, 0)), contains('Usage: /rm <id>'));

    expect(
      say('/rm 2', at(6, 13, 1)),
      contains('Deleted #2 — -₹40.00 expense "lunch"'),
    );
    final after = say('/list', at(6, 13, 2));
    expect(after, isNot(contains('lunch')));
    expect(after, contains('Net | ₹100.00'));
  });

  test('/summary adds the week up by category, uncategorised last', () {
    label('/category add work');
    label('/category add home');

    // 2026-12-06 is a Sunday: the week runs Mon 30 Nov - Sun 6 Dec
    say('/income 1500 salary @work', at(6, 9, 0));
    say('/expense 40 lunch @home', at(6, 12, 0));
    say('/expense 9 coffee @home', at(2, 8, 0));
    say('/expense 10 bus', at(6, 13, 0));
    say('/expense 99 old', at(29, 9, 0)); // last month, outside the week

    final reply = bot.handle('/summary', now: at(6, 18, 0)).single;
    expect(reply.text, 'This week — 2026-11-30..2026-12-06');

    final list = reply.list!;
    expect(list.range, '2026-11-30..2026-12-06');
    // money that belongs nowhere is a row, not a gap
    expect(list.cards.map((card) => card.title), ['home', 'work', '—']);
    expect(list.cards.first.figure, '-₹49.00');
    expect(list.cards.first.meta, ['In ₹0.00', 'Out ₹49.00']);
    expect(list.cards[1].figure, '₹1500.00');
    expect(list.cards.last.figure, '-₹10.00');
    expect(list.footer?.title, 'Net');
    expect(list.footer?.figure, '₹1441.00');

    // the JSON carries the same numbers as the cards
    final json = list.toJson();
    expect(json['range'], '2026-11-30..2026-12-06');
    final summary = json['summary']! as Map<String, Object?>;
    expect(summary['income_minor'], 150000);
    expect(summary['expense_minor'], 5900);
    final entries = json['entries']! as List;
    expect(entries[1], containsPair('net_minor', 150000));
    expect(entries.last, containsPair('net_minor', -1000));
  });

  test('/summary month starts at the first of the month', () {
    say('/income 100 pay', at(6, 9, 0));

    final reply = bot.handle('/summary month', now: at(6, 18, 0)).single;
    expect(reply.list!.range, '2026-12-01..2026-12-06');
    expect(reply.list!.cards.single.title, '—');

    expect(
      say('/summary year', at(6, 18, 0)),
      contains('Usage: /summary [week|month]'),
    );
  });

  test('/summary counts an entry made at this very instant', () {
    // regression (live NVIDIA run): with the clock frozen, entries and
    // the summary share `now`, and an exclusive end at now dropped them
    say('/expense 25 coffee', at(6, 18, 0));

    final reply = bot.handle('/summary month', now: at(6, 18, 0)).single;
    expect(reply.text, isNot(contains('Nothing recorded')));
    expect(reply.list!.cards.single.title, '—');
    expect(reply.list!.cards.single.figure, '-₹25.00');
  });

  test('/summary with nothing recorded says so', () {
    expect(
      say('/summary', at(6, 9, 0)),
      contains('Nothing recorded this week'),
    );
    expect(
      say('/summary month', at(6, 9, 0)),
      contains('Nothing recorded this month'),
    );
  });

  test('list reads a range one day at a time', () {
    say('/income 100 pay', at(1, 9, 0));
    say('/expense 40 lunch', at(2, 12, 0));

    final range = bot.handle('/list 2026-12-01..02', now: at(6, 13, 0));
    expect(range, hasLength(4)); // a plate and an In/Out line per day
    expect(range.first.text, '2026-12-01');
    expect(range.first.list!.cards.single.title, 'pay');
    expect(range[2].text, '2026-12-02');
    expect(range[2].list!.cards.single.title, 'lunch');

    expect(
      say('/list 2026-12-03..05', at(6, 13, 0)),
      contains('Nothing recorded from 2026-12-03 to 2026-12-05'),
    );
    expect(
      say('/list 2026-12-01..90', at(6, 13, 0)),
      contains('up to 31 days'),
    );
  });

  test('/undo brings a deleted entry back with its marks', () {
    label('/category add work');
    label('/tag add morning');
    say('/expense 40 lunch @work #morning', at(6, 12, 0));
    say('/rm 1', at(6, 12, 1));

    expect(
      say('/undo', at(6, 12, 2)),
      contains('Undid /rm "lunch" — back as #2.'),
    );
    final after = say('/list', at(6, 12, 3));
    expect(after, contains('lunch'));
    expect(after, contains('-₹40.00'));
    expect(after, contains('@work'));
    expect(after, contains('#morning'));

    // one level only
    expect(say('/undo', at(6, 12, 4)), contains('Nothing to undo'));
  });

  test('/undo puts an edited entry back', () {
    say('/expense 40 lunch', at(6, 12, 0));
    say('/edit 1 income 45 refund', at(6, 12, 1));

    expect(say('/undo', at(6, 12, 2)), contains('#1 is back to "lunch"'));
    final after = say('/list', at(6, 12, 3));
    expect(after, contains('-₹40.00'));
    expect(after, contains('Net | -₹40.00'));
  });

  test('a refused command leaves the last undo alone', () {
    say('/expense 40 lunch', at(6, 12, 0));
    say('/rm 1', at(6, 12, 1));

    expect(say('/edit 9 lots nope', at(6, 12, 2)), contains('No entry "9"'));
    expect(say('/undo', at(6, 12, 3)), contains('back as #2'));
  });

  test('list filters by tag and category, with and and or', () {
    label('/tag add work');
    label('/tag add home');
    label('/category add job');

    say('/expense 10 bus #work @job', at(6, 8, 0));
    say('/expense 20 lunch #home', at(6, 9, 0));
    say('/income 30 refund #work #home', at(6, 10, 0));

    final byJob = say('/list @job', at(6, 11, 0));
    expect(byJob, contains('bus'));
    expect(byJob, isNot(contains('lunch')));

    final both = say('/list #work and #home', at(6, 11, 0));
    expect(both, contains('refund'));
    expect(both, isNot(contains('bus')));

    final either = say('/list #work or #home', at(6, 11, 0));
    expect(either, contains('bus'));
    expect(either, contains('lunch'));
    expect(either, contains('refund'));

    expect(
      say('/list #nothing', at(6, 11, 0)),
      contains('Nothing recorded today yet'),
    );
  });
}
