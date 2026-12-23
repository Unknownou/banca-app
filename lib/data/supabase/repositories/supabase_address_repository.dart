import '../../../core/models/address.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/address_repository.dart';

/// The user's addresses; row-level security limits every query to their own.
class SupabaseAddressRepository implements AddressRepository {
  String? get _userId => ApiClient.auth.currentUser?.id;

  Map<String, dynamic> _row(Address a) => a.toJson()..remove('id');

  @override
  Future<List<Address>> getAll() async {
    final id = _userId;
    if (id == null) return [];
    final data = await ApiClient.client
        .from('addresses')
        .select()
        .eq('user_id', id)
        .order('is_default', ascending: false)
        .order('created_at');
    return data.map(Address.fromJson).toList();
  }

  @override
  Future<Address?> getDefault() async {
    final all = await getAll();
    return all.isEmpty ? null : all.first;
  }

  @override
  Future<Address> add(Address address) async {
    final first = (await getAll()).isEmpty;
    final row = _row(address)..['is_default'] = first || address.isDefault;
    final data = await ApiClient.client
        .from('addresses')
        .insert(row)
        .select()
        .single();
    return Address.fromJson(data);
  }

  @override
  Future<Address> update(Address address) async {
    final data = await ApiClient.client
        .from('addresses')
        .update(_row(address))
        .eq('id', address.id)
        .select()
        .single();
    return Address.fromJson(data);
  }

  @override
  Future<void> delete(String id) async {
    await ApiClient.client.from('addresses').delete().eq('id', id);
  }

  @override
  Future<void> setDefault(String id) async {
    final user = _userId;
    if (user == null) return;
    await ApiClient.client
        .from('addresses')
        .update({'is_default': false})
        .eq('user_id', user);
    await ApiClient.client
        .from('addresses')
        .update({'is_default': true})
        .eq('id', id);
  }
}
