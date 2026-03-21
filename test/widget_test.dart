import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antigravitycontrol/main.dart';

void main() {
  testWidgets('App loads with IDE shell', (WidgetTester tester) async {
    await tester.pumpWidget(const AgentAIControllerApp());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Agent AI Controller'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
  });
}
