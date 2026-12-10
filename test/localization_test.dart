import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/app/popup_app.dart';

void main() {
  testWidgets(
    'Arabic system locale mirrors the shell and labels its destinations',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('ar', 'DZ')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(const PopUpApp());
      await tester.pumpAndSettle();
      final nav = find.byType(NavigationBar);
      expect(Directionality.of(tester.element(nav)), TextDirection.rtl);
      for (final label in ['استكشف', 'الطلبات', 'المضيف']) {
        expect(
          find.descendant(of: nav, matching: find.text(label)),
          findsOneWidget,
        );
      }
    },
  );
}
