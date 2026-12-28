import 'package:air_cargo/domain/customers.dart';
import 'package:air_cargo/domain/cargo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show launch, tap, wait;

Shipment example(
  int index, {
  String sender = 'A',
  String recipient = 'B',
  Stage stage = Stage.delivered,
}) {
  final time = DateTime(2026, 1, index + 1);
  return Shipment(
    '$index',
    Cargo(
      awb: '111-${index.toString().padLeft(8, '0')}',
      origin: 'RGN',
      destination: 'BKK',
      shipper: sender,
      consignee: recipient,
      description: 'Books',
      flight: '',
      pieces: 1,
      weight: 2,
      eta: time,
    ),
    [(stage: stage, time: time)],
    time,
  );
}

void main() {
  test(
    'Historical waybills match normalized names, both roles, and deduplicate a shared role',
    () {
      final customers = buildDirectory(
        [
          const Contact('Alpha Trade', phone: '+95 123-456'),
          const Contact('Empty'),
        ],
        [
          example(1, sender: ' alpha   trade ', recipient: 'ALPHA TRADE'),
          example(2, sender: 'Alpha Trade', stage: Stage.inTransit),
          example(3, sender: 'Alpha Trade', stage: Stage.cancelled),
          example(4, recipient: 'Alpha Trade'),
        ],
      );
      final c = customers['alpha trade']!;
      expect(c.records.length, 4);
      expect(c.records.first.id, '4');
      expect(c.open, 1);
      expect(c.delivered, 2);
      expect(c.points, 10);
      expect(c.matches('123456'), isTrue);
      expect(c.matches('11100000001'), isTrue);
      expect(customers['empty']!.records, isEmpty);
    },
  );
  test('Tiers are computed at the exact delivery thresholds', () {
    for (final entry in {
      0: Tier.bronze,
      4: Tier.bronze,
      5: Tier.silver,
      10: Tier.gold,
      25: Tier.platinum,
    }.entries) {
      final c = Customer(const Contact('A'), List.generate(entry.key, example));
      expect(c.tier, entry.value);
    }
  });
  for (final width in [360.0, 1280.0]) {
    testWidgets('Find a profile and drill down to a waybill on $width', (
      t,
    ) async {
      await launch(t, Size(width, 840));
      await tap(t, 'Explore demo');
      await tap(t, 'Customers');
      await t.enterText(find.byType(TextField), 'meridian');
      await wait(t);
      await tap(t, 'Meridian Tech');
      expect(find.text('70 points'), findsOneWidget);
      expect(find.text('30 points to Gold'), findsOneWidget);
      if (width < 900) {
        await t.drag(find.byType(CustomScrollView).last, const Offset(0, -520));
        await wait(t);
      }
      await tap(t, '618-48291036');
      expect(find.text('Tracking history'), findsOneWidget);
      await tap(t, 'Mark as arrived');
      await tap(t, 'Confirm');
      await tap(t, 'Mark as delivered');
      await tap(t, 'Confirm');
      await t.pageBack();
      await wait(t);
      if (width < 900) {
        await t.drag(find.byType(CustomScrollView).last, const Offset(0, 740));
        await wait(t);
      }
      expect(find.text('80 points'), findsOneWidget);
    });
  }
  testWidgets('Create and edit contact, prefill sender and pick consignee', (
    t,
  ) async {
    await launch(t, const Size(1280, 820));
    await tap(t, 'Explore demo');
    await tap(t, 'Customers');
    await tap(t, 'New customer');
    await t.enterText(find.byType(TextFormField).first, 'Mango Express');
    await t.enterText(find.byType(TextFormField).at(2), 'team@example.org');
    await tap(t, 'Save customer');
    expect(find.text('0 points'), findsOneWidget);
    await tap(t, 'Edit contact');
    await t.enterText(find.byType(TextFormField).at(1), '+123456789');
    await tap(t, 'Save customer');
    await tap(t, 'New shipment');
    expect(find.text('Mango Express'), findsOneWidget);
    expect(find.text('+123456789'), findsOneWidget);
    final picker = find.byTooltip('Choose consignee');
    await t.ensureVisible(picker);
    await t.tap(picker);
    await wait(t);
    await tap(t, 'Atlas Retail');
    expect(find.text('Atlas Retail'), findsOneWidget);
  });
}
