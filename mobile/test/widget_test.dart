import 'package:actify/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ACTIFY opens the home dashboard', (tester) async {
    await tester.pumpWidget(const ActifyApp());

    expect(find.text('actify'), findsOneWidget);
    expect(find.text('Make room\nfor what matters.'), findsOneWidget);
    expect(find.text('Capture something'), findsOneWidget);
  });
}
