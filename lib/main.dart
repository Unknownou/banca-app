import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/network/api_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!EnvConfig.current.useMockData) {
    await ApiClient.initialize();
  }

  runApp(const ProviderScope(child: BancaApp()));
}
