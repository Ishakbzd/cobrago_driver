import 'package:cobrago_driver/app.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/di/injector.dart';
import 'package:flutter/widgets.dart';

/// Environment bootstrap only. Wiring lives in `core/di`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await configureDependencies(config: config);
  runApp(CobragoDriverApp(config: config));
}
