// Prana Lintas — Basic Smoke Test Sprint 1
import 'package:flutter_test/flutter_test.dart';
import 'package:prana_lintas/main.dart';

void main() {
  testWidgets('PranaLintasApp starts without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const PranaLintasApp());
    expect(find.byType(PranaLintasApp), findsOneWidget);
  });
}
