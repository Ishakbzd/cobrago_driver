import 'package:cobrago_driver/core/layout/window_size_class.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the width classes switch at 600 and 840 logical pixels', () {
    expect(WindowSizeClass.forWidth(320), WindowSizeClass.compact);
    expect(WindowSizeClass.forWidth(599.9), WindowSizeClass.compact);
    expect(WindowSizeClass.forWidth(600), WindowSizeClass.medium);
    expect(WindowSizeClass.forWidth(839.9), WindowSizeClass.medium);
    expect(WindowSizeClass.forWidth(840), WindowSizeClass.expanded);
    expect(WindowSizeClass.forWidth(1280), WindowSizeClass.expanded);
  });

  testWidgets('the class is read from the surrounding media query', (
    tester,
  ) async {
    late WindowSizeClass seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 1280)),
        child: Builder(
          builder: (context) {
            seen = WindowSizeClass.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(seen, WindowSizeClass.medium);
  });
}
