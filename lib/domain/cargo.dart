enum Stage {
  booked('Booked'),
  accepted('Accepted'),
  inTransit('In transit'),
  arrived('Arrived'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const Stage(this.label);
  final String label;
  bool get closed => this == delivered || this == cancelled;
  bool get cancellable => this == booked || this == accepted;
  Stage? get next => closed ? null : values[index + 1];
}

String normalizeAwb(String value) {
  final digits = value.replaceAll(RegExp(r'[\s-]'), '');
  return digits.length == 11
      ? '${digits.substring(0, 3)}-${digits.substring(3)}'
      : value.trim();
}

class Cargo {
  const Cargo({
    required this.awb,
    required this.origin,
    required this.destination,
    required this.shipper,
    this.shipperPhone = '',
    this.shipperAddress = '',
    required this.consignee,
    required this.description,
    required this.flight,
    required this.pieces,
    required this.weight,
    required this.eta,
  });
  final String awb,
      origin,
      destination,
      shipper,
      shipperPhone,
      shipperAddress,
      consignee,
      description,
      flight;
  final int pieces;
  final double weight;
  final DateTime eta;

  bool matches(String query) {
    final term = query.trim().toLowerCase();
    return [
      awb,
      awb.replaceAll('-', ''),
      origin,
      destination,
      shipper,
      consignee,
      description,
      flight,
    ].any((v) => v.toLowerCase().contains(term));
  }
}

typedef Milestone = ({Stage stage, DateTime time});

class Shipment {
  const Shipment(this.id, this.cargo, this.history, this.updated);
  final String id;
  final Cargo cargo;
  final List<Milestone> history;
  final DateTime updated;
  Stage get stage => history.last.stage;
  bool overdue(DateTime now) =>
      !stage.closed &&
      cargo.eta.isBefore(DateTime(now.year, now.month, now.day));
}

class CargoError implements Exception {
  const CargoError(this.message);
  final String message;
}

abstract interface class CargoRepository {
  Future<List<Shipment>> all();
  Future<Shipment> create(Cargo cargo);
  Future<Shipment> edit(Shipment original, Cargo cargo);
  Future<Shipment> advance(Shipment original, Stage stage);
}
