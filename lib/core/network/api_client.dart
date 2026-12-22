import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';

class ApiClient {
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: EnvConfig.current.supabaseUrl,
      anonKey: EnvConfig.current.supabaseAnonKey,
    );
  }

  static GoTrueClient get auth => client.auth;
  static SupabaseStorageClient get storage => client.storage;

  static Future<Map<String, dynamic>> rpc(
    String functionName, {
    Map<String, dynamic>? params,
  }) async {
    final response = await client.rpc(functionName, params: params);
    return response as Map<String, dynamic>;
  }

  static Future<List<Map<String, dynamic>>> rpcList(
    String functionName, {
    Map<String, dynamic>? params,
  }) async {
    final response = await client.rpc(functionName, params: params);
    return List<Map<String, dynamic>>.from(response as List);
  }

  static Future<String> uploadFile({
    required String bucket,
    required String path,
    required dynamic file,
  }) async {
    await storage.from(bucket).upload(path, file);
    return storage.from(bucket).getPublicUrl(path);
  }
}
