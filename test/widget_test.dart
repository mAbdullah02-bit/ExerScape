import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exerscape/main.dart';

void main() {
  testWidgets('ExerScape app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ExerScapeApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
