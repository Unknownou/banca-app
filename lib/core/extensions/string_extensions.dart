extension StringX on String {
  String get initials => isEmpty
      ? ''
      : split(' ')
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join();

  String get capitalizeFirst =>
      isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';

  String get capitalizeWords =>
      split(' ').map((w) => w.capitalizeFirst).join(' ');

  bool get isValidEmail =>
      RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(this);

  bool get isValidMozambicanPhone {
    final cleaned = replaceAll(RegExp(r'[\s\-\+]'), '');
    return cleaned.length >= 9 && RegExp(r'^\d+$').hasMatch(cleaned);
  }

  String get maskPhone {
    if (length < 4) return this;
    return '${substring(0, 3)}***${substring(length - 3)}';
  }
}
