class Address {
  final String id;
  final String label;
  final String fullAddress;
  final String city;
  final String province;
  final String? postalCode;
  final String phone;
  final bool isDefault;

  const Address({
    required this.id,
    required this.label,
    required this.fullAddress,
    required this.city,
    required this.province,
    this.postalCode,
    required this.phone,
    this.isDefault = false,
  });
}
