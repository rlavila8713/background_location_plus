import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:background_location_plus_example/main.dart';

void main() {
  testWidgets('App renders with start/stop buttons', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
  });
}
