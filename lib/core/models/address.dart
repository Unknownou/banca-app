class Address {
  final String id;
  final String label;
  final String fullAddress;
  final String city;
  final String province;
  final String? reference;
  final String? phone;
  final bool isDefault;

  const Address({
    required this.id,
    required this.label,
    required this.fullAddress,
    required this.city,
    required this.province,
    this.reference,
    this.phone,
    this.isDefault = false,
  });

  Address copyWith({
    String? label,
    String? fullAddress,
    String? city,
    String? province,
    String? reference,
    String? phone,
    bool? isDefault,
  }) {
    return Address(
      id: id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      city: city ?? this.city,
      province: province ?? this.province,
      reference: reference ?? this.reference,
      phone: phone ?? this.phone,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
