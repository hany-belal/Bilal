import 'package:flutter_test/flutter_test.dart';
import 'package:bilal_hany/main.dart';

void main() {
  testWidgets('Bilal Hany inbox loads', (WidgetTester tester) async {
    await tester.pumpWidget(const BilalHanyApp());
    expect(find.text('Bilal Hany'), findsOneWidget);
    expect(find.text('المحادثات'), findsOneWidget);
  });
}
