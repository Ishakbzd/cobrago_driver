import 'package:cobrago_driver/app/router.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/l10n/generated/app_localizations.dart';
import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:cobrago_driver/core/theme/app_theme.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The application root of `ARCHITECTURE.md` section 4: Material 3 theme,
/// localization, the router and the `AuthBloc` above every page.
class CobragoDriverApp extends StatefulWidget {
  const CobragoDriverApp({
    required this.config,
    required this.authBloc,
    required this.createSessionsBloc,
    required this.iqaluitTime,
    super.key,
  });

  final AppConfig config;
  final AuthBloc authBloc;
  final SessionsBloc Function() createSessionsBloc;
  final IqaluitTime iqaluitTime;

  @override
  State<CobragoDriverApp> createState() => _CobragoDriverAppState();
}

class _CobragoDriverAppState extends State<CobragoDriverApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter(
      authBloc: widget.authBloc,
      createSessionsBloc: widget.createSessionsBloc,
      iqaluitTime: widget.iqaluitTime,
    );
    // The store is read once per start (DRV-F01 section 3).
    widget.authBloc.add(const AppStarted());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: widget.authBloc,
      child: MaterialApp.router(
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: widget.config.isDev,
        theme: AppTheme.light(),
        routerConfig: _router,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }
}
