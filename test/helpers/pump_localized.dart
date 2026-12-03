import 'package:cobrago_driver/core/l10n/generated/app_localizations.dart';
import 'package:cobrago_driver/core/theme/app_theme.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] inside a localized, themed Material app.
///
/// [size] is the logical window size (the tablet default is 800 by 1280,
/// portrait), so a page test can prove it adapts to every width class.
Future<void> pumpLocalized(
  WidgetTester tester,
  Widget child, {
  AuthBloc? authBloc,
  SessionsBloc? sessionsBloc,
  Size size = const Size(800, 1280),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  Widget tree = MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
    child: child,
  );
  if (sessionsBloc != null) {
    tree = BlocProvider<SessionsBloc>.value(value: sessionsBloc, child: tree);
  }
  if (authBloc != null) {
    tree = BlocProvider<AuthBloc>.value(value: authBloc, child: tree);
  }

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: tree,
    ),
  );
}

/// The generated localizations for the English test locale.
AppLocalizations l10nOf(WidgetTester tester) {
  final context = tester.element(find.byType(Navigator));
  return AppLocalizations.of(context);
}
