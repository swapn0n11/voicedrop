import 'package:flutter_test/flutter_test.dart';
import 'package:voicedrop/services/due_date_resolver.dart';

void main() {
  group('DueDateResolver', () {
    const resolver = DueDateResolver();
    final refNow = DateTime(2026, 12, 12, 10, 0); // Saturday Dec 12, 10:00 AM

    test('resolves "Tomorrow · 3 PM" to next day 15:00', () {
      final result = resolver.resolve('Tomorrow · 3 PM', now: refNow);
      expect(result, DateTime(2026, 12, 13, 15, 0));
    });

    test('resolves "6 PM" on same day when still in the future', () {
      final result = resolver.resolve('6 PM', now: refNow);
      expect(result, DateTime(2026, 12, 12, 18, 0));
    });

    test('rolls time-only label to next day when already passed', () {
      final lateRef = DateTime(2026, 12, 12, 20, 0);
      final result = resolver.resolve('6 PM', now: lateRef);
      expect(result, DateTime(2026, 12, 13, 18, 0));
    });

    test('resolves "Tonight" to 19:00', () {
      final result = resolver.resolve('Tonight', now: refNow);
      expect(result, DateTime(2026, 12, 12, 19, 0));
    });

    test('resolves weekday names to upcoming occurrence', () {
      final result = resolver.resolve('Monday · 9 AM', now: refNow);
      expect(result, DateTime(2026, 12, 14, 9, 0));
    });

    test('returns null for blank or unparseable labels', () {
      expect(resolver.resolve(null, now: refNow), isNull);
      expect(resolver.resolve('', now: refNow), isNull);
      expect(resolver.resolve('someday', now: refNow), isNull);
    });
  });
}
