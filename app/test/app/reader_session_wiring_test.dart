// The reader's session through the app's own providers: the real
// AccountAuthService, and the real download manager over the stand-ins of
// DownloadRig. Only Firebase itself is replaced (IC-08, OQ-11 and OQ-55
// working positions, DEC-029). Synthetic values only.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mfw_app/app/app.dart';
import 'package:mfw_app/app/firebase_bootstrap.dart';
import 'package:mfw_app/app/routes.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/account/account.dart';
import 'package:mfw_app/features/catalogue/catalogue.dart';
import 'package:mfw_app/features/downloads/downloads.dart';
import 'package:mfw_app/features/notifications/notifications.dart';

import '../fakes/fake_catalogue_repository.dart';
import '../fakes/fake_reader_preferences.dart';
import '../features/account/fake_identity_provider.dart';
import '../features/account/fake_profile_backend.dart';
import '../features/account/google_sign_in_test.dart' show FakeGoogleAccounts;
import '../features/downloads/download_fakes.dart';
import '../features/downloads/download_test_support.dart';
import '../features/downloads/kept_copy_lifecycle_test.dart'
    show FakeDeletedIssues;
import '../features/notifications/notification_fakes.dart';
import '../features/reader/reader_screen_test.dart'
    show FakeDocument, FakeRenderer, phone, useSize;
import 'tablet_layouts_test.dart' show tabletLandscape;

/// The database is only passed on: no test here reads it.
final class _NoFirestore extends Fake implements FirebaseFirestore {}

/// One device running the app on its own providers.
final class _Device {
  _Device() {
    identity = FakeIdentityProvider();
    backend = FakeProfileBackend(identity);
    downloads = IssueDownloadManager(
      files: rig.files,
      transport: rig.transport,
      store: rig.store,
      verifier: const FakeHashVerifier(),
      registry: rig.registry,
      connectivity: rig.connectivity,
      currentUserId: () => identity.currentUser?.uid,
      pending: rig.pending,
      sleep: (Duration _) async {},
    );
    notifications = serviceOver(
      push: push,
      documents: documents,
      device: MemoryDeviceChoices(),
      userId: () => identity.currentUser?.uid,
    );
  }

  final DownloadRig rig = DownloadRig();
  final FakePushMessaging push = FakePushMessaging();
  final FakeNotificationDocuments documents = FakeNotificationDocuments();
  final FakeDeletedIssues deleted = FakeDeletedIssues();
  late final FakeIdentityProvider identity;
  late final FakeProfileBackend backend;
  late final IssueDownloadManager downloads;
  late final DeviceNotificationService notifications;

  /// Signs in [email] with a complete profile, and returns the account ID.
  Future<String> signIn(String email) async {
    final String uid =
        (identity.accounts[email] ??
                identity.addAccount(email, 'right-password', verified: true))
            .uid;
    backend.putProfile(uid, <String, Object?>{
      'full_name': 'Test Reader',
      'age_value': 30,
      'gender': 'other',
      'job_title': 'Tester',
      'industry_segment_id': 's1',
    });
    await identity.signIn(email: email, password: 'right-password');
    return uid;
  }

  Future<GoRouter> pump(WidgetTester tester) async {
    final ProviderContainer container = ProviderContainer.test(
      overrides: [
        firebaseServicesProvider.overrideWithValue(
          FirebaseServices(
            identity: identity,
            backend: backend,
            firestore: _NoFirestore(),
            covers: CoverUrls(bucket: 'fx-bucket'),
          ),
        ),
        profileRepositoryProvider.overrideWithValue(
          AccountProfileRepository(identity, backend, backend),
        ),
        catalogueRepositoryProvider.overrideWithValue(
          FakeCatalogueRepository.fromFixtures(),
        ),
        newsRepositoryProvider.overrideWithValue(null),
        libraryRepositoryProvider.overrideWithValue(null),
        issueTitlesProvider.overrideWithValue(null),
        googleAccountsProvider.overrideWithValue(FakeGoogleAccounts()),
        appleAccountsProvider.overrideWithValue(null),
        readerPreferencesProvider.overrideWithValue(
          MemoryReaderPreferences(ReaderMode.swipe),
        ),
        pdfRendererProvider.overrideWithValue(
          FakeRenderer(Ok<PdfDocumentHandle>(FakeDocument(2))),
        ),
        downloadManagerProvider.overrideWithValue(downloads),
        deletedIssueListProvider.overrideWithValue(deleted),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MfwApp()),
    );
    await tester.pumpAndSettle();
    return container.read(routerProvider);
  }
}

