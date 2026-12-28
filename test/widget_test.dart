import 'dart:async';
import 'package:air_cargo/application/workspace.dart';
import 'package:air_cargo/data/demo.dart';
import 'package:air_cargo/domain/account.dart';
import 'package:air_cargo/domain/cargo.dart';
import 'package:air_cargo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class TestAuth implements AuthRepository {
  final events = StreamController<Account?>();
  @override
  Stream<Account?> get session => events.stream;
  @override
  Future<void> signIn(String email, String password) async =>
      events.add(Account('1', 'User', email));
  @override
  Future<bool> register(String email, String password, String name) async =>
      false;
  @override
  Future<void> sendReset(String email) async {}
  @override
  Future<void> setPassword(String password) async =>
      events.add(const Account('1', 'User', 'test@example.org'));
  @override
  Future<void> signOut() async => events.add(null);
}

Future<void> wait(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  await t.pump(const Duration(milliseconds: 500));
}

Future<TestAuth> launch(WidgetTester t, Size size) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  final auth = TestAuth();
  addTearDown(auth.events.close);
  await t.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWithValue(auth)],
      child: AirCargo(repository: DemoCargo()),
    ),
  );
  auth.events.add(null);
  await wait(t);
  return auth;
}

Future<void> tap(WidgetTester t, String title) async {
  final target = find.text(title).last;
  await wait(t);
  await t.ensureVisible(target);
  await t.pump();
  await t.tap(target);
  await wait(t);
}

void main() {
  testWidgets('Recovery opens password form and sign out clears open routes', (
    t,
  ) async {
    final auth = await launch(t, const Size(390, 844));
    auth.events.add(
      const Account('1', 'User', 'test@example.org', recovering: true),
    );
    await wait(t);
    expect(find.text('Set a new password'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'new-password');
    await tap(t, 'Update password');
    await tap(t, 'New');
    expect(find.text('New shipment'), findsOneWidget);
    await auth.signOut();
    await wait(t);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('New shipment'), findsNothing);
  });

  testWidgets('Email validation, registration, recovery and sign in', (
    t,
  ) async {
    await launch(t, const Size(1280, 860));
    await tap(t, 'Sign in');
    expect(find.text('Enter a valid email address'), findsOneWidget);
    await tap(t, 'Create account');
    expect(find.text('Full name'), findsOneWidget);
    for (final (i, value) in [
      'Sam',
      'test@example.org',
      'password123',
    ].indexed) {
      await t.enterText(find.byType(TextFormField).at(i), value);
    }
    await tap(t, 'Create account');
    expect(find.textContaining('confirmation link'), findsOneWidget);
    await tap(t, 'Forgot password?');
    await t.enterText(find.byType(TextFormField).first, 'test@example.org');
    await tap(t, 'Send reset link');
    expect(find.textContaining('on its way'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'test@example.org');
    await t.enterText(find.byType(TextFormField).last, 'password123');
    await tap(t, 'Sign in');
    expect(find.text('Recent shipments'), findsOneWidget);
  });

  for (final width in [360.0, 1024.0, 1440.0]) {
    testWidgets('Demo navigation and tracking at $width', (t) async {
      await launch(t, Size(width, 820));
      await tap(t, 'Explore demo');
      expect(find.text('Recent shipments'), findsOneWidget);
      await tap(t, 'All shipments');
      await t.enterText(find.byType(TextField).first, '17620938472');
      await wait(t);
      await tap(t, '176-20938472');
      await tap(t, 'Mark as accepted');
      await tap(t, 'Confirm');
      expect(find.text('Mark as in transit'), findsOneWidget);
      await t.pageBack();
      await wait(t);
      await tap(t, 'Activity');
      expect(find.textContaining('176-20938472 · Accepted'), findsOneWidget);
    });
  }

  testWidgets('Create and edit a shipment', (t) async {
    await launch(t, const Size(390, 844));
    await tap(t, 'Explore demo');
    await tap(t, 'New');
    await tap(t, 'Create shipment');
    expect(find.text('Required'), findsWidgets);
    for (final (i, value) in [
      '12345678901',
      'RGN',
      'SIN',
      'SQ123',
      'Shipper',
      '',
      '',
      'Buyer',
      'Books',
      '2',
      '4.5',
    ].indexed) {
      final input = find.byType(TextFormField).at(i);
      await t.ensureVisible(input);
      await t.enterText(input, value);
    }
    await tap(t, 'Create shipment');
    await wait(t);
    expect(find.text('123-45678901'), findsOneWidget);
    await tap(t, 'Edit');
    await t.enterText(find.byType(TextFormField).at(5), '+95 9 123456');
    await t.enterText(find.byType(TextFormField).at(6), '12 Main St\nYangon');
    await t.enterText(find.byType(TextFormField).at(8), 'Paper');
    await tap(t, 'Save changes');
    expect(find.text('Paper'), findsOneWidget);
    expect(find.text('+95 9 123456'), findsOneWidget);
    expect(find.text('12 Main St\nYangon'), findsOneWidget);
  });

  test(
    'Milestones cannot skip stages or reopen a cancelled shipment',
    () async {
      final demo = DemoCargo();
      final container = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(demo)],
      );
      addTearDown(container.dispose);
      final rows = await container.read(shipmentsProvider.future);
      final s = rows.firstWhere((s) => s.stage == Stage.booked);
      final controller = container.read(shipmentsProvider.notifier);
      expect(
        () => controller.advance(s, Stage.arrived),
        throwsA(isA<CargoError>()),
      );
      final cancelled = await controller.advance(s, Stage.cancelled);
      expect(
        () => controller.advance(cancelled, Stage.booked),
        throwsA(isA<CargoError>()),
      );
      expect(demo.create(s.cargo), throwsA(isA<CargoError>()));
    },
  );
}
