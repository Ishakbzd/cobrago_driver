import 'package:cobrago_driver/features/auth_session/presentation/pages/deactivated_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/pump_localized.dart';
import '../../../../helpers/test_auth_bloc.dart';

void main() {
  testWidgets('the page shows the message and sign-out as its only action', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpLocalized(
      tester,
      const DeactivatedPage(),
      authBloc: bloc,
    );
    await tester.pumpAndSettle();

    expect(find.text(l10nOf(tester).deactivatedTitle), findsOneWidget);
    expect(find.text(l10nOf(tester).deactivatedMessage), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text(l10nOf(tester).signOutButton), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);

    bloc.close().ignore();
    repo.dispose().ignore();
  });

  testWidgets('tapping sign out asks the bloc to sign out', (tester) async {
    final repo = FakeAuthRepository();
    final bloc = buildTestAuthBloc(repo);

    await pumpLocalized(
      tester,
      const DeactivatedPage(),
      authBloc: bloc,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signOut')));
    await tester.pumpAndSettle();

    expect(repo.signOutCalls, 1);

    bloc.close().ignore();
    repo.dispose().ignore();
  });
}
