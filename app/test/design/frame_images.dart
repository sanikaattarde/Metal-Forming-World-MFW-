import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decodes every picture on screen that can be read, such as MFW's logo, and draws again,
/// so a frame image shows them. Pictures load outside the test's fake
/// clock, so they need real time.
Future<void> precacheImages(WidgetTester tester) async {
  final List<Element> images = find.byType(Image).evaluate().toList();
  if (images.isEmpty) {
    return;
  }
  await tester.runAsync(() async {
    for (final Element element in images) {
      // A cover address in the synthetic data reaches no server, so the
      // app shows its cover placeholder there.
      await precacheImage(
        (element.widget as Image).image,
        element,
        onError: (Object error, StackTrace? stack) {},
      );
    }
  });
  await tester.pump();
}
