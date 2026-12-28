import 'cargo.dart';

String displayName(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ');
String customerKey(String value) => displayName(value).toLowerCase();

class Contact {
  const Contact(
    this.name, {
    this.id,
    this.phone = '',
    this.email = '',
    this.notes = '',
  });
  final String? id;
  final String name, phone, email, notes;
  String get key => customerKey(name);
}

abstract interface class CustomerRepository {
  Future<List<Contact>> contacts();
  Future<Contact> saveContact(Contact contact);
}

abstract interface class WorkspaceRepository
    implements CargoRepository, CustomerRepository {}

enum Tier {
  bronze('Bronze', 0),
  silver('Silver', 50),
  gold('Gold', 100),
  platinum('Platinum', 250);

  const Tier(this.label, this.minimum);
  final int minimum;
  final String label;
  Tier? get next => this == platinum ? null : values[index + 1];
}

class Customer {
  Customer(this.contact, this.records);
  static const pointsPerDelivery = 10;
  final Contact contact;
  final List<Shipment> records;
  bool sent(Shipment s) => customerKey(s.cargo.shipper) == contact.key;
  bool received(Shipment s) => customerKey(s.cargo.consignee) == contact.key;
  int credit(Shipment s) =>
      sent(s) && s.stage == Stage.delivered ? pointsPerDelivery : 0;
  late final int points = records.fold<int>(0, (sum, s) => sum + credit(s));
  late final Tier tier = Tier.values.lastWhere((t) => points >= t.minimum);
  late final int open = records.where((s) => !s.stage.closed).length;
  late final int delivered = records
      .where((s) => s.stage == Stage.delivered)
      .length;
  DateTime? get lastUpdate => records.firstOrNull?.updated.toLocal();
  bool matches(String query) {
    final q = customerKey(query);
    if (q.isEmpty) return true;
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    return contact.key.contains(q) ||
        contact.email.toLowerCase().contains(q) ||
        (digits.isNotEmpty &&
            RegExp(r'^[0-9+().\s-]+$').hasMatch(q) &&
            contact.phone.replaceAll(RegExp(r'[^0-9]'), '').contains(digits)) ||
        records.any(
          (s) =>
              s.cargo.awb.contains(q) ||
              s.cargo.awb.replaceAll('-', '').contains(q),
        );
  }
}

// Include both roles on old waybills even before an operator saves contact details.
Map<String, Customer> buildDirectory(
  List<Contact> contacts,
  List<Shipment> shipments,
) {
  final names = {for (final contact in contacts) contact.key: contact};
  final groups = <String, List<Shipment>>{};
  for (final s in shipments) {
    final parties = <String>{};
    for (final name in [s.cargo.shipper, s.cargo.consignee]) {
      final key = customerKey(name);
      if (!parties.add(key)) continue;
      names.putIfAbsent(key, () => Contact(displayName(name)));
      (groups[key] ??= []).add(s);
    }
  }
  return names.map((key, contact) {
    final records = groups[key] ?? <Shipment>[];
    records.sort((a, b) => b.updated.compareTo(a.updated));
    return MapEntry(key, Customer(contact, List.unmodifiable(records)));
  });
}
