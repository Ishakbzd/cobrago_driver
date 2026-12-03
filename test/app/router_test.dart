import 'dart:async';

import 'package:cobrago_driver/app/router.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the guard keeps an unknown session on the splash route', () {
    expect(routerRedirect(const AuthUnknown(), location: '/'), '/splash');
    expect(
      routerRedirect(const AuthUnknown(), location: '/sessions'),
      '/splash',
    );
    expect(routerRedirect(const AuthUnknown(), location: '/splash'), isNull);
  });

  test('the guard sends a signed-out driver to sign-in', () {
    expect(routerRedirect(const AuthSignedOut(), location: '/'), '/sign-in');
    expect(
      routerRedirect(const AuthSignedOut(), location: '/sessions'),
      '/sign-in',
    );
    expect(routerRedirect(const AuthSignedOut(), location: '/sign-in'), isNull);
  });

  test('the guard sends an activated driver from an auth route to home', () {
    for (final location in ['/sign-in', '/splash', '/deactivated']) {
      expect(
        routerRedirect(const AuthSignedInActivated(), location: location),
        '/',
        reason: 'from $location',
      );
    }
  });

  test('the guard leaves an activated driver on the current signed-in '
      'route', () {
    expect(
      routerRedirect(const AuthSignedInActivated(), location: '/'),
      isNull,
    );
    expect(
      routerRedirect(const AuthSignedInActivated(), location: '/sessions'),
      isNull,
    );
  });

  test('the guard sends a deactivated driver to the deactivated screen', () {
    expect(
      routerRedirect(const AuthSignedInDeactivated(), location: '/'),
      '/deactivated',
    );
    expect(
      routerRedirect(
        const AuthSignedInDeactivated(),
        location: '/deactivated',
      ),
      isNull,
    );
  });

  test('the guard sends an expired session to sign-in', () {
    expect(
      routerRedirect(const AuthSessionExpired(), location: '/sessions'),
      '/sign-in',
    );
    expect(
      routerRedirect(const AuthSessionExpired(), location: '/sign-in'),
      isNull,
    );
  });

  test('submitting and failed states do not redirect', () {
    for (final location in ['/', '/sign-in', '/sessions']) {
      expect(
        routerRedirect(const AuthSubmitting(), location: location),
        isNull,
      );
      expect(
        routerRedirect(const AuthFailed(NetworkFailure()), location: location),
        isNull,
        reason: 'a failure is not a sign-out (O-5, O-10)',
      );
    }
  });

  test('the router refresh bridge forwards every bloc state', () async {
    final states = StreamController<AuthBlocState>.broadcast();
    final refresh = RouterRefresh(states.stream);
    var notifications = 0;
    refresh.addListener(() => notifications++);

    states.add(const AuthSignedOut());
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 1);

    states.add(const AuthSignedInActivated());
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 2);

    refresh.dispose();
    await states.close();
  });
}
