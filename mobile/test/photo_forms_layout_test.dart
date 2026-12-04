import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shagun/features/events/create_event_page.dart';
import 'package:shagun/features/gifts/gift_form_sheet.dart';

void main() {
  for (final page in <String, Widget>{
    'cover': const CreateEventPage(),
    'gift': const Scaffold(body: GiftFormSheet(eventId: 1)),
  }.entries) {
    testWidgets('${page.key} photo control fits small screens with large text', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ProviderScope(child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
        home: page.value,
      )));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(page.key == 'cover' ? 'Choose cover photo' : 'Choose a photo'), 250,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
    });
  }
}
