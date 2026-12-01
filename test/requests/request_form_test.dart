import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/requests/request_action.dart';
import 'package:popup/features/requests/request_form_page.dart';
import 'package:popup/features/requests/request_rules.dart';
import 'package:popup/shared/marketplace.dart';

Widget _mountWithCubit(MarketplaceCubit cubit, Widget child) =>
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(home: Scaffold(body: child)),
    );

Future<void> _pickRangeInDialog(
  WidgetTester tester,
  DateTime start,
  DateTime end,
) async {
  await tester.tap(find.byKey(const ValueKey('request-dates')));
  await tester.pumpAndSettle();

  await tester.tap(find.text('${start.day}').first);
  await tester.pump();

  if (end.month == start.month && end.year == start.year) {
    await tester.tap(find.text('${end.day}').first);
  } else {
    await tester.tap(find.text('${end.day}').at(1));
  }
  await tester.pump();

  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  final cafe = demoListings.firstWhere((l) => l.id == 'cafe');

  testWidgets('entry opens form and invalid submit records zero requests', (
    tester,
  ) async {
    final cubit = MarketplaceCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    await tester.tap(find.byKey(const ValueKey('request-open')));
    await tester.pumpAndSettle();
    expect(find.byType(RequestFormPage), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('request-activity')),
      '   ',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('request-submit')));
    await tester.tap(find.byKey(const ValueKey('request-submit')));
    await tester.pump();

    expect(find.text('Select rental dates.'), findsOneWidget);
    expect(find.text('Describe your planned activity.'), findsOneWidget);
    expect(cubit.state, isEmpty);
    expect(find.byType(RequestFormPage), findsOneWidget);
  });

  testWidgets('valid two-day submit shows quote, records once, and pops', (
    tester,
  ) async {
    final cubit = MarketplaceCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    await tester.tap(find.byKey(const ValueKey('request-open')));
    await tester.pumpAndSettle();

    final today = toLocalDate(DateTime.now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    await _pickRangeInDialog(tester, today, tomorrow);

    expect(find.text('12,000 DZD'), findsOneWidget);
    expect(find.text('1,200 DZD'), findsOneWidget);
    expect(find.text('13,200 DZD'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('request-activity')),
      '  Candle pop-up  ',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('request-submit')));
    await tester.tap(find.byKey(const ValueKey('request-submit')));
    await tester.pumpAndSettle();

    expect(find.byType(RequestFormPage), findsNothing);
    expect(find.text('Request recorded'), findsOneWidget);
    expect(find.byKey(const ValueKey('request-open')), findsNothing);

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    expect(cubit.state, hasLength(1));
    final recorded = cubit.state.single;
    expect(recorded.listing.id, cafe.id);
    expect(recorded.status, RequestStatus.pending);
    expect(recorded.start, today);
    expect(recorded.end, tomorrow);
    expect(recorded.activity, 'Candle pop-up');
  });

  testWidgets('cancelling date picker preserves previous selection', (
    tester,
  ) async {
    final cubit = MarketplaceCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestFormPage(listing: cafe)),
    );

    final today = toLocalDate(DateTime.now());
    await _pickRangeInDialog(tester, today, today);
    expect(find.text('6,600 DZD'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('request-dates')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('6,600 DZD'), findsOneWidget);
  });

  testWidgets('back without submitting leaves cubit state unchanged', (
    tester,
  ) async {
    final cubit = MarketplaceCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    await tester.tap(find.byKey(const ValueKey('request-open')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('request-activity')),
      'Unsent activity',
    );

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(RequestFormPage), findsNothing);
    expect(cubit.state, isEmpty);
    expect(find.text('Request dates'), findsOneWidget);
  });

  testWidgets('already requested listing disables action and guards submit', (
    tester,
  ) async {
    final cubit = MarketplaceCubit();
    addTearDown(cubit.close);
    final today = toLocalDate(DateTime.now());
    cubit.request(cafe, start: today, end: today, activity: 'First request');

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    expect(find.text('Request recorded'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
