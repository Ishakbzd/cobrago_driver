import 'dart:async';

import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:cobrago_driver/features/auth_session/presentation/pages/sessions_page.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/pump_localized.dart';
import '../../../../helpers/test_auth_bloc.dart';

DeviceSession _session({
  required String id,
  required String name,
  required DateTime createdAt,
  DateTime? lastUsedAt,
}) {
  return DeviceSession(
    id: id,
    name: name,
    createdAt: createdAt,
    lastUsedAt: lastUsedAt,
  );
}

void main() {
  late IqaluitTime time;

  setUp(() => time = IqaluitTime());

  Future<void> pumpSessions(
    WidgetTester tester, {
    required FakeAuthRepository repo,
    required SessionsBloc bloc,
  }) {
    return pumpLocalized(
      tester,
      SessionsPage(iqaluitTime: time),
      authBloc: buildTestAuthBloc(repo),
      sessionsBloc: bloc,
    );
  }

  testWidgets('the page shows progress while the list loads', (tester) async {
    final repo = FakeAuthRepository()..listSessionsGate = Completer<void>();
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.listSessionsGate!.complete();
    await tester.pumpAndSettle();
    repo.dispose().ignore();
  });

  testWidgets(
    'the list shows each name with its created and last-used time in '
    'Iqaluit, and never for an unused one',
    (tester) async {
      final repo = FakeAuthRepository()
        ..listSessionsResult = const Success<List<DeviceSession>>([]);
      final bloc = buildTestSessionsBloc(repo);

      final tablet = _session(
        id: '1',
        name: 'Garage tablet',
        createdAt: DateTime.utc(2026, 11, 30, 9, 15),
        lastUsedAt: DateTime.utc(2026, 12, 1, 2, 45),
      );
      final spare = _session(
        id: '2',
        name: 'Spare tablet',
        createdAt: DateTime.utc(2026, 11, 2, 18),
      );
      repo.listSessionsResult = Success<List<DeviceSession>>([tablet, spare]);

      await pumpSessions(tester, repo: repo, bloc: bloc);
      bloc.add(const LoadSessions());
      await tester.pumpAndSettle();

      expect(find.text('Garage tablet'), findsOneWidget);
      expect(find.text('Spare tablet'), findsOneWidget);
      expect(
        find.text(l10nOf(tester).sessionCreated(time.format(tablet.createdAt))),
        findsOneWidget,
      );
      expect(
        find.text(
          l10nOf(tester).sessionLastUsed(time.format(tablet.lastUsedAt!)),
        ),
        findsOneWidget,
      );
      expect(find.text(l10nOf(tester).sessionNeverUsed), findsOneWidget);

      repo.dispose().ignore();
    },
  );

  testWidgets('a failed load shows the message and retry loads again', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..listSessionsResult = const Failure<List<DeviceSession>>(
        NetworkFailure(),
      );
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pumpAndSettle();

    expect(find.text(l10nOf(tester).errorNetwork), findsOneWidget);
    expect(repo.listSessionsCalls, 1);

    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();

    expect(repo.listSessionsCalls, 2);

    repo.dispose().ignore();
  });

  testWidgets('both sign-out actions ask for confirmation and cancel changes '
      'nothing', (tester) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOutThisDevice')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancelSignOut')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.byKey(const Key('signOutEverywhere')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancelSignOutEverywhere')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    expect(repo.signOutCalls, 0);
    expect(repo.signOutEverywhereCalls, 0);

    repo.dispose().ignore();
  });

  testWidgets('confirming sign out this device asks the bloc to sign out', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOutThisDevice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSignOut')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);

    repo.dispose().ignore();
  });

  testWidgets('confirming sign out everywhere asks the bloc to sign out '
      'everywhere', (tester) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOutEverywhere')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSignOutEverywhere')));
    await tester.pumpAndSettle();

    expect(repo.signOutEverywhereCalls, 1);

    repo.dispose().ignore();
  });

  testWidgets('an offline sign out everywhere keeps the page and shows the '
      'failure', (tester) async {
    final repo = FakeAuthRepository()
      ..signOutEverywhereResult = const Failure<void>(NetworkFailure());
    final bloc = buildTestSessionsBloc(repo);

    await pumpSessions(tester, repo: repo, bloc: bloc);
    bloc.add(const LoadSessions());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOutEverywhere')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSignOutEverywhere')));
    await tester.pumpAndSettle();

    expect(find.byType(SessionsPage), findsOneWidget);
    expect(find.text(l10nOf(tester).errorNetwork), findsOneWidget);

    repo.dispose().ignore();
  });
}
