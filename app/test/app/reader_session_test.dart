// What the app does when the reader's session changes, on ReaderSession
// itself: no widget and no Riverpod (DEC-013). The wiring is tested in
// reader_session_wiring_test.dart. Synthetic values only.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/app/reader_session.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/logging/app_logger.dart';
import 'package:mfw_app/features/notifications/notifications.dart';

import '../fakes/recording_app_logger.dart';
import '../features/downloads/kept_copy_lifecycle_test.dart'
    show FakeDeletedIssues;
import '../features/notifications/notification_fakes.dart';

/// Records what the session asks of MOD-06, and fails when told to.
final class _Downloads extends Fake implements DownloadManager {
  final List<String> calls = <String>[];
  Object? error;

  /// While set, every call waits for it.
  Completer<void>? gate;

  Future<void> _call(String name) async {
    calls.add(name);
    await gate?.future;
    if (error case final Object thrown) {
      throw thrown;
    }
  }

  @override
  Future<void> resumePending() => _call('resume');

  @override
  Future<void> removeReader(String userId) => _call('remove reader $userId');

  @override
  Future<void> finishRemovals() => _call('finish removals');

  @override
  Future<int> removeIssues(Set<String> issueIds) async {
    await _call('remove issues ${issueIds.join(' ')}');
    return issueIds.length;
  }
}

AuthSession _sessionOf(String userId, {bool verified = true}) => AuthSession(
  userId: userId,
  method: SignInMethod.email,
  emailVerified: verified,
);

void main() {
  late StreamController<AuthSession?> sessions;
  late _Downloads downloads;
  late FakePushMessaging push;
  late FakeNotificationDocuments documents;
  late MemoryDeviceChoices device;
  late FakeDeletedIssues deleted;
  late RecordingAppLogger logger;
  late ReaderSession session;
  String? userId;

  /// The session ends or starts, as MOD-03 reports it.
  Future<void> becomes(String? id) async {
    userId = id;
    sessions.add(id == null ? null : _sessionOf(id));
    await pumpEventQueue();
  }

  setUp(() {
    sessions = StreamController<AuthSession?>();
    downloads = _Downloads();
    push = FakePushMessaging();
    documents = FakeNotificationDocuments()
      ..stored['uid-1'] = <String>{'notif-new-issues'}
      ..stored['uid-2'] = <String>{'notif-major-news'};
    device = MemoryDeviceChoices();
    deleted = FakeDeletedIssues()..ids = <String>{'fx-iss-09'};
    logger = RecordingAppLogger();
    userId = null;
  });

  ReaderSession start() {
    session = ReaderSession(
      sessions: () => sessions.stream,
      downloads: downloads,
      notifications: serviceOver(
        push: push,
        documents: documents,
        device: device,
        userId: () => userId,
        accountReady: () => session.access.value == AccessState.fullAccess,
      ),
      deletedIssues: deleted,
      logger: logger,
    );
    addTearDown(session.dispose);
    return session;
  }

  test('at the start owed removals and the copies of deleted issues go, and a '
      'visitor is not unregistered', () async {
    start();
    await becomes(null);
    expect(downloads.calls, <String>[
      'finish removals',
      'remove issues fx-iss-09',
    ]);
    expect(push.calls, isEmpty);
    expect(push.registered, isTrue);
    expect(session.access.value, AccessState.signedOut);
  });

  test('at a sign-in the topics follow the reader, and another report of the '
      'same session does nothing', () async {
    start();
    await becomes(null);
    await becomes('uid-1');
    expect(push.topics, <String>{'notif-new-issues'});
    push.calls.clear();
    sessions.add(_sessionOf('uid-1', verified: false));
    await pumpEventQueue();
    expect(push.calls, isEmpty);
  });

  test('another reader in place of the first gets their own topics, and the '
      'device stays registered', () async {
    start();
    await becomes('uid-1');
    await becomes('uid-2');
    expect(push.topics, <String>{'notif-major-news'});
    expect(push.registered, isTrue);
  });

  test('held choices move, and downloads resume, only at full access '
      '[T25, rule 6]', () async {
    device.record = DeviceChoicesRecord(
      held: HeldChoices(
        userId: 'uid-3',
        categories: const <String>{'notif-expo-specials'},
      ),
    );
    start();
    await becomes('uid-3');
    session.accessChanged(AccessState.emailUnverified);
    session.accessChanged(AccessState.profileIncomplete);
    await pumpEventQueue();
    expect(documents.stored['uid-3'], isNull);
    expect(downloads.calls, isNot(contains('resume')));

    session.accessChanged(AccessState.fullAccess);
    session.accessChanged(AccessState.fullAccess);
    await pumpEventQueue();
    expect(documents.stored['uid-3'], <String>{'notif-expo-specials'});
    expect(
      downloads.calls.where((String call) => call == 'resume'),
      hasLength(1),
    );
  });

  test('at the end of a session the topics end before the registration, and '
      'no copy is touched [OQ-55, OQ-11]', () async {
    start();
    await becomes('uid-1');
    session.accessChanged(AccessState.fullAccess);
    await pumpEventQueue();
    push.calls.clear();
    downloads.calls.clear();

    session.accessChanged(AccessState.signedOut);
    await becomes(null);
    expect(push.calls, <String>['unsubscribe notif-new-issues', 'unregister']);
    expect(downloads.calls, isEmpty);
  });

  test('a deleted account loses its own copies, and the call waits for it '
      '[IC-08]', () async {
    start();
    await pumpEventQueue();
    downloads
      ..calls.clear()
      ..gate = Completer<void>();
    bool done = false;
    final Future<void> deleted = session
        .accountDeleted('uid-1')
        .then((_) => done = true);
    await pumpEventQueue();
    expect(downloads.calls, <String>['remove reader uid-1']);
    expect(done, isFalse);
    downloads.gate!.complete();
    await deleted;
  });

  test('back in the foreground, owed removals are finished, downloads resume '
      'and the copies of deleted issues go [IC-08, rule 6, OP-03]', () async {
    start();
    await pumpEventQueue();
    downloads.calls.clear();
    session.returned();
    await pumpEventQueue();
    expect(downloads.calls, <String>[
      'finish removals',
      'resume',
      'remove issues fx-iss-09',
    ]);
  });

  test('a reaction that fails stops no other one, and the log names neither '
      'the reader nor the error text', () async {
    downloads.error = StateError('synthetic failure for uid-1');
    start();
    await becomes('uid-1');
    session.accessChanged(AccessState.fullAccess);
    session.returned();
    await session.accountDeleted('uid-1');
    await becomes(null);

    expect(push.registered, isFalse);
    expect(
      <Object?>{for (final LogRecord r in logger.records) r.context['step']},
      <String>{
        'remove copies of deleted issues',
        'resume downloads',
        'remove copies',
        'finish removing copies',
      },
    );
    for (final LogRecord record in logger.records) {
      expect('${record.message} ${record.context}', isNot(contains('uid-1')));
      expect(record.error, isNull);
    }
  });

  test('without its modules the session still gives the access state', () {
    final ReaderSession bare = ReaderSession(
      sessions: () => throw StateError('not listened to'),
      logger: logger,
    );
    addTearDown(bare.dispose);
    bare
      ..accessChanged(AccessState.fullAccess)
      ..returned();
    expect(bare.access.value, AccessState.fullAccess);
  });
}
