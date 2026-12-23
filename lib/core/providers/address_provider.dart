import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/address.dart';
import 'auth_provider.dart';

final addressesProvider = FutureProvider<List<Address>>((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  final repo = ref.watch(addressRepositoryProvider);
  return repo.getAll();
});

final defaultAddressProvider = FutureProvider<Address?>((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  final repo = ref.watch(addressRepositoryProvider);
  return repo.getDefault();
});

class AddressActions {
  final Ref ref;

  AddressActions(this.ref);

  Future<Address> addAddress(Address address) async {
    final repo = ref.read(addressRepositoryProvider);
    final result = await repo.add(address);
    ref.invalidate(addressesProvider);
    ref.invalidate(defaultAddressProvider);
    return result;
  }

  Future<Address> updateAddress(Address address) async {
    final repo = ref.read(addressRepositoryProvider);
    final result = await repo.update(address);
    ref.invalidate(addressesProvider);
    ref.invalidate(defaultAddressProvider);
    return result;
  }

  Future<void> deleteAddress(String id) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.delete(id);
    ref.invalidate(addressesProvider);
    ref.invalidate(defaultAddressProvider);
  }

  Future<void> setDefault(String id) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.setDefault(id);
    ref.invalidate(addressesProvider);
    ref.invalidate(defaultAddressProvider);
  }
}

final addressActionsProvider = Provider((ref) => AddressActions(ref));
