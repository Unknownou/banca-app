/// Turns any failure into a sentence a person can act on.
String friendlyError(Object error) {
  final text = error.toString();
  final lower = text.toLowerCase();
  bool has(List<String> parts) => parts.any(lower.contains);

  if (has([
    'socketexception',
    'clientexception',
    'failed to fetch',
    'failed host lookup',
    'network is unreachable',
    'connection refused',
    'connection closed',
    'xmlhttprequest',
    'retryablefetch',
  ])) {
    return 'Sem ligação à internet. Verifique a rede e tente novamente.';
  }
  if (has(['timeoutexception', 'timed out'])) {
    return 'O servidor demorou a responder. Tente novamente.';
  }
  if (has(['invalid login credentials', 'invalid_credentials'])) {
    return 'Número ou senha incorrectos';
  }
  if (has([
    'jwt expired',
    'refresh_token_not_found',
    'session_not_found',
    'not authenticated',
    'pgrst301',
  ])) {
    return 'Sessão expirada. Faça login novamente.';
  }
  // A base de dados recusou por permissões: texto técnico em inglês, que não
  // diz a quem usa a app o que fazer.
  if (has(['permission denied', 'row-level security', '42501'])) {
    return 'Não tem permissão para fazer isto. Se a sessão expirou, entre de novo.';
  }
  if (has(['too many requests', 'rate limit', 'status: 429'])) {
    return 'Muitas tentativas. Aguarde um minuto.';
  }
  // messages written by our own server
  final server = RegExp(r'message: (.*?), code: P0001').firstMatch(text)?[1];
  if (server != null) return server;
  final refused = RegExp(r'details: \{error: (.*?)\}').firstMatch(text)?[1];
  if (refused != null) return refused;
  final plain = text
      .replaceFirst(RegExp(r'^(Exception|Bad state|StateError): '), '')
      .trim();
  // anything that still looks like code is not for people
  if (plain.isEmpty ||
      plain.length > 200 ||
      RegExp(
        r'exception|\{|status(code)?:|null check',
        caseSensitive: false,
      ).hasMatch(plain) ||
      // Erros do próprio Dart, por exemplo "LateInitializationError: Field ''
      // has not been initialized": não dizem nada a quem usa a app.
      RegExp(r'\b[A-Za-z]+Error\b').hasMatch(plain)) {
    return 'Algo correu mal. Tente novamente.';
  }
  return plain;
}
