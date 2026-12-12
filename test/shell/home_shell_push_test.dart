import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/app/home_shell.dart';
import 'package:popup/core/services/pilot_messaging_service.dart';
import 'package:popup/l10n/generated/app_localizations.dart';
import 'package:popup/shared/marketplace.dart';

import '../support/fake_rental_request_store.dart';

class FakeMessaging implements PilotMessagingService {
  FakeMessaging({this.initial, this.grant = true});
  final fg = StreamController<PilotNotice>();
  final op = StreamController<PilotNotice>();
  PilotNotice? initial;
  bool grant;
  int permissionCalls = 0;

  @override
  Future<bool> requestPermission() async {
    permissionCalls++;
    return grant;
  }

  @override
  Future<String?> tokenForDeviceTest() async => null;
  @override
  Stream<PilotNotice> get foreground => fg.stream;
  @override
  Stream<PilotNotice> get opened => op.stream;
  @override
  Future<PilotNotice?> initialNotice() async => initial;
}

Future<void> pumpShell(WidgetTester tester, FakeMessaging m) async {
  final cubit = MarketplaceCubit(FakeRentalRequestStore());
  await cubit.load();
  addTearDown(cubit.close);
  addTearDown(m.fg.close);
  addTearDown(m.op.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeShell(messaging: m),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

int selectedTab(WidgetTester t) =>
    t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Finder navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  testWidgets('cold-start notice selects Requests', (tester) async {
    final m = FakeMessaging(
      initial: const PilotNotice(id: 'c1', screen: 'requests'),
    );
    await pumpShell(tester, m);
    expect(selectedTab(tester), 1);
  });

  testWidgets('opened notice selects Requests; duplicate is ignored', (
    tester,
  ) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    m.op.add(const PilotNotice(id: 'o1', screen: 'requests'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);

    await tester.tap(navLabel('Explore'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);

    m.op.add(const PilotNotice(id: 'o1', screen: 'requests'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
  });

  testWidgets('unknown screen is ignored', (tester) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    m.op.add(const PilotNotice(id: 'u1', screen: 'host-secrets'));
    m.fg.add(const PilotNotice(id: 'u2', screen: 'host-secrets'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 0);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('foreground shows one message and does not navigate', (
    tester,
  ) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    m.fg.add(const PilotNotice(id: 'f1', screen: 'requests'));
    await tester.pump(); // deliver the stream event
    await tester.pump(const Duration(milliseconds: 300)); // snackbar animation
    expect(find.byType(SnackBar), findsOneWidget);
    expect(selectedTab(tester), 0);

    // same id again: still one message, nothing new
    m.fg.add(const PilotNotice(id: 'f1', screen: 'requests'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('denied permission keeps the app usable', (tester) async {
    final m = FakeMessaging(grant: false);
    await pumpShell(tester, m);
    await tester.tap(find.byKey(const Key('pilotOptInAction')));
    await tester.pumpAndSettle();
    expect(m.permissionCalls, 1);
    expect(find.byType(MaterialBanner), findsNothing);
    await tester.tap(navLabel('Requests'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
  });

  testWidgets('debug copy action is available only after consent', (
    tester,
  ) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    expect(find.byTooltip('Copy test ID'), findsNothing);
    await tester.tap(find.byKey(const Key('pilotOptInAction')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy test ID'));
    await tester.pumpAndSettle();
    expect(find.text('The test ID is unavailable. Try again.'), findsOneWidget);
    expect(selectedTab(tester), 0);
  });

  testWidgets('permission is requested only after a tap', (tester) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    expect(m.permissionCalls, 0);
  });

  testWidgets('subscriptions are cancelled on dispose', (tester) async {
    final m = FakeMessaging();
    await pumpShell(tester, m);
    expect(m.fg.hasListener, isTrue);
    expect(m.op.hasListener, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(m.fg.hasListener, isFalse);
    expect(m.op.hasListener, isFalse);
  });
}
