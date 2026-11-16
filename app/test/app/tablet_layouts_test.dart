// The tablet layouts PROPOSED for M2 on 15 November 2026: the side rail,
// and two panes on Home, edition details, News and Settings
// (`core/ui/adaptive.dart`, SCREEN_INVENTORY_AND_NAVIGATION section 9).
// Synthetic data only.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mfw_app/app/routes.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/ui/content_widgets.dart';
import 'package:mfw_app/features/account/account.dart';
import 'package:mfw_app/features/catalogue/catalogue.dart';
import 'package:mfw_app/features/news/news.dart';
import 'package:mfw_app/features/notifications/notifications.dart';

import '../fakes/fake_auth_service.dart';
import '../fakes/fake_catalogue_repository.dart';
import '../fakes/fake_news_repository.dart';
import '../fakes/fake_server.dart';
import '../features/account/fake_identity_provider.dart';
import '../features/notifications/notification_fakes.dart';
import '../features/reader/reader_screen_test.dart' show phone, useSize;
import 'app_harness.dart';

/// An iPad held upright, in points.
const Size tabletPortrait = Size(820, 1180);

/// The same iPad on its side.
const Size tabletLandscape = Size(1180, 820);

void main() {
  Future<GoRouter> pumpContent(WidgetTester tester, Size size) {
    useSize(tester, size);
    return pumpAppWithContent(
      tester,
      FakeAuthService(FakeServer()),
      catalogue: FakeCatalogueRepository.fromFixtures(),
      news: FakeNewsRepository(
        posts: <NewsPost>[
          syntheticPost('9001', day: 3),
          syntheticPost('9002', day: 2),
          syntheticPost('9003', day: 1),
        ],
      ),
    );
  }

  group('Tabs', () {
    testWidgets('a phone has the tab bar at the bottom', (
      WidgetTester tester,
    ) async {
      await pumpContent(tester, phone);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('a tablet has a rail on the left, which moves between tabs', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpContent(tester, tabletPortrait);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(tester.getTopLeft(find.byType(NavigationRail)).dx, 0);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('News'),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.news);
    });
  });

  testWidgets('Home on a tablet puts the news beside the editions', (
    WidgetTester tester,
  ) async {
    await pumpContent(tester, tabletLandscape);
    final Offset editions = tester.getTopLeft(find.text('CURRENT EDITION'));
    final Offset news = tester.getTopLeft(find.text('INDUSTRY NEWS'));
    expect(news.dx, greaterThan(editions.dx + 300));
    expect((news.dy - editions.dy).abs(), lessThan(1));
    expect(find.text('Synthetic post 9001'), findsOneWidget);
  });

  testWidgets('Home on a phone shows the current edition first, then news', (
    WidgetTester tester,
  ) async {
    await pumpContent(tester, phone);
    final Offset editions = tester.getTopLeft(find.text('CURRENT EDITION'));
    final Offset cover = tester.getCenter(find.byType(CoverImage).first);
    expect(cover.dx, closeTo(phone.width / 2, 1));
    expect(cover.dy, greaterThan(editions.dy));
    expect(find.text(HomeText.viewIssue), findsOneWidget);
  });

  testWidgets('edition details on a tablet put the cover beside the title', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await pumpContent(tester, tabletPortrait);
    router.go(AppRoutes.issue('fx-iss-01'));
    await tester.pumpAndSettle();
    final Rect cover = tester.getRect(find.byType(CoverImage));
    final Rect title = tester.getRect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text('Test Issue 01'),
      ),
    );
    expect(title.left, greaterThan(cover.right));
    expect(title.top, closeTo(cover.top, 1));
  });

  group('News on a tablet', () {
    testWidgets('shows the newest article beside the list, and a tap '
        'changes it without leaving the list', (WidgetTester tester) async {
      final GoRouter router = await pumpContent(tester, tabletLandscape);
      router.go(AppRoutes.news);
      await tester.pumpAndSettle();
      expect(find.byType(ArticleScreen), findsOneWidget);
      expect(
        tester.widget<ArticleScreen>(find.byType(ArticleScreen)).postId,
        '9001',
      );

      await tester.tap(find.text('Synthetic post 9002').first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<ArticleScreen>(find.byType(ArticleScreen)).postId,
        '9002',
      );
      expect(router.state.uri.path, AppRoutes.news);
      expect(find.byType(NewsRow), findsNWidgets(3));
    });

    testWidgets('on a phone a tap opens the article on its own page', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpContent(tester, phone);
      router.go(AppRoutes.news);
      await tester.pumpAndSettle();
      expect(find.byType(ArticleScreen), findsNothing);

      await tester.tap(find.text('Synthetic post 9002'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.newsPost('9002'));
    });
  });

  group('Settings on a tablet', () {
    late FakeIdentityProvider identity;
    late AccountAuthService auth;
    late DeviceNotificationService service;

    setUp(() {
      identity = FakeIdentityProvider();
      auth = AccountAuthService(identity);
      service = serviceOver(
        push: FakePushMessaging(),
        documents: FakeNotificationDocuments(),
        device: MemoryDeviceChoices(),
        userId: () => identity.currentUser?.uid,
      );
    });

    testWidgets('opens the notification choices beside the list', (
      WidgetTester tester,
    ) async {
      useSize(tester, tabletLandscape);
      final GoRouter router = await pumpAppWithNotifications(
        tester,
        auth,
        service,
      );
      router.go(AppRoutes.settings);
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
      expect(find.text(NotificationText.explainBody), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(NotificationSettingsScreen)).dx,
        greaterThan(tester.getTopRight(find.byType(SettingsScreen)).dx),
      );
      expect(router.state.uri.path, AppRoutes.settings);
    });

    testWidgets('on a phone the choices open on their own page', (
      WidgetTester tester,
    ) async {
      useSize(tester, phone);
      final GoRouter router = await pumpAppWithNotifications(
        tester,
        auth,
        service,
      );
      router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettingsScreen), findsNothing);

      await tester.tap(find.text(NotificationText.title));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.notificationSettings);
    });
  });
}
