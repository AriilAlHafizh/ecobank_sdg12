import 'package:ecobank_sdg12/startup_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('StartupPage menampilkan layar siap setelah inisialisasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      StartupPage(
        initialize: () async {},
        ready: const MaterialApp(
          home: Scaffold(body: Text('EcoBank SDG12 - 031')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('EcoBank SDG12 - 031'), findsOneWidget);
  });
}
