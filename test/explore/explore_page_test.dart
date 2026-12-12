import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/explore/explore_page.dart';
import 'package:popup/features/requests/request_action.dart';
import 'package:popup/shared/marketplace.dart';

import '../support/fake_rental_request_store.dart';

void main() {
  Future<MarketplaceCubit> openExplore(
    WidgetTester tester, {
    double scale = 1,
  }) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const Scaffold(body: ExplorePage()),
        ),
      ),
    );
    return cubit;
  }

  for (final listing in demoListings) {
    testWidgets(
      'opens ${listing.id} with its own facts and original request input',
      (tester) async {
        final cubit = await openExplore(tester);
        final cafe = listing.id == 'cafe';
        final name = find.text(listing.name);
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        expect(find.text(cafe ? 'Space' : 'Equipment'), findsOneWidget);
        expect(
          find.text(cafe ? '6,000 DZD / day' : '2,000 DZD / day'),
          findsOneWidget,
        );
        await tester.tap(name);
        await tester.pumpAndSettle();
        expect(find.text('${listing.commune}, Algiers'), findsOneWidget);
        expect(find.text(cafe ? '25 m²' : '1 unit'), findsOneWidget);
        expect(
          find.text(cafe ? 'Up to 12 people' : 'HDMI and power cables'),
          findsOneWidget,
        );
        expect(
          find.text('Up to 12 people'),
          cafe ? findsOneWidget : findsNothing,
        );
        final action = tester.widget<RequestAction>(find.byType(RequestAction));
        expect(action.listing, same(listing));
        expect(cubit.state.requests, isEmpty);
      },
    );
  }

  testWidgets(
    'returns to discovery and opens the other listing on a narrow screen at large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cubit = await openExplore(tester, scale: 2);
      for (final listing in demoListings) {
        final name = find.text(listing.name);
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        await tester.tap(name);
        await tester.pumpAndSettle();
        expect(
          tester.widget<RequestAction>(find.byType(RequestAction)).listing,
          same(listing),
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ExplorePage), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(cubit.state.requests, isEmpty);
    },
  );
}
