import '../../core/models/address.dart';

abstract class AddressRepository {
  Future<List<Address>> getAll();
  Future<Address?> getDefault();
  Future<Address> add(Address address);
  Future<Address> update(Address address);
  Future<void> delete(String id);
  Future<void> setDefault(String id);
}
