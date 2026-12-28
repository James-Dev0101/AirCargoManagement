import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/account.dart';
import '../domain/cargo.dart';
import '../domain/customers.dart';

final errorMessageProvider = Provider<String Function(Object)>(
  (_) =>
      (error) => error is CargoError ? error.message : 'Please try again.',
);

final authProvider = Provider<AuthRepository>(
  (_) => throw UnimplementedError(),
);
final sessionProvider = StreamProvider<Account?>(
  (ref) => ref.watch(authProvider).session,
);
final repositoryProvider = Provider<WorkspaceRepository>(
  (_) => throw UnimplementedError(),
);

final contactsProvider = AsyncNotifierProvider<Contacts, List<Contact>>(
  Contacts.new,
  dependencies: [repositoryProvider],
  retry: (count, error) => null,
);

final directoryProvider = Provider<Map<String, Customer>>(
  (ref) => buildDirectory(
    ref.watch(contactsProvider).value ?? const [],
    ref.watch(shipmentsProvider).value ?? const [],
  ),
  dependencies: [contactsProvider, shipmentsProvider],
);

class Contacts extends AsyncNotifier<List<Contact>> {
  @override
  Future<List<Contact>> build() => ref.watch(repositoryProvider).contacts();
  Future<Contact> save(Contact contact) async {
    final result = await ref.read(repositoryProvider).saveContact(contact);
    if (ref.mounted) {
      state = AsyncData([
        result,
        ...?state.value?.where((c) => c.key != result.key),
      ]);
    }
    return result;
  }
}

final shipmentsProvider = AsyncNotifierProvider<Shipments, List<Shipment>>(
  Shipments.new,
  dependencies: [repositoryProvider],
  retry: (count, error) => null,
);

class Shipments extends AsyncNotifier<List<Shipment>> {
  @override
  Future<List<Shipment>> build() => ref.watch(repositoryProvider).all();

  Future<Shipment> _commit(Future<Shipment> action) async {
    final updated = await action;
    if (ref.mounted) {
      state = AsyncData([
        updated,
        ...?state.value?.where((s) => s.id != updated.id),
      ]);
    }
    return updated;
  }

  Future<Shipment> save(Cargo cargo, Shipment? original) {
    final repo = ref.read(repositoryProvider);
    if (original != null && original.stage.closed) {
      throw const CargoError('This shipment is closed.');
    }
    return _commit(
      original == null ? repo.create(cargo) : repo.edit(original, cargo),
    );
  }

  Future<Shipment> advance(Shipment current, Stage target) {
    if (target != current.stage.next &&
        !(target == Stage.cancelled && current.stage.cancellable)) {
      throw const CargoError('Invalid status change.');
    }
    return _commit(ref.read(repositoryProvider).advance(current, target));
  }
}
