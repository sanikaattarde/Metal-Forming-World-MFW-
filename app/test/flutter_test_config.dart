import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every widget test runs on a phone-sized screen of 390 by 844 points, the
/// size the reader and account frames are drawn at, unless the test sets
/// another. From 600 points wide the app shows its tablet layouts (PROPOSED
/// for M2, `core/ui/adaptive.dart`), and the test framework's own default
/// of 800 by 600 would be a tablet. Tablet tests set their size themselves.
///
/// A file with no widget test starts no test binding here, because the
/// binding answers every real HTTP request with status 400.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestFlutterView? view() => BindingBase.debugBindingType() == null
      ? null
      : TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView;
  setUp(() {
    view()
      ?..devicePixelRatio = 3
      ..physicalSize = const Size(390 * 3, 844 * 3);
  });
  tearDown(() {
    view()
      ?..resetPhysicalSize()
      ..resetDevicePixelRatio();
  });
  await testMain();
}
