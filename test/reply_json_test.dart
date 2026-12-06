import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_threads/life_threads.dart';

void main() {
  test('a list copies as indented JSON a model can read', () {
    const list = ReplyList(
      [
        ReplyCard(
          'deep work',
          figure: '1:15',
          meta: ['09:30-10:45'],
          category: 'work',
          tags: ['focus', 'admin'],
          data: {'minutes': 75, 'running': false},
        ),
      ],
      bot: 'time_tracker',
      date: '2026-12-06',
      summary: {'minutes': 75, 'total': '1:15'},
      footer: ReplyCard('Total', figure: '1:15'),
    );

    // indented, so it pastes as something a person can also read
    expect(list.json, contains('\n  "bot": "time_tracker"'));
    expect(list.json, isNot(contains('Total'))); // the footer is the summary

    final decoded = jsonDecode(list.json) as Map<String, Object?>;
    expect(decoded['bot'], 'time_tracker');
    expect(decoded['date'], '2026-12-06');
    expect(decoded['summary'], {'minutes': 75, 'total': '1:15'});
    expect(decoded['entries'], [
      {
        'title': 'deep work',
        'figure': '1:15',
        'category': 'work',
        'tags': ['focus', 'admin'],
        'minutes': 75,
        'running': false,
      },
    ]);
  });

  test('an entry without a figure, a category or a day still writes keys', () {
    const list = ReplyList([
      ReplyCard('water the plants', tags: []),
    ], bot: 'todo_list');

    final entry = (list.toJson()['entries']! as List).single;
    expect(entry, {
      'title': 'water the plants',
      'category': null,
      'tags': <String>[],
    });
    expect(
      list.toJson(),
      containsPair('date', null),
      reason:
          'a todo list has no day, and the key stays so the shape is stable',
    );
    expect(list.toJson(), isNot(contains('summary')));
  });
}
