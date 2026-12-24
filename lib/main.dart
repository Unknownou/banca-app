import 'core/utils/share.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/network/api_client.dart';
import 'core/notifications/push_service.dart';

void main() async {
  startLink; // keep the opening address before the router changes it
  WidgetsFlutterBinding.ensureInitialized();

  if (!EnvConfig.current.useMockData) {
    await ApiClient.initialize();
    await PushService.initialize();
  }

  runApp(const ProviderScope(child: BancaApp()));
}
