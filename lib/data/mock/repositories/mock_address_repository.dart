import '../../../core/models/address.dart';
import '../../repositories/address_repository.dart';

class MockAddressRepository implements AddressRepository {
  final List<Address> _addresses = [
    const Address(
      id: 'a1',
      label: 'Casa',
      fullAddress: 'Av. Eduardo Mondlane, 1234',
      city: 'Maputo',
      province: 'Maputo',
      phone: '+258 84 123 4567',
      isDefault: true,
    ),
    const Address(
      id: 'a2',
      label: 'Trabalho',
      fullAddress: 'Rua da Resistência, 456',
      city: 'Maputo',
      province: 'Maputo',
      phone: '+258 84 123 4567',
    ),
  ];

  @override
  Future<List<Address>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List.from(_addresses);
  }

  @override
  Future<Address?> getDefault() async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _addresses.firstWhere((a) => a.isDefault);
    } catch (_) {
      return _addresses.isNotEmpty ? _addresses.first : null;
    }
  }

  @override
  Future<Address> add(Address address) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final newAddress = Address(
      id: 'a${DateTime.now().millisecondsSinceEpoch}',
      label: address.label,
      fullAddress: address.fullAddress,
      city: address.city,
      province: address.province,
      reference: address.reference,
      phone: address.phone,
      isDefault: address.isDefault,
    );
    if (newAddress.isDefault) {
      for (var i = 0; i < _addresses.length; i++) {
        _addresses[i] = _addresses[i].copyWith(isDefault: false);
      }
    }
    _addresses.add(newAddress);
    return newAddress;
  }

  @override
  Future<Address> update(Address address) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _addresses.indexWhere((a) => a.id == address.id);
    if (index >= 0) {
      if (address.isDefault) {
        for (var i = 0; i < _addresses.length; i++) {
          _addresses[i] = _addresses[i].copyWith(isDefault: false);
        }
      }
      _addresses[index] = address;
    }
    return address;
  }

  @override
  Future<void> delete(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _addresses.removeWhere((a) => a.id == id);
  }

  @override
  Future<void> setDefault(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] =
          _addresses[i].copyWith(isDefault: _addresses[i].id == id);
    }
  }
}
