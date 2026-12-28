import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/account.dart';
import '../domain/cargo.dart';
import '../domain/customers.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this.client);
  final SupabaseClient client;
  String get redirect => kIsWeb
      ? Uri.base.resolve('.').toString()
      : 'com.aircargo.aircargo://auth/';
  @override
  Stream<Account?> get session async* {
    bool recovering = false;
    await for (final change in client.auth.onAuthStateChange) {
      if (change.event == AuthChangeEvent.passwordRecovery) recovering = true;
      if (change.event == AuthChangeEvent.signedOut ||
          change.event == AuthChangeEvent.userUpdated) {
        recovering = false;
      }
      final user = change.session?.user;
      if (user == null) {
        yield null;
        continue;
      }
      final name = user.userMetadata?['name'];
      yield Account(
        user.id,
        name is String && name.trim().isNotEmpty
            ? name.trim()
            : user.email?.split('@').first ?? 'Operator',
        user.email ?? '',
        recovering: recovering,
      );
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    await client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> register(String email, String password, String name) async {
    final result = await client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
      emailRedirectTo: redirect,
    );
    return result.session != null;
  }

  @override
  Future<void> sendReset(String email) =>
      client.auth.resetPasswordForEmail(email, redirectTo: redirect);
  @override
  Future<void> setPassword(String password) async {
    await client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> signOut() => client.auth.signOut(scope: SignOutScope.local);
}

typedef Row = Map<String, dynamic>;
Stage _parse(String key) =>
    key == 'in_transit' ? Stage.inTransit : Stage.values.byName(key);

Shipment decodeShipment(Row row) => Shipment(
  row['id'],
  Cargo(
    awb: row['awb'],
    origin: row['origin'],
    destination: row['destination'],
    shipper: row['shipper'],
    shipperPhone: row['shipper_phone'] ?? '',
    shipperAddress: row['shipper_address'] ?? '',
    consignee: row['consignee'],
    description: row['description'],
    pieces: row['pieces'],
    weight: (row['weight_kg'] as num).toDouble(),
    flight: row['flight'],
    eta: DateTime.parse(row['eta']),
  ),
  [
    for (final e in row['history'])
      (stage: _parse(e['status']), time: DateTime.parse(e['at']).toLocal()),
  ],
  DateTime.parse(row['updated_at']),
);

Row _encode(Cargo c) => {
  'awb': c.awb,
  'origin': c.origin,
  'destination': c.destination,
  'shipper': c.shipper,
  'shipper_phone': c.shipperPhone.isEmpty ? null : c.shipperPhone,
  'shipper_address': c.shipperAddress.isEmpty ? null : c.shipperAddress,
  'consignee': c.consignee,
  'description': c.description,
  'pieces': c.pieces,
  'weight_kg': c.weight,
  'flight': c.flight,
  'eta': c.eta.toIso8601String().split('T').first,
};

class SupabaseCargo implements WorkspaceRepository {
  SupabaseCargo(this.client);
  final SupabaseClient client;

  Contact _contact(Row row) => Contact(
    row['name'],
    id: row['id'],
    phone: row['phone'],
    email: row['email'],
    notes: row['notes'],
  );

  @override
  Future<List<Contact>> contacts() async {
    final result = <Contact>[];
    const size = 500;
    for (int start = 0; ; start += size) {
      final rows = await client
          .from('customer_contacts')
          .select()
          .order('id')
          .range(start, start + size - 1);
      result.addAll(rows.map(_contact));
      if (rows.length < size) return result;
    }
  }

  @override
  Future<Contact> saveContact(Contact contact) async {
    final table = client.from('customer_contacts');
    final fields = {
      'phone': contact.phone,
      'email': contact.email,
      'notes': contact.notes,
    };
    try {
      final row = contact.id == null
          ? await table
                .insert({'name': contact.name, ...fields})
                .select()
                .single()
          : await table.update(fields).eq('id', contact.id!).select().single();
      return _contact(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const CargoError(
          'This customer already exists. Refresh the list to see their profile.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<List<Shipment>> all() async {
    final result = <Shipment>[];
    const size = 500;
    for (int start = 0; ; start += size) {
      final rows = await client
          .from('shipments')
          .select()
          .order('updated_at', ascending: false)
          .order('id')
          .range(start, start + size - 1);
      result.addAll(rows.map(decodeShipment));
      if (rows.length < size) return result;
    }
  }

  @override
  Future<Shipment> create(Cargo cargo) async => decodeShipment(
    await client.from('shipments').insert(_encode(cargo)).select().single(),
  );
  Future<Shipment> _update(Shipment original, Row values) async {
    final row = await client
        .from('shipments')
        .update(values)
        .eq('id', original.id)
        .eq('updated_at', original.updated.toUtc().toIso8601String())
        .select()
        .maybeSingle();
    if (row == null) {
      throw const CargoError(
        'This shipment has changed. Refresh and try again.',
      );
    }
    return decodeShipment(row);
  }

  @override
  Future<Shipment> edit(Shipment original, Cargo cargo) =>
      _update(original, _encode(cargo));
  @override
  Future<Shipment> advance(Shipment original, Stage stage) => _update(
    original,
    {'status': stage == Stage.inTransit ? 'in_transit' : stage.name},
  );
}

String messageFor(Object error) {
  if (error is CargoError) return error.message;
  if (error is AuthException) {
    return switch (error.code) {
      'invalid_credentials' => 'Check your email and password and try again.',
      'email_not_confirmed' => 'Confirm your email before signing in.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Please wait a few minutes before trying again.',
      'weak_password' => 'Choose a stronger password and try again.',
      'same_password' => 'Choose a different password.',
      _ =>
        error is AuthRetryableFetchException
            ? 'Unable to connect. Check your connection and try again.'
            : 'Unable to complete authentication. Check your details and try again.',
    };
  }
  if (error is PostgrestException && error.code == '23505') {
    return 'That air waybill is already in your workspace.';
  }
  return 'Unable to complete this request. Check your connection and try again.';
}
