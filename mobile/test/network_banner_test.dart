import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/core/widgets/network_banner.dart';

class FakeConnectivity implements Connectivity {
  final changes = StreamController<List<ConnectivityResult>>.broadcast();
  List<ConnectivityResult> current = [ConnectivityResult.wifi];
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

void main() {
  testWidgets('offline banner appears and clears without losing the current form', (tester) async {
    final connectivity = FakeConnectivity();
    addTearDown(connectivity.changes.close);
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: NetworkBanner(connectivity: connectivity, child: const Scaffold(body: TextField())),
    ));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Unfinished event');
    connectivity.changes.add([ConnectivityResult.none]);
    await tester.pump();
    await tester.pump();
    expect(find.text('No network connection. Check Wi-Fi or mobile data.'), findsOneWidget);
    expect(find.text('Unfinished event'), findsOneWidget);
    connectivity.changes.add([ConnectivityResult.mobile]);
    await tester.pump();
    await tester.pump();
    expect(find.text('No network connection. Check Wi-Fi or mobile data.'), findsNothing);
    expect(find.text('Unfinished event'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
