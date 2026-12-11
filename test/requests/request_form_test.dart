import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/requests/request_action.dart';
import 'package:popup/features/requests/request_form_page.dart';
import 'package:popup/features/requests/request_rules.dart';
import 'package:popup/shared/marketplace.dart';

import '../support/fake_rental_request_store.dart';

Widget _mountWithCubit(MarketplaceCubit cubit, Widget child) =>
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(home: Scaffold(body: child)),
    );

String _mmDdYyyy(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$m/$d/${date.year}';
}

Future<void> _pickRangeByInput(
  WidgetTester tester,
  DateTime start,
  DateTime end,
) async {
  await tester.tap(find.byKey(const ValueKey('request-dates')));
  await tester.pumpAndSettle();

  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();

  final fields = find.descendant(
    of: find.byType(DateRangePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), _mmDdYyyy(start));
  await tester.enterText(fields.at(1), _mmDdYyyy(end));
  await tester.pump();

  final confirm = find.text('OK').evaluate().isNotEmpty
      ? find.text('OK')
      : find.text('Save');
  await tester.tap(confirm);
  await tester.pumpAndSettle();
}

void main() {
  final cafe = demoListings.firstWhere((l) => l.id == 'cafe');

  testWidgets('entry opens form and invalid submit records zero requests', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();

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
    expect(cubit.state.requests, isEmpty);
    expect(find.byType(RequestFormPage), findsOneWidget);
  });

  testWidgets(
    'correcting fields after failed submit clears errors without sending',
    (tester) async {
      final cubit = MarketplaceCubit(FakeRentalRequestStore());
      addTearDown(cubit.close);
      await cubit.load();
      final fixedToday = DateTime(2026, 12, 1);

      await tester.pumpWidget(
        _mountWithCubit(
          cubit,
          RequestFormPage(listing: cafe, now: () => fixedToday),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pump();

      expect(find.text('Select rental dates.'), findsOneWidget);
      expect(find.text('Describe your planned activity.'), findsOneWidget);

      await _pickRangeByInput(tester, fixedToday, DateTime(2026, 12, 2));
      expect(find.text('Select rental dates.'), findsNothing);
      expect(find.text('Describe your planned activity.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Workshop',
      );
      await tester.pump();

      expect(find.text('Describe your planned activity.'), findsNothing);
      expect(find.text('13,200 DZD'), findsOneWidget);
      expect(cubit.state.requests, isEmpty);
    },
  );

  testWidgets('valid two-day submit shows quote, records once, and pops', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    await tester.tap(find.byKey(const ValueKey('request-open')));
    await tester.pumpAndSettle();

    final today = toLocalDate(DateTime.now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    await _pickRangeByInput(tester, today, tomorrow);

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

    expect(cubit.state.requests, hasLength(1));
    final recorded = cubit.state.requests.single;
    expect(recorded.listing.id, cafe.id);
    expect(recorded.status, RequestStatus.pending);
    expect(recorded.start, today);
    expect(recorded.end, tomorrow);
    expect(recorded.activity, 'Candle pop-up');
  });

  testWidgets('cancelling date picker preserves previous selection', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();
    final fixedToday = DateTime(2026, 12, 1);

    await tester.pumpWidget(
      _mountWithCubit(
        cubit,
        RequestFormPage(listing: cafe, now: () => fixedToday),
      ),
    );

    await _pickRangeByInput(tester, fixedToday, fixedToday);
    expect(find.text('6,600 DZD'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('request-dates')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('6,600 DZD'), findsOneWidget);
  });

  testWidgets(
    'overnight rollover drops stale initial range and preserves activity',
    (tester) async {
      final cubit = MarketplaceCubit(FakeRentalRequestStore());
      addTearDown(cubit.close);
      await cubit.load();
      var currentNow = DateTime(2026, 12, 1);

      await tester.pumpWidget(
        _mountWithCubit(
          cubit,
          RequestFormPage(listing: cafe, now: () => currentNow),
        ),
      );

      await _pickRangeByInput(tester, currentNow, DateTime(2026, 12, 2));
      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Candle pop-up',
      );
      await tester.pump();

      currentNow = DateTime(2026, 12, 2);

      await tester.tap(find.byKey(const ValueKey('request-dates')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(DateRangePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), _mmDdYyyy(currentNow));
      await tester.enterText(fields.at(1), _mmDdYyyy(DateTime(2026, 12, 3)));
      await tester.pump();
      final confirm = find.text('OK').evaluate().isNotEmpty
          ? find.text('OK')
          : find.text('Save');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      final activityField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('request-activity')),
      );
      expect(activityField.controller?.text, 'Candle pop-up');
      expect(find.text('13,200 DZD'), findsOneWidget);
    },
  );

  testWidgets('back without submitting leaves cubit state unchanged', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();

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
    expect(cubit.state.requests, isEmpty);
    expect(find.text('Request dates'), findsOneWidget);
  });

  testWidgets('already requested listing disables action and guards submit', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();
    final today = toLocalDate(DateTime.now());
    await cubit.request(
      cafe,
      start: today,
      end: today,
      activity: 'First request',
    );

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    expect(find.text('Request recorded'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets(
    'storage failure retains input and retries cleanly without popping',
    (tester) async {
      final store = FakeRentalRequestStore()..failOnInsert = true;
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);
      await cubit.load();
      final fixedToday = DateTime(2026, 12, 1);

      await tester.pumpWidget(
        _mountWithCubit(
          cubit,
          RequestFormPage(listing: cafe, now: () => fixedToday),
        ),
      );

      await _pickRangeByInput(tester, fixedToday, DateTime(2026, 12, 2));
      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Retryable workshop',
      );
      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsOneWidget);
      expect(
        find.text('Could not save your request locally. Please try again.'),
        findsOneWidget,
      );
      final activityField = tester.widget<TextFormField>(
        find.byKey(const ValueKey('request-activity')),
      );
      expect(activityField.controller?.text, 'Retryable workshop');
      expect(cubit.state.requests, isEmpty);

      store.failOnInsert = false;
      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsNothing);
      expect(cubit.state.requests, hasLength(1));
      expect(cubit.state.requests.single.activity, 'Retryable workshop');
    },
  );

  testWidgets('failed initial load shows Retry on RequestAction and recovers', (
    tester,
  ) async {
    final store = FakeRentalRequestStore()..failOnLoad = true;
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    expect(find.byKey(const ValueKey('request-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('request-open')), findsNothing);

    store.failOnLoad = false;
    await tester.tap(find.byKey(const ValueKey('request-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('request-open')), findsOneWidget);
  });

  testWidgets(
    'Back while saving is blocked and delayed failure retains input',
    (tester) async {
      final store = FakeRentalRequestStore();
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);
      await cubit.load();
      final fixedToday = DateTime(2026, 12, 1);

      await tester.pumpWidget(
        _mountWithCubit(cubit, RequestAction(listing: cafe)),
      );
      await tester.tap(find.byKey(const ValueKey('request-open')));
      await tester.pumpAndSettle();

      // Replace form with fixed-clock form? No, use RequestFormPage directly in a route.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          RequestFormPage(listing: cafe, now: () => fixedToday),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await _pickRangeByInput(tester, fixedToday, DateTime(2026, 12, 2));
      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Delayed activity',
      );

      final gate = Completer<void>();
      store.gate = gate;
      store.failOnInsert = true;

      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(RequestFormPage), findsOneWidget);
      final backButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.arrow_back),
      );
      expect(backButton.onPressed, isNull);

      gate.complete();
      store.gate = null;
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsOneWidget);
      expect(
        find.text('Could not save your request locally. Please try again.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('request-activity')),
            )
            .controller
            ?.text,
        'Delayed activity',
      );
      final enabledBack = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.arrow_back),
      );
      expect(enabledBack.onPressed, isNotNull);

      store.failOnInsert = false;
      final successGate = Completer<void>();
      store.gate = successGate;

      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(RequestFormPage), findsOneWidget);

      successGate.complete();
      store.gate = null;
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsNothing);
      expect(cubit.state.requests, hasLength(1));
    },
  );

  testWidgets('failed initial load shows Retry on RequestAction and recovers', (
    tester,
  ) async {
    final store = FakeRentalRequestStore()..failOnLoad = true;
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      _mountWithCubit(cubit, RequestAction(listing: cafe)),
    );

    expect(find.byKey(const ValueKey('request-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('request-open')), findsNothing);

    store.failOnLoad = false;
    await tester.tap(find.byKey(const ValueKey('request-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('request-open')), findsOneWidget);
  });

  testWidgets(
    'Back while saving is blocked and delayed failure retains input',
    (tester) async {
      final store = FakeRentalRequestStore();
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);
      await cubit.load();
      final fixedToday = DateTime(2026, 12, 1);

      await tester.pumpWidget(
        _mountWithCubit(cubit, RequestAction(listing: cafe)),
      );
      await tester.tap(find.byKey(const ValueKey('request-open')));
      await tester.pumpAndSettle();

      // Replace form with fixed-clock form? No, use RequestFormPage directly in a route.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          RequestFormPage(listing: cafe, now: () => fixedToday),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await _pickRangeByInput(tester, fixedToday, DateTime(2026, 12, 2));
      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Delayed activity',
      );

      final gate = Completer<void>();
      store.gate = gate;
      store.failOnInsert = true;

      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(RequestFormPage), findsOneWidget);
      final backButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.arrow_back),
      );
      expect(backButton.onPressed, isNull);

      gate.complete();
      store.gate = null;
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsOneWidget);
      expect(
        find.text('Could not save your request locally. Please try again.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('request-activity')),
            )
            .controller
            ?.text,
        'Delayed activity',
      );
      final enabledBack = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.arrow_back),
      );
      expect(enabledBack.onPressed, isNotNull);

      store.failOnInsert = false;
      final successGate = Completer<void>();
      store.gate = successGate;

      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(RequestFormPage), findsOneWidget);

      successGate.complete();
      store.gate = null;
      await tester.pumpAndSettle();

      expect(find.byType(RequestFormPage), findsNothing);
      expect(cubit.state.requests, hasLength(1));
    },
  );
}
