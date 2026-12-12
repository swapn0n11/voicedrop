import 'package:flutter_test/flutter_test.dart';
import 'package:voicedrop/models/action_item.dart';
import 'package:voicedrop/services/local_task_parser.dart';

void main() {
  group('LocalTaskParser', () {
    const parser = LocalTaskParser();
    final fixedNow = DateTime(2026, 12, 12, 10, 0);

    test('splits a messy voice ramble into structured action items', () {
      const transcript =
          'Uh remind me to call Maya tomorrow at 3pm, also pick up coffee beans and oat milk today, and urgent fix the billing webhook before 6pm';

      final items = parser.parse(transcript, now: fixedNow);

      expect(items, hasLength(3));

      expect(items[0].title, 'Call Maya');
      expect(items[0].dueLabel, 'Tomorrow · 3 PM');
      expect(items[0].tag, 'reach-out');
      expect(items[0].priority, TaskPriority.normal);

      expect(items[1].title, 'Pick up coffee beans and oat milk');
      expect(items[1].dueLabel, 'Today');
      expect(items[1].tag, 'errand');

      expect(items[2].title, 'Fix the billing webhook');
      expect(items[2].dueLabel, '6 PM');
      expect(items[2].priority, TaskPriority.high);
      expect(items[2].tag, 'work');
    });

    test('preserves compound noun phrases with "and"', () {
      final items = parser.parse('Buy bread and butter tonight', now: fixedNow);

      expect(items, hasLength(1));
      expect(items.first.title, 'Buy bread and butter');
      expect(items.first.dueLabel, 'Tonight');
      expect(items.first.tag, 'errand');
    });

    test('extracts explicit #tags and low priority cues', () {
      final items = parser.parse(
        'Maybe reorganize the garage #weekend-project eventually',
        now: fixedNow,
      );

      expect(items, hasLength(1));
      expect(items.first.title, 'Reorganize the garage');
      expect(items.first.tag, 'weekend-project');
      expect(items.first.priority, TaskPriority.low);
    });

    test('returns empty list for blank or filler-only transcripts', () {
      expect(parser.parse('   '), isEmpty);
      expect(parser.parse('uh um'), isEmpty);
    });
  });
}
