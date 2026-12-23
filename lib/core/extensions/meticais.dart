/// Zero-cost type-safe currency wrapper for Mozambican Meticais.
/// Compiles away entirely — no runtime overhead.

/// Espaço de não-quebra: o número e o "MT" nunca ficam em linhas diferentes, e
/// "1 499" não se parte a meio num cartão estreito.
const String _nbsp = '\u00A0';

/// "1499" -> "1 499", "-1234567" -> "-1 234 567".
///
/// Sem isto, "1499 MT" e "14990 MT" liam-se quase iguais de relance: o olho
/// precisa do espaço para ver a ordem de grandeza.
String _agruparMilhares(String inteiro) {
  final negativo = inteiro.startsWith('-');
  final digitos = negativo ? inteiro.substring(1) : inteiro;
  final b = StringBuffer(negativo ? '-' : '');
  for (var i = 0; i < digitos.length; i++) {
    if (i > 0 && (digitos.length - i) % 3 == 0) b.write(_nbsp);
    b.write(digitos[i]);
  }
  return b.toString();
}

extension type const Meticais(double value) {
  Meticais operator +(Meticais other) => Meticais(value + other.value);
  Meticais operator -(Meticais other) => Meticais(value - other.value);
  Meticais operator *(num factor) => Meticais(value * factor);

  bool operator >(Meticais other) => value > other.value;
  bool operator <(Meticais other) => value < other.value;
  bool operator >=(Meticais other) => value >= other.value;
  bool operator <=(Meticais other) => value <= other.value;

  String get formatted =>
      '${_agruparMilhares(value.toStringAsFixed(0))}${_nbsp}MT';

  /// Com duas casas e vírgula decimal, como se escreve em português.
  String get formattedWithDecimals {
    final partes = value.toStringAsFixed(2).split('.');
    return '${_agruparMilhares(partes[0])},${partes[1]}${_nbsp}MT';
  }

  Meticais clampPositive() => Meticais(value.clamp(0, double.infinity));

  int? discountPercentFrom(Meticais original) {
    if (original.value <= value) return null;
    return ((1 - value / original.value) * 100).round();
  }
}

extension DoubleToMeticais on double {
  Meticais get mt => Meticais(this);
}

extension IntToMeticais on int {
  Meticais get mt => Meticais(toDouble());
}
