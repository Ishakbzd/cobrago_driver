import 'package:cobrago_driver/app/router.dart';
import 'package:cobrago_driver/core/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The app-level home placeholder (O-9): no feature state, replaced by the
/// real home in T-05.
class HomePage extends StatelessWidget {
  const HomePage({this.onOpenSessions, super.key});

  /// Overrides the settings navigation, so a test can prove the wiring
  /// without a router. Production leaves it unset and goes to the sessions
  /// route.
  final VoidCallback? onOpenSessions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            key: const Key('openSessions'),
            tooltip: l10n.sessionsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () {
              final openSessions = onOpenSessions;
              if (openSessions != null) {
                openSessions();
              } else {
                context.go(AppRoutes.sessions);
              }
            },
          ),
        ],
      ),
      body: Center(child: Text(l10n.homeSignedInMessage)),
    );
  }
}
