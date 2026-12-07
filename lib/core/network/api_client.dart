import 'api_endpoints.dart';

class ApiClient {
  final String baseUrl;
  String? _authToken;

  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? ApiEndpoints.baseUrl;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  String? get authToken => _authToken;

  Map<String, String> get headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  // TODO: Implement actual HTTP methods when backend is ready
  // Future<Map<String, dynamic>> get(String path) async { ... }
  // Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) async { ... }
  // Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) async { ... }
  // Future<void> delete(String path) async { ... }
}
