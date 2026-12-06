import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/events/my_events_page.dart';

void main() {
  for (final hasEvents in [false, true]) {
    testWidgets('create registry stays accessible with large text, events: $hasEvents', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final event = EventModel(id: 1, code: 'test', occasion: 'WEDDING', title: 'A long registry title',
          eventDate: DateTime(2027, 1, 1), city: 'Delhi', visibility: 'ANYONE_WITH_LINK',
          status: 'DRAFT', hostName: 'Host', giftCount: 0);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => const MyEventsPage()),
        GoRoute(path: '/create', builder: (_, __) => const Scaffold(body: Text('Create screen'))),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [myEventsProvider.overrideWith((ref) async => hasEvents ? [event] : [])],
        child: MaterialApp.router(routerConfig: router,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2)), child: child!)),
      ));
      await tester.pumpAndSettle();
      if (hasEvents) {
        expect(tester.widget<Text>(find.text('A long registry title')).maxLines, isNull);
        expect(find.byTooltip('Create registry'), findsOneWidget);
        await tester.tap(find.byTooltip('Create registry'));
      } else {
        expect(find.byType(FloatingActionButton), findsNothing);
        final action = find.text('Create registry');
        expect(action, findsOneWidget);
        expect(tester.renderObject<RenderParagraph>(action).didExceedMaxLines, isFalse);
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.ensureVisible(action);
        await tester.tap(action);
      }
      await tester.pumpAndSettle();
      expect(find.text('Create screen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
