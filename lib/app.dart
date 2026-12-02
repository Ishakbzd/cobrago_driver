import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:flutter/material.dart';

/// Placeholder application root. T-03 replaces it with the router, theme and
/// localization shell. It deliberately shows no user-facing text.
class CobragoDriverApp extends StatelessWidget {
  const CobragoDriverApp({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COBRAGO Driver',
      debugShowCheckedModeBanner: config.isDev,
      home: const Scaffold(),
    );
  }
}
