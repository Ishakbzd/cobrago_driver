import 'package:cobrago_driver/app.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:flutter/widgets.dart';

/// Environment bootstrap only. Wiring lives in `core/di` from T-02.
void main() {
  runApp(CobragoDriverApp(config: AppConfig.fromEnvironment()));
}
