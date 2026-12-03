import 'dart:async';

import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/pump_localized.dart';
import '../../../../helpers/test_auth_bloc.dart';

void main() {
  Future<void> pumpSignIn(
    WidgetTester tester, {
    required AuthBloc bloc,
    Size size = const Size(800, 1280),
    double textScale = 1,
  }) {
    return pumpLocalized(
      tester,
      const SignInPage(),
      authBloc: bloc,
      size: size,
      textScale: textScale,
    );
  }

  Future<void> fillAndSubmit(WidgetTester tester) async {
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
    await tester.pump();
  }

  testWidgets('the button is disabled until both fields have text', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    FilledButton buttonOf() =>
        tester.widget<FilledButton>(find.byKey(const Key('signInButton')));

    expect(buttonOf().onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('identifierField')),
      'driver@example.com',
    );
    await tester.pump();
    expect(buttonOf().onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'secret',
    );
    await tester.pump();
    expect(buttonOf().onPressed, isNotNull);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('submitting shows progress and disables the button', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..signInGate = Completer<void>();
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    await fillAndSubmit(tester);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('signInButton')))
          .onPressed,
      isNull,
    );

    repo.signInGate!.complete();
    await tester.pumpAndSettle();
    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets(
    'a wrong sign-in shows one calm message and never the backend text',
    (tester) async {
      final repo = FakeAuthRepository()
        ..signInResult = const Failure<void>(UnauthenticatedFailure());
      final bloc = buildTestAuthBloc(repo);

      await pumpSignIn(tester, bloc: bloc);
      await fillAndSubmit(tester);
      await tester.pumpAndSettle();

      expect(find.text(l10nOf(tester).signInInvalid), findsOneWidget);

      bloc.close().ignore();
      repo.dispose().ignore();
    },
  );

  testWidgets('a 422 shows the localized field error', (tester) async {
    final repo = FakeAuthRepository()
      ..signInResult = const Failure<void>(ValidationFailure());
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(
      find.text(l10nOf(tester).validationFieldError),
      findsNWidgets(2),
    );

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('a 429 shows the try-again message', (tester) async {
    final repo = FakeAuthRepository()
      ..signInResult = const Failure<void>(RateLimitedFailure());
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text(l10nOf(tester).errorRateLimited), findsOneWidget);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('an offline sign-in shows the offline message', (tester) async {
    final repo = FakeAuthRepository()
      ..signInResult = const Failure<void>(NetworkFailure());
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text(l10nOf(tester).errorNetwork), findsOneWidget);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('an expired session shows the explanation above the form', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    bloc.add(const SessionExpiredSignalled());
    await tester.pumpAndSettle();

    expect(find.text(l10nOf(tester).sessionExpiredMessage), findsOneWidget);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('the page survives text scale 2.0 without overflow', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc, textScale: 2);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('the form stays bounded at compact, medium and expanded '
      'widths', (tester) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    for (final size in [
      const Size(320, 600),
      const Size(700, 1280),
      const Size(1200, 1280),
    ]) {
      await pumpSignIn(tester, bloc: bloc, size: size);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final button = tester.getSize(find.byKey(const Key('signInButton')));
      expect(button.width, lessThanOrEqualTo(480));
    }

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('the primary button is at least 48 logical pixels tall', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpSignIn(tester, bloc: bloc);
    await tester.pumpAndSettle();

    final button = tester.getSize(find.byKey(const Key('signInButton')));
    expect(button.height, greaterThanOrEqualTo(48));

    bloc.close().ignore();
    repo.dispose().ignore();
  });
}
