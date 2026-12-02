import 'package:cobrago_driver/app.dart';
import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppConfig _config(String env) {
  return AppConfig.fromMap({
    'APP_ENV': env,
    'API_BASE_URL': 'https://api.example.com',
  });
}

void main() {
  testWidgets('the app builds for a dev configuration without throwing', (
    tester,
  ) async {
    await tester.pumpWidget(CobragoDriverApp(config: _config('dev')));

    expect(tester.takeException(), isNull);
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('the debug banner is shown in dev and hidden in prod', (
    tester,
  ) async {
    await tester.pumpWidget(CobragoDriverApp(config: _config('dev')));
    final devApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(devApp.debugShowCheckedModeBanner, isTrue);

    await tester.pumpWidget(CobragoDriverApp(config: _config('prod')));
    final prodApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(prodApp.debugShowCheckedModeBanner, isFalse);
  });
}
