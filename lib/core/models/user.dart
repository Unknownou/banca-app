enum KycStatus { none, pending, approved, rejected }

class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final String province;
  final bool isSeller;
  final bool isAdmin;

  /// The account works as a courier and only sees the courier area.
  final bool isCourier;

  /// Shown to the person and to support.
  final String publicId;
  final DateTime createdAt;

  // KYC fields (seller)
  final KycStatus kycStatus;
  final String? nuit;
  final String? biNumber;
  final String? biPhotoFrontUrl;
  final String? biPhotoBackUrl;
  final String? selfieUrl;
  final String? establishmentPhotoUrl;
  final String? kycRejectionReason;

  // Wallet reference
  final String? walletId;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    required this.province,
    this.isSeller = false,
    this.isAdmin = false,
    this.isCourier = false,
    this.publicId = '',
    required this.createdAt,
    this.kycStatus = KycStatus.none,
    this.nuit,
    this.biNumber,
    this.biPhotoFrontUrl,
    this.biPhotoBackUrl,
    this.selfieUrl,
    this.establishmentPhotoUrl,
    this.kycRejectionReason,
    this.walletId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String,
      avatarUrl: json['avatar_url'] as String?,
      province: json['province'] as String? ?? 'Maputo',
      isSeller: json['is_seller'] as bool? ?? false,
      isAdmin: json['is_admin'] as bool? ?? false,
      isCourier: json['is_courier'] as bool? ?? false,
      publicId: json['public_id'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      kycStatus: KycStatus.values.firstWhere(
        (e) => e.name == (json['kyc_status'] as String? ?? 'none'),
        orElse: () => KycStatus.none,
      ),
      nuit: json['nuit'] as String?,
      biNumber: json['bi_number'] as String?,
      biPhotoFrontUrl: json['bi_photo_front_url'] as String?,
      biPhotoBackUrl: json['bi_photo_back_url'] as String?,
      selfieUrl: json['selfie_url'] as String?,
      establishmentPhotoUrl: json['establishment_photo_url'] as String?,
      kycRejectionReason: json['kyc_rejection_reason'] as String?,
      walletId: json['wallet_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'province': province,
      'is_seller': isSeller,
      'is_admin': isAdmin,
      'is_courier': isCourier,
      'public_id': publicId,
      'created_at': createdAt.toIso8601String(),
      'kyc_status': kycStatus.name,
      'nuit': nuit,
      'bi_number': biNumber,
      'bi_photo_front_url': biPhotoFrontUrl,
      'bi_photo_back_url': biPhotoBackUrl,
      'selfie_url': selfieUrl,
      'establishment_photo_url': establishmentPhotoUrl,
      'kyc_rejection_reason': kycRejectionReason,
      'wallet_id': walletId,
    };
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? province,
    bool? isSeller,
    bool? isAdmin,
    bool? isCourier,
    String? publicId,
    DateTime? createdAt,
    KycStatus? kycStatus,
    String? nuit,
    String? biNumber,
    String? biPhotoFrontUrl,
    String? biPhotoBackUrl,
    String? selfieUrl,
    String? establishmentPhotoUrl,
    String? kycRejectionReason,
    String? walletId,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      province: province ?? this.province,
      isSeller: isSeller ?? this.isSeller,
      isAdmin: isAdmin ?? this.isAdmin,
      isCourier: isCourier ?? this.isCourier,
      publicId: publicId ?? this.publicId,
      createdAt: createdAt ?? this.createdAt,
      kycStatus: kycStatus ?? this.kycStatus,
      nuit: nuit ?? this.nuit,
      biNumber: biNumber ?? this.biNumber,
      biPhotoFrontUrl: biPhotoFrontUrl ?? this.biPhotoFrontUrl,
      biPhotoBackUrl: biPhotoBackUrl ?? this.biPhotoBackUrl,
      selfieUrl: selfieUrl ?? this.selfieUrl,
      establishmentPhotoUrl:
          establishmentPhotoUrl ?? this.establishmentPhotoUrl,
      kycRejectionReason: kycRejectionReason ?? this.kycRejectionReason,
      walletId: walletId ?? this.walletId,
    );
  }
}
