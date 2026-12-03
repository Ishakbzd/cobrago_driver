import 'package:cobrago_driver/app.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/di/injector.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter/widgets.dart';

/// Environment bootstrap only. Wiring lives in `core/di`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final container = await configureDependencies(config: config);
  runApp(
    CobragoDriverApp(
      config: config,
      authBloc: container<AuthBloc>(),
      createSessionsBloc: () => container.get<SessionsBloc>(),
      iqaluitTime: container<IqaluitTime>(),
    ),
  );
}
