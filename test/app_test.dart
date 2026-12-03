import 'dart:async';

import 'package:cobrago_driver/app.dart';
import 'package:cobrago_driver/app/pages/home_page.dart';
import 'package:cobrago_driver/app/pages/splash_page.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/deactivated_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sessions_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_localized.dart';
import 'helpers/test_auth_bloc.dart';

AppConfig _config(String env) {
  return AppConfig.fromMap({
    'APP_ENV': env,
    'API_BASE_URL': 'https://api.example.com',
  });
}

void main() {
  // Blocs are created inside each test body, not in `setUp`: the body runs in
  // a fake-async zone and a bloc made outside it never finishes its restore,
  // so the splash (and its indeterminate spinner) would never settle.
  FakeAuthRepository? repository;
  AuthBloc? authBloc;

  tearDown(() {
    // Fire and forget: a bloc made in the test's fake-async zone cannot be
    // awaited afterwards, and the suite discards the VM anyway. The plain
    // `test`/`blocTest` cases in the feature own the awaited-close coverage.
    authBloc?.close().ignore();
    repository?.dispose().ignore();
    authBloc = null;
    repository = null;
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required FakeAuthRepository repo,
    required AuthBloc bloc,
    String env = 'dev',
  }) async {
    await tester.pumpWidget(
      CobragoDriverApp(
        config: _config(env),
        authBloc: bloc,
        createSessionsBloc: () => buildTestSessionsBloc(repo),
        iqaluitTime: IqaluitTime(),
      ),
    );
  }

  testWidgets('the shell shows the splash while restore is still pending', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..restoreGate = Completer<void>();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pump();

    expect(find.byType(SplashPage), findsOneWidget);

    repo.restoreGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a signed-out restore shows the sign-in page', (tester) async {
    final repo = FakeAuthRepository()..restoreResult = const SignedOut();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('an activated restore shows the home placeholder', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..restoreResult = const SignedInActivated();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(l10nOf(tester).appTitle), findsOneWidget);
    expect(find.text(l10nOf(tester).homeSignedInMessage), findsOneWidget);
  });

  testWidgets('signing in from the page shows the home placeholder', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..restoreResult = const SignedOut();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('identifierField')),
      'driver@example.com',
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'secret',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();

    expect(repo.signInCalls, 1);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('a deactivated restore shows only the deactivated screen', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..restoreResult = const SignedInDeactivated();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();

    expect(find.byType(DeactivatedPage), findsOneWidget);
    expect(find.byType(SignInPage), findsNothing);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('an expiry signal returns to sign-in with the short '
      'explanation', (tester) async {
    final repo = FakeAuthRepository()
      ..restoreResult = const SignedInActivated();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    repo.states.add(const SessionExpired());
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
    expect(
      find.text(l10nOf(tester).sessionExpiredMessage),
      findsOneWidget,
    );
  });

  testWidgets('the debug banner is shown in dev and hidden in prod', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..restoreResult = const SignedOut();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    final devApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(devApp.debugShowCheckedModeBanner, isTrue);

    await pumpApp(tester, repo: repo, bloc: bloc, env: 'prod');
    final prodApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(prodApp.debugShowCheckedModeBanner, isFalse);
  });

  testWidgets('the settings action opens the sessions page', (tester) async {
    final repo = FakeAuthRepository()
      ..restoreResult = const SignedInActivated();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('openSessions')));
    await tester.pumpAndSettle();

    expect(find.byType(SessionsPage), findsOneWidget);
  });

  testWidgets('signing out from the sessions page returns to sign-in', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..restoreResult = const SignedInActivated();
    final bloc = buildTestAuthBloc(repo);
    repository = repo;
    authBloc = bloc;

    await pumpApp(tester, repo: repo, bloc: bloc);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('openSessions')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOutThisDevice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSignOut')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);
    expect(find.byType(SignInPage), findsOneWidget);
  });
}
