import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/core/services/pilot_messaging_service.dart';
import 'package:popup/features/account/connected_app.dart';

import '../../support/account_fakes.dart';
import '../../support/connected_fixture.dart';

class GatedApi extends FixtureApi {
  GatedApi(super.account);
  final gate = Completer<void>();
  @override
  Future<Account> me() async {
    await gate.future;
    return super.me();
  }
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder nav(String s) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(s));

int tabOf(WidgetTester t) =>
    t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

class Harness {
  Harness({
    Account? account,
    RentalApi Function(String)? apiFor,
    bool push = false,
  }) {
    api = FixtureApi(account ?? Account('u1', {Workspace.renter}, {}));
    this.apiFor = apiFor ?? (_) => api;
    if (push) messaging = FakeMessaging();
  }
  final identity = FakeIdentity();
  final prefs = MemoryPrefs();
  late final FixtureApi api;
  late final RentalApi Function(String) apiFor;
  FakeMessaging? messaging;

  Future<void> pump(WidgetTester t) async {
    final m = messaging;
    if (m != null) {
      addTearDown(m.fg.close);
      addTearDown(m.op.close);
    }
    await t.pumpWidget(
      ConnectedApp(
        identity: identity,
        preferences: prefs,
        apiFactory: apiFor,
        messaging: m,
      ),
    );
    await settle(t);
  }

  Future<void> signIn(WidgetTester t, [String uid = 'u1']) async {
    identity.emit(uid);
    await settle(t);
  }
}

Future<void> openMenu(WidgetTester t, String item) async {
  await t.tap(find.byIcon(Icons.account_circle));
  await settle(t);
  await t.tap(find.text(item));
  await settle(t);
}

void main() {
  testWidgets('first login chooses a workspace', (t) async {
    final h = Harness(account: Account('u1', {}, {}));
    await h.pump(t);
    await h.signIn(t);
    expect(find.text('What do you want to do?'), findsOneWidget);
    await t.tap(find.text('Rent a space or equipment'));
    await settle(t);
    expect(nav('My Requests'), findsOneWidget);
    expect(h.api.account.roles, {Workspace.renter});
  });

  testWidgets('cancelled sign-in returns to a working button', (t) async {
    final h = Harness();
    await h.pump(t);
    await t.tap(find.text('Continue with Google'));
    await settle(t);
    expect(h.identity.signInCalls, 1);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('failed profile read can be retried', (t) async {
    final h = Harness();
    h.api.failure = const ApiFailure('unavailable');
    await h.pump(t);
    await h.signIn(t);
    expect(find.textContaining('could not load your account'), findsOneWidget);
    h.api.failure = null;
    await t.tap(find.text('Retry'));
    await settle(t);
    expect(nav('My Requests'), findsOneWidget);
  });

  testWidgets('invalid stored role never grants Host', (t) async {
    final h = Harness();
    h.prefs.data['ws.u1'] = 'host';
    await h.pump(t);
    await h.signIn(t);
    expect(nav('My Requests'), findsOneWidget);
    expect(nav('Incoming Requests'), findsNothing);
  });

  testWidgets('switch workspace needs no Google prompt', (t) async {
    final h = Harness(
      account: Account('u1', {Workspace.renter, Workspace.host}, {}),
    );
    await h.pump(t);
    await h.signIn(t);
    expect(tabOf(t), 0);
    await openMenu(t, 'Switch workspace');
    expect(nav('Incoming Requests'), findsOneWidget);
    expect(tabOf(t), 0);
    expect(h.identity.signInCalls, 0);
  });

  testWidgets('saved language is restored', (t) async {
    final h = Harness();
    h.prefs.data['lang'] = 'ar';
    await h.pump(t);
    expect(find.textContaining('Google'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('sign out returns to the gate', (t) async {
    final h = Harness();
    await h.pump(t);
    await h.signIn(t);
    await openMenu(t, 'Sign out');
    expect(h.identity.signOutCalls, 1);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('late response for a replaced account is ignored', (t) async {
    final old = GatedApi(Account('old', {Workspace.host}, {}));
    final fresh = FixtureApi(Account('new', {Workspace.renter}, {}));
    final h = Harness(apiFor: (uid) => uid == 'old' ? old : fresh);
    await h.pump(t);
    await h.signIn(t, 'old');
    await h.signIn(t, 'new');
    expect(nav('My Requests'), findsOneWidget);
    old.gate.complete();
    await settle(t);
    expect(nav('My Requests'), findsOneWidget);
    expect(nav('My Listings'), findsNothing);
  });

  testWidgets('notice while signed out does not navigate, then applies', (
    t,
  ) async {
    final h = Harness(push: true);
    await h.pump(t);
    h.messaging!.op.add(const PilotNotice(id: 'n1', screen: 'requests'));
    await settle(t);
    expect(find.text('Continue with Google'), findsOneWidget);
    await h.signIn(t);
    expect(tabOf(t), 1);
  });

  testWidgets('notice waits until a workspace is verified', (t) async {
    final h = Harness(account: Account('u1', {}, {}), push: true);
    await h.pump(t);
    await h.signIn(t);
    h.messaging!.op.add(const PilotNotice(id: 'n2', screen: 'requests'));
    await settle(t);
    expect(find.byType(NavigationBar), findsNothing);
    await t.tap(find.text('Rent a space or equipment'));
    await settle(t);
    expect(tabOf(t), 1);
  });

  testWidgets('unknown screen and duplicate ids are ignored', (t) async {
    final h = Harness(push: true);
    await h.pump(t);
    await h.signIn(t);
    h.messaging!.op.add(const PilotNotice(id: 'x', screen: 'host-secrets'));
    await settle(t);
    expect(tabOf(t), 0);
    h.messaging!.op.add(const PilotNotice(id: 'o1', screen: 'requests'));
    await settle(t);
    expect(tabOf(t), 1);
    await t.tap(nav('Explore'));
    await settle(t);
    h.messaging!.op.add(const PilotNotice(id: 'o1', screen: 'requests'));
    await settle(t);
    expect(tabOf(t), 0);
  });

  testWidgets('foreground notice shows one message in a ready session', (
    t,
  ) async {
    final h = Harness(push: true);
    await h.pump(t);
    h.messaging!.fg.add(const PilotNotice(id: 'f0', screen: 'requests'));
    await settle(t);
    await h.signIn(t);
    expect(find.byType(SnackBar), findsNothing); // signed-out notice dropped
    h.messaging!.fg.add(const PilotNotice(id: 'f1', screen: 'requests'));
    await settle(t);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(tabOf(t), 0);
  });

  testWidgets('subscriptions are cancelled on dispose', (t) async {
    final h = Harness(push: true);
    await h.pump(t);
    expect(h.messaging!.fg.hasListener, isTrue);
    await t.pumpWidget(const SizedBox());
    expect(h.messaging!.fg.hasListener, isFalse);
    expect(h.messaging!.op.hasListener, isFalse);
  });

  testWidgets('works at 320px width and text scale 2', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final h = Harness(
      account: Account('u1', {Workspace.renter, Workspace.host}, {}),
      push: true,
    );
    await h.pump(t);
    expect(find.text('Continue with Google'), findsOneWidget);
    await h.signIn(t);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
