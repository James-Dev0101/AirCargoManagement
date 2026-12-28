import '../domain/cargo.dart';
import '../domain/customers.dart';

class DemoCargo implements WorkspaceRepository {
  final _contacts = <String, Contact>{
    'meridian tech': const Contact(
      'Meridian Tech',
      id: 'meridian tech',
      email: 'shipping@meridian.example',
      notes: 'Send delivery updates by email.',
    ),
    'gulf exports': const Contact(
      'Gulf Exports',
      id: 'gulf exports',
      email: 'cargo@gulf.example',
    ),
  };

  @override
  Future<List<Contact>> contacts() async => _contacts.values.toList();
  @override
  Future<Contact> saveContact(Contact c) async {
    if (c.id == null && _contacts.containsKey(c.key)) {
      throw const CargoError('This customer already exists.');
    }
    return _contacts[c.key] = Contact(
      c.name,
      id: c.key,
      phone: c.phone,
      email: c.email,
      notes: c.notes,
    );
  }

  final _rows = <String, Shipment>{};
  int _serial = 0;
  DemoCargo() {
    final now = DateTime.now();
    final samples = [
      (
        '618-48291036',
        'SIN',
        'LHR',
        'SQ 322',
        'Meridian Tech',
        'Atlas Retail',
        'Electronics',
        24,
        480.0,
        1,
        Stage.inTransit,
      ),
      (
        '176-20938472',
        'DXB',
        'FRA',
        'EK 045',
        'Gulf Exports',
        'Rhine Goods',
        'Textiles',
        12,
        325.5,
        2,
        Stage.booked,
      ),
      (
        '217-58493012',
        'BKK',
        'RGN',
        'TG 305',
        'Siam Flora',
        'Golden Leaf',
        'Fresh flowers',
        8,
        125.0,
        0,
        Stage.arrived,
      ),
      (
        '160-39281043',
        'HKG',
        'LAX',
        'CX 880',
        'Vector Audio',
        'West Audio',
        'Audio equipment',
        40,
        850.0,
        -1,
        Stage.delivered,
      ),
      (
        '125-20948562',
        'LHR',
        'JFK',
        'BA 117',
        'London Works',
        'NY Tools',
        'Machine parts',
        6,
        215.0,
        -1,
        Stage.accepted,
      ),
      (
        '157-58923471',
        'DOH',
        'SIN',
        'QR 944',
        'Falcon Trade',
        'Lion Group',
        'Garments',
        14,
        380.0,
        1,
        Stage.inTransit,
      ),
      (
        '618-28395472',
        'NRT',
        'SIN',
        'SQ 637',
        'Sora Optics',
        'Meridian Tech',
        'Optical lenses',
        3,
        48.0,
        -2,
        Stage.delivered,
      ),
      (
        '176-38491028',
        'DXB',
        'BKK',
        'EK 372',
        'Gulf Exports',
        'Siam Market',
        'Home goods',
        16,
        624.0,
        3,
        Stage.booked,
      ),
      for (int i = 0; i < 7; i++)
        (
          '618-9012040$i',
          'SIN',
          i.isEven ? 'LHR' : 'HKG',
          'SQ 322',
          'Meridian Tech',
          'Atlas Retail',
          'Electronics',
          10,
          145.0,
          -2,
          Stage.delivered,
        ),
    ];
    for (final (awb, o, d, f, s, c, item, n, kg, days, stage) in samples) {
      final cargo = Cargo(
        awb: awb,
        origin: o,
        destination: d,
        flight: f,
        shipper: s,
        consignee: c,
        description: item,
        pieces: n,
        weight: kg,
        eta: DateTime(now.year, now.month, now.day + days),
      );
      final time = now.subtract(Duration(hours: _serial * 5, minutes: 18));
      final id = (++_serial).toString();
      _rows[id] = Shipment(id, cargo, [
        for (int i = 0; i <= stage.index; i++)
          (
            stage: Stage.values[i],
            time: time.subtract(Duration(hours: (stage.index - i) * 7)),
          ),
      ], time);
    }
  }
  @override
  Future<List<Shipment>> all() async =>
      _rows.values.toList()..sort((a, b) => b.updated.compareTo(a.updated));
  Shipment _save(Shipment s) {
    if (_rows.values.any((v) => v.id != s.id && s.cargo.awb == v.cargo.awb)) {
      throw const CargoError('That air waybill is already in your workspace.');
    }
    return _rows[s.id] = s;
  }

  @override
  Future<Shipment> create(Cargo cargo) async {
    final now = DateTime.now();
    return _save(
      Shipment((++_serial).toString(), cargo, [
        (stage: Stage.booked, time: now),
      ], now),
    );
  }

  @override
  Future<Shipment> edit(Shipment original, Cargo cargo) async =>
      _save(Shipment(original.id, cargo, original.history, DateTime.now()));
  @override
  Future<Shipment> advance(Shipment original, Stage stage) async {
    final now = DateTime.now();
    return _save(
      Shipment(original.id, original.cargo, [
        ...original.history,
        (stage: stage, time: now),
      ], now),
    );
  }
}
