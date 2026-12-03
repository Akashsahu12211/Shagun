import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/events/event_models.dart';
import 'package:shagun/features/events/event_repository.dart';
import 'package:shagun/features/events/my_events_page.dart';

void main() {
  testWidgets('archive action asks for confirmation on a small screen', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final event = EventModel(
      id: 1, code: 'test', occasion: 'WEDDING', title: 'A Wedding',
      eventDate: DateTime(2027, 1, 1), city: 'Delhi', visibility: 'ANYONE_WITH_LINK',
      status: 'PUBLISHED', hostName: 'Host', giftCount: 2,
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [myEventsProvider.overrideWith((ref) async => [event])],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const MyEventsPage(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Registry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close registry').last);
    await tester.pumpAndSettle();
    expect(find.text('Close this registry?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Close this registry?'), findsNothing);
    await tester.tap(find.byTooltip('Registry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete registry').last);
    await tester.pumpAndSettle();
    expect(find.text('Delete this registry?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
