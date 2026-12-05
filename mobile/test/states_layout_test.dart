import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/widgets/states.dart';

void main() {
  testWidgets('network error can be retried on a short screen with large text', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var retried = false;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: Scaffold(body: ErrorState(
        error: ApiFailure("Can't reach Shagun. Check your internet connection.", code: 'NETWORK'),
        onRetry: () => retried = true,
      )),
    ));
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty lists can be pulled to refresh', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: EmptyState(
      emoji: '🎁', title: 'No registries yet', onRefresh: () async { refreshes++; },
    ))));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
  });
}
