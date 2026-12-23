class Address {
  final String id;
  final String label;
  final String fullAddress;
  final String city;
  final String province;
  final String? reference;
  final String? phone;
  final bool isDefault;
  final double? lat;
  final double? lng;

  const Address({
    required this.id,
    required this.label,
    required this.fullAddress,
    required this.city,
    required this.province,
    this.reference,
    this.phone,
    this.isDefault = false,
    this.lat,
    this.lng,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'] as String,
      label: json['label'] as String,
      fullAddress: json['full_address'] as String,
      city: json['city'] as String,
      province: json['province'] as String,
      reference: json['reference'] as String?,
      phone: json['phone'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'full_address': fullAddress,
      'city': city,
      'province': province,
      'reference': reference,
      'phone': phone,
      'is_default': isDefault,
      'lat': lat,
      'lng': lng,
    };
  }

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
      lat: lat,
      lng: lng,
    );
  }
}
