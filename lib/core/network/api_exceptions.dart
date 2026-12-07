abstract class AppException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic originalError;

  const AppException(this.message, {this.statusCode, this.originalError});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([String message = 'Sem ligação à internet'])
      : super(message);
}

class ServerException extends AppException {
  const ServerException([
    String message = 'Erro no servidor',
    int? statusCode,
  ]) : super(message, statusCode: statusCode);
}

class AuthException extends AppException {
  const AuthException([String message = 'Sessão expirada. Faça login novamente.'])
      : super(message);
}

class NotFoundException extends AppException {
  const NotFoundException([String message = 'Recurso não encontrado'])
      : super(message);
}

class ValidationException extends AppException {
  final Map<String, String> fieldErrors;

  const ValidationException({
    String message = 'Dados inválidos',
    this.fieldErrors = const {},
  }) : super(message);
}
