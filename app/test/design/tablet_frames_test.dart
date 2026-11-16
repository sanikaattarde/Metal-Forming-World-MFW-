// Draws the tablet layouts PROPOSED for M2 (15 November 2026) from the app's
// real screens over fakes with synthetic data, into Documentation/design/
// tablet/. Each frame is also checked against the tap-target and label
// baseline proposed for OQ-25 on every `flutter test`.
//
// To redraw the images, run on a Mac:
//   flutter test --dart-define=MFW_DESIGN_FRAMES=true --update-goldens test/design/tablet_frames_test.dart
// They are compared only with that define, because text is drawn
// differently on another machine.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mfw_app/app/routes.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/account/account.dart';

import '../app/app_harness.dart';
import '../app/theme/brand_fonts.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_catalogue_repository.dart';
import '../fakes/fake_news_repository.dart';
import '../fakes/fake_server.dart';
import '../features/account/fake_identity_provider.dart';
import '../features/notifications/notification_fakes.dart';
import 'frame_images.dart';

const bool _drawImages = bool.fromEnvironment('MFW_DESIGN_FRAMES');

/// An iPad on its side and upright, in points.
const Size _landscape = Size(1180, 820);
const Size _portrait = Size(820, 1180);

typedef _Frame = ({String name, String title, Size size, String route});

const List<_Frame> _frames = <_Frame>[
  (
    name: 't10_home_landscape',
    title: 'SCR-A-10 Home, tablet on its side',
    size: _landscape,
    route: AppRoutes.home,
  ),
  (
    name: 't10_home_portrait',
    title: 'SCR-A-10 Home, tablet upright',
    size: _portrait,
    route: AppRoutes.home,
  ),
  (
    name: 't12_edition',
    title: 'SCR-A-12 Edition details, tablet',
    size: _landscape,
    route: '/issues/fx-iss-01',
  ),
  (
    name: 't18_news',
    title: 'SCR-A-18 and SCR-A-19 News with an article, tablet',
    size: _landscape,
    route: AppRoutes.news,
  ),
  (
    name: 't07_settings',
    title: 'SCR-A-07 Settings with the notification choices, tablet',
    size: _landscape,
    route: AppRoutes.settings,
  ),
];

List<NewsPost> _posts() => <NewsPost>[
  syntheticPost(
    '9001',
    day: 21,
    breaking: true,
    body:
        '<p>A synthetic article body for the design frames. It stands for '
        'the text of an industry news article from the website.</p>'
        '<p>A second paragraph, so the article column shows its measure.</p>',
  ),
  syntheticPost('9002', day: 18),
  syntheticPost('9003', day: 14),
  syntheticPost('9004', day: 9),
];

Future<void> _pump(WidgetTester tester, _Frame frame) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = frame.size;
  addTearDown(tester.view.reset);
  final GoRouter router;
  if (frame.route == AppRoutes.settings) {
    final FakeIdentityProvider identity = FakeIdentityProvider();
    router = await pumpAppWithNotifications(
      tester,
      AccountAuthService(identity),
      serviceOver(
        push: FakePushMessaging(),
        documents: FakeNotificationDocuments(),
        device: MemoryDeviceChoices(),
        userId: () => identity.currentUser?.uid,
      ),
    );
  } else {
    router = await pumpAppWithContent(
      tester,
      FakeAuthService(FakeServer()),
      catalogue: FakeCatalogueRepository.fromFixtures(),
      news: FakeNewsRepository(posts: _posts()),
    );
  }
  router.go(frame.route);
  await tester.pumpAndSettle();
  await precacheImages(tester);
}

void main() {
  setUpAll(loadBrandFonts);
  // The frames show the app as a reader sees it, without the debug ribbon.
  setUp(() => WidgetsApp.debugAllowBannerOverride = false);
  tearDown(() => WidgetsApp.debugAllowBannerOverride = true);

  group('Tablet frames (PROPOSED for M2)', () {
    for (final _Frame frame in _frames) {
      testWidgets('${frame.title} meets the tap-target baseline [OQ-25]', (
        WidgetTester tester,
      ) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await _pump(tester, frame);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });

      testWidgets('${frame.title} is drawn', (WidgetTester tester) async {
        await _pump(tester, frame);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../../Documentation/design/tablet/${frame.name}.png',
          ),
        );
      }, skip: !_drawImages);
    }
  });
}
