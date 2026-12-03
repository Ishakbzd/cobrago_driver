import 'package:cobrago_driver/app/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_localized.dart';

void main() {
  testWidgets(
    'the placeholder shows the app title and the signed-in text and labels '
    'the settings action',
    (tester) async {
      await pumpLocalized(tester, const HomePage());

      expect(find.text(l10nOf(tester).appTitle), findsOneWidget);
      expect(find.text(l10nOf(tester).homeSignedInMessage), findsOneWidget);
      expect(find.byTooltip(l10nOf(tester).sessionsTitle), findsOneWidget);
    },
  );

  testWidgets('the settings action points at the sessions route', (
    tester,
  ) async {
    var opened = false;

    await pumpLocalized(
      tester,
      HomePage(onOpenSessions: () => opened = true),
    );
    await tester.tap(find.byKey(const Key('openSessions')));

    expect(opened, isTrue);
  });
}
