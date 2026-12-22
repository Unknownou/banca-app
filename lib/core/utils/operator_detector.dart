enum MobileOperator { mpesa, emola, mkesh, unknown }

class OperatorInfo {
  final MobileOperator operator_;
  final String name;
  final String shortName;

  const OperatorInfo({
    required this.operator_,
    required this.name,
    required this.shortName,
  });

  static const mpesa = OperatorInfo(
    operator_: MobileOperator.mpesa,
    name: 'Vodacom M-Pesa',
    shortName: 'M-Pesa',
  );

  static const emola = OperatorInfo(
    operator_: MobileOperator.emola,
    name: 'Movitel e-Mola',
    shortName: 'e-Mola',
  );

  static const mkesh = OperatorInfo(
    operator_: MobileOperator.mkesh,
    name: 'Tmcel Mkesh',
    shortName: 'Mkesh',
  );

  static const unknown = OperatorInfo(
    operator_: MobileOperator.unknown,
    name: 'Desconhecida',
    shortName: '??',
  );
}

class OperatorDetector {
  static String normalize(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('258') && digits.length >= 11) {
      return digits.substring(3);
    }
    return digits;
  }

  static OperatorInfo detect(String phone) {
    final digits = normalize(phone);
    if (digits.length < 2) return OperatorInfo.unknown;
    final prefix = digits.substring(0, 2);
    switch (prefix) {
      case '84' || '85':
        return OperatorInfo.mpesa;
      case '82' || '83':
        return OperatorInfo.emola;
      case '86' || '87':
        return OperatorInfo.mkesh;
      default:
        return OperatorInfo.unknown;
    }
  }

  static bool isValidMzPhone(String phone) {
    final digits = normalize(phone);
    if (digits.length != 9) return false;
    final prefix = digits.substring(0, 2);
    return ['82', '83', '84', '85', '86', '87'].contains(prefix);
  }

  static String formatDisplay(String phone) {
    final digits = normalize(phone);
    if (digits.length != 9) return phone;
    return '+258 ${digits.substring(0, 2)} ${digits.substring(2, 5)} ${digits.substring(5)}';
  }
}
