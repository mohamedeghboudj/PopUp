import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/app/popup_app.dart';

void main() {
  testWidgets('a renter can see the host decision', (tester) async {
    await tester.pumpWidget(const PopUpApp());
    await tester.tap(find.text('The café corner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request one day'));
    await tester.pumpAndSettle();
    expect(find.text('Request recorded'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.storefront));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.event_note));
    await tester.pumpAndSettle();
    expect(find.text('Status: accepted'), findsOneWidget);
  });
}
