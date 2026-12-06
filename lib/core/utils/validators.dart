class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email é obrigatório';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Email inválido';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Telefone é obrigatório';
    }
    final cleaned = value.replaceAll(RegExp(r'[\s\-\+]'), '');
    if (cleaned.length < 9) {
      return 'Telefone deve ter pelo menos 9 dígitos';
    }
    return null;
  }

  static String? required(String? value, [String field = 'Campo']) {
    if (value == null || value.trim().isEmpty) {
      return '$field é obrigatório';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password é obrigatória';
    }
    if (value.length < 6) {
      return 'Password deve ter pelo menos 6 caracteres';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirme a password';
    }
    if (value != password) {
      return 'Passwords não coincidem';
    }
    return null;
  }

  static String? price(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Preço é obrigatório';
    }
    final price = double.tryParse(value);
    if (price == null || price <= 0) {
      return 'Preço inválido';
    }
    return null;
  }

  static String? stock(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Stock é obrigatório';
    }
    final stock = int.tryParse(value);
    if (stock == null || stock < 0) {
      return 'Stock inválido';
    }
    return null;
  }

  static String? minLength(String? value, int min, [String field = 'Campo']) {
    if (value == null || value.trim().isEmpty) {
      return '$field é obrigatório';
    }
    if (value.trim().length < min) {
      return '$field deve ter pelo menos $min caracteres';
    }
    return null;
  }
}
