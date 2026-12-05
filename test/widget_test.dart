import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eday/main.dart';

void main() {
  testWidgets('App renders without crashing when cameras list is empty', (WidgetTester tester) async {
    dotenv.loadFromString(envString: '', isOptional: true);

    await tester.pumpWidget(const MyApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
