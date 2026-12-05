import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shagun/features/home/main_shell.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('navigation remains usable at text scale $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => MainShell(shell: shell),
          branches: [
            for (final path in ['/', '/events', '/gifts', '/profile'])
              StatefulShellBranch(routes: [GoRoute(
                path: path,
                builder: (context, state) => Center(child: Text('page $path')),
              )]),
          ],
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).labelBehavior,
          scale > 1 ? NavigationDestinationLabelBehavior.onlyShowSelected
              : NavigationDestinationLabelBehavior.alwaysShow);
      expect(find.bySemanticsLabel(RegExp('My Events')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('My Gifts')), findsWidgets);
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('page /profile'), findsOneWidget);
      expect(find.text('Profile'), findsWidgets);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
