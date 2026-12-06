import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

DateTime at(int day, int hour, int minute) =>
    DateTime(2026, 12, day, hour, minute);

void main() {
  late SessionStore store;
  late FinanceBot bot;
  late TimeBot labels;

  setUp(() {
    store = SessionStore.memory();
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
