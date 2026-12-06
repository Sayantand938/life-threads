import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

DateTime at(int day, int hour, int minute) =>
    DateTime(2026, 12, day, hour, minute);

void main() {
  late SessionStore store;
  late TodoBot bot;
  late TimeBot labels;

  setUp(() {
    store = SessionStore.memory();
    bot = TodoBot(store);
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

  test('a task can be added, listed, ticked off and deleted', () {
    expect(
      say('/add water the plants', at(6, 9, 0)),
      contains('Added #1 "water the plants"'),
    );
    expect(say('/list', at(6, 9, 1)), contains('water the plants'));
    expect(say('/list', at(6, 9, 1)), contains('1 item'));

    expect(say('/done 1', at(6, 9, 2)), contains('Done: "water the plants"'));
    expect(say('/done 1', at(6, 9, 3)), contains('already done'));
    expect(say('/list', at(6, 9, 4)), contains('Nothing on the list'));

    expect(say('/list done', at(6, 9, 4)), contains('✓ water the plants'));
    expect(say('/list all', at(6, 9, 4)), contains('water the plants'));

    expect(say('/rm 1', at(6, 9, 5)), contains('Deleted #1'));
    expect(say('/list all', at(6, 9, 6)), contains('Nothing on the list'));
    expect(store.todos.list(), isEmpty);
  });

  test('the list is cards, not a padded string', () {
    say('/add water the plants', at(6, 9, 0));

    final reply = bot.handle('/list', now: at(6, 9, 1)).first;
    expect(reply.text, startsWith('open'));
    final card = reply.list!.cards.single;
    expect(card.title, 'water the plants');
    expect(card.meta, ['#1']);
    // the status is the card's figure, so the right column reads the same in
    // every bot
    expect(card.figure, 'open');
  });

  test('a task takes labels, and a new one is created on the spot', () {
    labels.handle('/tag add errand', now: at(6, 8, 0));
    labels.handle('/category add home', now: at(6, 8, 0));

    expect(
      say('/add buy stamps #errand @home', at(6, 9, 0)),
      contains('Added #1 "buy stamps" @home #errand'),
    );
    final invented = say('/add post the letter #post @errand2', at(6, 9, 0));
    expect(invented, contains('Added #2 "post the letter"'));
    expect(invented, contains('— created #post, @errand2.'));
    expect(
      labels.handle('/tag list', now: at(6, 9, 1)).first.text,
      contains('#post'),
    );
    expect(say('/add #nope', at(6, 9, 0)), contains('Usage: /add'));
    expect(say('/add x @a @b', at(6, 9, 0)), contains('One category per todo'));
  });

  test('done and rm need an id that exists', () {
    expect(say('/done 99', at(6, 9, 0)), contains('No todo 99'));
    expect(say('/rm x', at(6, 9, 0)), contains('No todo x'));
    expect(say('/list never', at(6, 9, 0)), contains('I read /list as open'));
  });

  test('list filters with and and or', () {
    labels.handle('/tag add work', now: at(6, 8, 0));
    labels.handle('/tag add home', now: at(6, 8, 0));

    say('/add file taxes #work', at(6, 9, 0));
    say('/add buy milk #home', at(6, 9, 1));
    say('/add call bank #work #home', at(6, 9, 2));

    final both = say('/list #work and #home', at(6, 9, 3));
    expect(both, contains('call bank'));
    expect(both, isNot(contains('file taxes')));

    final either = say('/list #work or #home', at(6, 9, 3));
    expect(either, contains('file taxes'));
    expect(either, contains('buy milk'));

    expect(say('/list #nothing', at(6, 9, 3)), contains('Nothing matches'));

    // a lone sigil names nothing: it is not a filter and not a scope
    expect(say('/list #', at(6, 9, 3)), contains('buy milk'));
  });
}
