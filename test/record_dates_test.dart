import 'package:air_cargo/presentation/record_dates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show launch, tap;

void main() {
  test('Inclusive date boundaries, local timestamps and open ranges', () {
    final start = DateTime(2026, 12, 20), end = DateTime(2026, 12, 25);
    final dates = RecordDates(from: start, to: end);
    expect(dates.includes(start.toUtc()), isTrue);
    expect(
      dates.includes(DateTime(2026, 12, 25, 23, 59, 59, 999, 999).toUtc()),
      isTrue,
    );
    expect(dates.includes(DateTime(2026, 12, 26)), isFalse);
    expect(dates.includes(DateTime(2026, 12, 19, 23)), isFalse);
    expect(RecordDates(from: start).includes(DateTime(2027)), isTrue);
    expect(RecordDates(to: end).includes(DateTime(2025)), isTrue);
  });

  testWidgets(
    'Both pickers, Today and Reset update records without changing points',
    (t) async {
      await launch(t, const Size(1280, 840));
      await tap(t, 'Explore demo');
      await tap(t, 'Customers');
      await tap(t, 'Meridian Tech');
      expect(find.text('9 total'), findsOneWidget);
      for (final label in ['From', 'To']) {
        await tap(t, label);
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tap(t, 'OK');
      }
      expect(find.text('9 total'), findsNothing);
      expect(find.text('70 points'), findsOneWidget);
      await tap(t, 'Reset');
      expect(find.text('9 total'), findsOneWidget);
      await tap(t, 'Today');
      expect(find.text('9 total'), findsNothing);
    },
  );
}
