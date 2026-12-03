import 'dart:async';

import 'package:cobrago_driver/app/pages/home_page.dart';
import 'package:cobrago_driver/app/pages/splash_page.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/deactivated_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sessions_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sign_in_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The routes of `DRV-F01` section 3 and `ARCHITECTURE.md` section 10.
///
/// The table lives in `app/`, the composition root, because it imports pages
/// and `core` may not depend on a feature (O-8).
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String signIn = '/sign-in';
  static const String home = '/';
  static const String sessions = '/sessions';
  static const String deactivated = '/deactivated';

  /// The routes a signed-in, activated driver may not stay on.
  static const Set<String> authOnly = {splash, signIn, deactivated};
}

/// The router guard, a pure function of the session state and the current
/// location (O-8, O-10).
///
/// A `null` answer means "stay". Unknown keeps the splash, a failure or a
/// submission never redirects, because a failure is not a sign-out (O-5).
String? routerRedirect(AuthBlocState state, {required String location}) {
  return switch (state) {
    AuthUnknown() => location == AppRoutes.splash ? null : AppRoutes.splash,
    AuthSignedOut() || AuthSessionExpired() =>
      location == AppRoutes.signIn ? null : AppRoutes.signIn,
    AuthSignedInDeactivated() =>
      location == AppRoutes.deactivated ? null : AppRoutes.deactivated,
    AuthSignedInActivated() =>
      AppRoutes.authOnly.contains(location) ? AppRoutes.home : null,
    AuthSubmitting() || AuthFailed() => null,
  };
}

/// Bridges the Bloc stream to the `Listenable` that `GoRouter` refreshes on.
class RouterRefresh extends ChangeNotifier {
  RouterRefresh(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel().ignore();
    super.dispose();
  }
}

/// Builds the app router. The guard reads only [AuthBloc]
/// (`ARCHITECTURE.md` sections 6 and 10).
GoRouter createRouter({
  required AuthBloc authBloc,
  required SessionsBloc Function() createSessionsBloc,
  required IqaluitTime iqaluitTime,
}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: RouterRefresh(authBloc.stream),
    redirect: (_, state) =>
        routerRedirect(authBloc.state, location: state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, _) => const SignInPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.sessions,
        builder: (_, _) => BlocProvider<SessionsBloc>(
          create: (_) => createSessionsBloc()..add(const LoadSessions()),
          child: SessionsPage(iqaluitTime: iqaluitTime),
        ),
      ),
      GoRoute(
        path: AppRoutes.deactivated,
        builder: (_, _) => const DeactivatedPage(),
      ),
    ],
  );
}
