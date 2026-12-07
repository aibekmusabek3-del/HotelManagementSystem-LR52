import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_flutter/main.dart';

void main() {
  testWidgets('Hotel login screen opens', (tester) async {
    await tester.pumpWidget(const HotelApp());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