void main() {
  testWidgets('deleting the account removes that reader\'s copies only, and '
      'then ends the notifications [IC-08, FR-AUTH-009]', (
    WidgetTester tester,
  ) async {
    useSize(tester, phone);
    final _Device device = _Device();
    await device.signIn('other@example.test');
    await device.downloads.start('fx-iss-01', mobileDataAccepted: true);
    await device.identity.signOut();
    final String uid = await device.signIn('reader@example.test');
    device.documents.stored[uid] = <String>{'notif-new-issues'};
    await device.downloads.start('fx-iss-01', mobileDataAccepted: true);
    await device.downloads.start('fx-iss-02', mobileDataAccepted: true);
    expect(device.rig.store.files, hasLength(3));

    final GoRouter router = await device.pump(tester);
    expect(device.push.topics, <String>{'notif-new-issues'});
    router.go(AppRoutes.deleteAccount);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccountText.deleteMyAccount));
    await tester.pumpAndSettle();

    expect(device.backend.calls.last.$1, 'requestAccountDeletion');
    expect(device.identity.currentUser, isNull);
    expect(device.rig.store.files, hasLength(1));
    expect(device.push.topics, isEmpty);
    expect(device.push.registered, isFalse);
    await device.signIn('other@example.test');
    expect(await device.downloads.listDownloaded(), hasLength(1));
  });

  testWidgets('sign-out keeps the copies [OQ-11]', (WidgetTester tester) async {
    useSize(tester, phone);
    final _Device device = _Device();
    await device.signIn('reader@example.test');
    await device.downloads.start('fx-iss-01', mobileDataAccepted: true);
    final GoRouter router = await device.pump(tester);
    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccountText.signOut));
    await tester.pumpAndSettle();

    expect(device.identity.currentUser, isNull);
    expect(device.rig.store.files, hasLength(1));
    expect(device.push.registered, isFalse);
  });

  testWidgets('a session that ends while a temporary copy is open takes the '
      'copy with it [MOD06-P3-T01]', (WidgetTester tester) async {
    useSize(tester, phone);
    final _Device device = _Device();
    await device.signIn('reader@example.test');
    final GoRouter router = await device.pump(tester);
    router.go(AppRoutes.reader('fx-iss-01'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, DownloadsText.readNow));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    expect(device.rig.store.files, hasLength(1));

    await device.identity.signOut();
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsNothing);
    expect(device.rig.store.files, isEmpty);
  });

  testWidgets('a stopped download resumes with full access at the start, and '
      'again on return to the foreground [MOD06-P2-T03, rule 6]', (
    WidgetTester tester,
  ) async {
    useSize(tester, phone);
    final _Device device = _Device();
    final String uid = await device.signIn('reader@example.test');
    Future<void> stopped(String issueId) => device.rig.pending.save(
      PendingDownload(
        ownerUserId: uid,
        issueId: issueId,
        mobileDataAccepted: true,
      ),
    );
    await stopped('fx-iss-01');
    await device.pump(tester);
    expect(await device.downloads.listDownloaded(), hasLength(1));

    await stopped('fx-iss-02');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(await device.downloads.listDownloaded(), hasLength(2));
  });

  testWidgets('the copies of issues deleted for good go at the start and on '
      'each return to the foreground [MOD06-P3-T02]', (
    WidgetTester tester,
  ) async {
    useSize(tester, phone);
    final _Device device = _Device();
    await device.signIn('reader@example.test');
    await device.downloads.start('fx-iss-01', mobileDataAccepted: true);
    await device.downloads.start('fx-iss-02', mobileDataAccepted: true);
    device.deleted.ids = <String>{'fx-iss-01'};
    await device.pump(tester);
    expect(device.rig.store.files, hasLength(1));

    device.deleted.ids = <String>{'fx-iss-01', 'fx-iss-02'};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(device.rig.store.files, isEmpty);
  });

  testWidgets('a Google reader on a tablet is asked for Google, not for a '
      'password, before the deletion [MOD03-P4-T01]', (
    WidgetTester tester,
  ) async {
    useSize(tester, tabletLandscape);
    final _Device device = _Device();
    await device.identity.signInWithGoogle(
      EmulatorGoogleAccounts.tokenFor(
        const EmulatorGoogleAccount(
          email: 'google@example.test',
          verified: true,
        ),
      ),
    );
    final GoRouter router = await device.pump(tester);
    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccountText.deleteAccount));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.settings);

    device.backend.failNext = const BackendCallError(
      'FAILED_PRECONDITION',
      reason: 'RECENT_SIGN_IN_REQUIRED',
    );
    await tester.tap(find.text(AccountText.deleteMyAccount));
    await tester.pumpAndSettle();
    expect(find.text(AccountText.confirmWithGoogleAndDelete), findsOneWidget);
    expect(find.text(AccountText.password), findsNothing);
  });

  testWidgets('sign-out on a tablet closes the account page beside the list, '
      'and it stays closed for the next reader', (WidgetTester tester) async {
    useSize(tester, tabletLandscape);
    final _Device device = _Device();
    await device.signIn('reader@example.test');
    final GoRouter router = await device.pump(tester);
    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccountText.yourProfile));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.tap(find.text(AccountText.signOut));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.byType(NotificationSettingsScreen), findsOneWidget);

    await device.signIn('other@example.test');
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.byType(NotificationSettingsScreen), findsOneWidget);
  });
}
