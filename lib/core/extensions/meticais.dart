/// Zero-cost type-safe currency wrapper for Mozambican Meticais.
/// Compiles away entirely — no runtime overhead.
extension type const Meticais(double value) {
  Meticais operator +(Meticais other) => Meticais(value + other.value);
  Meticais operator -(Meticais other) => Meticais(value - other.value);
  Meticais operator *(num factor) => Meticais(value * factor);

  bool operator >(Meticais other) => value > other.value;
  bool operator <(Meticais other) => value < other.value;
  bool operator >=(Meticais other) => value >= other.value;
  bool operator <=(Meticais other) => value <= other.value;

  String get formatted => '${value.toStringAsFixed(0)} MT';
  String get formattedWithDecimals => '${value.toStringAsFixed(2)} MT';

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
