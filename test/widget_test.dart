// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_template_dips/main.dart';
import 'package:flutter_template_dips/config/app_config.dart';

void main() {
  testWidgets('App starts and shows login screen', (WidgetTester tester) async {
    final config = AppConfig.fromJson({
      'institution': {
        'name': 'TestApp',
        'code': 'TST',
      },
      'features': {
        'qrcode': true,
        'geofence': false,
      },
      'branding': {
        'primaryColor': '#3366FF',
      },
      'api': {
        'baseUrl': 'http://localhost:8000',
      },
    });

    await tester.pumpWidget(MyApp(config: config));
    await tester.pumpAndSettle();

    // Verify login screen elements
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Kode institusi: TST'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
