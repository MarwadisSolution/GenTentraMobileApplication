import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/offline_screen.dart';

class _Network extends Fake implements Connectivity {
  final changes = StreamController<List<ConnectivityResult>>.broadcast();
  ConnectivityResult current = ConnectivityResult.wifi;
  Completer<List<ConnectivityResult>>? pending;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      pending?.future ?? [current];
}

void main() {
  late _Network network;
  late OfflineScreenController controller;

  Future<void> launch(WidgetTester tester) async {
    controller = OfflineScreenController(connectivity: network)..start();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: controller.build,
        home: const Scaffold(body: Text('Home')),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    network = _Network();
    addTearDown(network.changes.close);
  });

  testWidgets('an offline launch waits for a successful retry', (tester) async {
    network.current = ConnectivityResult.none;
    await launch(tester);
    expect(find.text('Home', skipOffstage: false), findsNothing);
    expect(find.text("“Oops! You're Offline.”"), findsOneWidget);
    await tester.tap(find.text('Okay'));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsOneWidget);

    network.current = ConnectivityResult.mobile;
    await tester.tap(find.text('Okay'));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('reconnecting restores the open route and draft', (tester) async {
    await launch(tester);
    Navigator.of(tester.element(find.text('Home'))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: TextField()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Unsaved draft');

    network.changes.add([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    network.changes.add([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsNothing);
    expect(find.text('Unsaved draft'), findsOneWidget);
  });

  testWidgets('resume checks for a change missed while backgrounded', (
    tester,
  ) async {
    await launch(tester);
    network.current = ConnectivityResult.none;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsOneWidget);
  });

  testWidgets('a late startup check cannot override a newer network event', (
    tester,
  ) async {
    network.pending = Completer<List<ConnectivityResult>>();
    await launch(tester);
    network.changes.add([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    network.pending!.complete([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineScreen), findsOneWidget);
  });

  testWidgets('the retry button is reachable with large text in landscape', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 240);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    network.current = ConnectivityResult.none;
    await launch(tester);
    await tester.ensureVisible(find.text('Okay'));
    await tester.pumpAndSettle();
    expect(find.text('Okay').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
