import 'dart:typed_data';

/// What someone sends to open a stall. Photos are the files from the device.
class SellerApplication {
  final String nuit;
  final String biNumber;
  final String storeName;
  final String storeCategory;
  final Uint8List biFront;
  final Uint8List biBack;
  final Uint8List selfie;
  final Uint8List establishment;

  const SellerApplication({
    required this.nuit,
    required this.biNumber,
    required this.storeName,
    required this.storeCategory,
    required this.biFront,
    required this.biBack,
    required this.selfie,
    required this.establishment,
  });
}
