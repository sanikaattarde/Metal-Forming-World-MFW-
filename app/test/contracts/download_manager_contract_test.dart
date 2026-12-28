// What every caller of DownloadManager relies on (API_AND_MODULE_CONTRACTS
// section 6.6, PROPOSED), checked on the real manager and on the fake, so a
// screen test on the fake takes the path the app takes. Synthetic values
// only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/contracts/contracts.dart';

import '../fakes/fake_auth_service.dart';
import '../fakes/fake_download_manager.dart';
import '../fakes/test_helpers.dart';
import '../fakes/test_users.dart';
import '../features/downloads/download_test_support.dart';

typedef _Make = DownloadManager Function(
  DownloadRig rig,
  ConnectionType connection,
);

void main() {
  _contract('IssueDownloadManager', (DownloadRig rig, _) => rig.manager);
  _contract(
    'FakeDownloadManager',
    (DownloadRig rig, ConnectionType connection) =>
        FakeDownloadManager(rig.auth, rig.files, connection: connection),
  );
}

void _contract(String name, _Make make) {
  group('$name as DownloadManager', () {
    late FakeAuthService auth;
    late DownloadManager downloads;

    void use(ConnectionType connection) {
      final DownloadRig rig = DownloadRig(connection: connection);
      auth = rig.auth;
      downloads = make(rig, connection);
    }

    setUp(() => use(ConnectionType.wifi));

    Future<Result<void>> download(String issueId) =>
        downloads.start(issueId, mobileDataAccepted: true);

    Future<Result<void>> read(String issueId) =>
        downloads.start(issueId, mobileDataAccepted: true, temporary: true);

    Future<List<String>> listed() async => <String>[
      for (final DownloadedIssue copy in await downloads.listDownloaded())
        copy.issueId,
    ];

    /// `kept`, `temporary` or `none`.
    Future<String> copyOf(String issueId) async =>
        switch (await downloads.watch(issueId).first) {
          Downloaded(:final bool kept) => kept ? 'kept' : 'temporary',
          _ => 'none',
        };

    test('a download is kept, listed and opened, and closing the reader '
        'leaves it', () async {
      expect(await download('fx-iss-01'), isA<Ok<void>>());
      expect(await copyOf('fx-iss-01'), 'kept');
      expect(await downloads.openLocal('fx-iss-01'), isA<Ok<LocalIssueFile>>());
      await downloads.closeLocal('fx-iss-01');
      expect(await listed(), <String>['fx-iss-01']);
    });

    test('a temporary copy opens, is not listed, and goes when the reader '
        'closes', () async {
      expect(await read('fx-iss-01'), isA<Ok<void>>());
      expect(await copyOf('fx-iss-01'), 'temporary');
      expect(await listed(), isEmpty);
      expect(await downloads.openLocal('fx-iss-01'), isA<Ok<LocalIssueFile>>());
      await downloads.closeLocal('fx-iss-01');
      expect(await copyOf('fx-iss-01'), 'none');
      expect(
        failureCodeOf(await downloads.openLocal('fx-iss-01')),
        FailureCode.notFound,
      );
    });

    test('a temporary copy goes too when the session ended before the reader '
        'closed', () async {
      await read('fx-iss-01');
      await auth.signOut();
      await downloads.closeLocal('fx-iss-01');
      auth.signInAs(fxUsr01);
      expect(await copyOf('fx-iss-01'), 'none');
    });

    test('closing the reader stops a temporary copy being fetched', () async {
      final Future<Result<void>> reading = read('fx-iss-01');
      await settle();
      await downloads.closeLocal('fx-iss-01');
      await reading;
      expect(await copyOf('fx-iss-01'), 'none');
    });

    test('reading an issue that is kept leaves it kept', () async {
      await download('fx-iss-01');
      expect(await read('fx-iss-01'), isA<Ok<void>>());
      expect(await copyOf('fx-iss-01'), 'kept');
    });

    test('Download while reading keeps the copy', () async {
      await read('fx-iss-01');
      expect(await download('fx-iss-01'), isA<Ok<void>>());
      await downloads.closeLocal('fx-iss-01');
      expect(await listed(), <String>['fx-iss-01']);
    });

    test('a damaged copy goes, and the failure says which kind it was '
        '[FR-READ-010]', () async {
      await download('fx-iss-01');
      final AppFailure kept = await downloads.removeDamaged('fx-iss-01');
      expect(kept.code, FailureCode.fileCorrupt);
      expect(kept.retryable, isTrue);
      expect(await copyOf('fx-iss-01'), 'none');

      await read('fx-iss-01');
      final AppFailure temporary = await downloads.removeDamaged('fx-iss-01');
      expect(temporary.code, FailureCode.notFound);
      expect(await copyOf('fx-iss-01'), 'none');
    });

    test('the live list follows the kept copies only [FR-DL-008]', () async {
      final List<int> lengths = recordEvents(
        downloads.watchDownloaded().map((List<DownloadedIssue> l) => l.length),
      );
      await pumpEventQueue();
      await download('fx-iss-01');
      await read('fx-iss-02');
      await pumpEventQueue();
      await downloads.delete('fx-iss-01');
      await pumpEventQueue();
      expect(lengths, <int>[0, 1, 0]);
    });

    test('removeReader takes that reader\'s copies of both kinds only '
        '[IC-08]', () async {
      await download('fx-iss-01');
      await auth.signOut();
      auth.signInAs(fxUsr06);
      await download('fx-iss-01');
      await read('fx-iss-02');

      await downloads.removeReader(fxUsr06.userId);

      expect(await copyOf('fx-iss-01'), 'none');
      expect(await copyOf('fx-iss-02'), 'none');
      await auth.signOut();
      auth.signInAs(fxUsr01);
      expect(await listed(), <String>['fx-iss-01']);
    });

    test('removeIssues takes every reader\'s copies of them [OP-03]', () async {
      await download('fx-iss-01');
      await download('fx-iss-02');
      await auth.signOut();
      auth.signInAs(fxUsr06);
      await read('fx-iss-01');

      expect(await downloads.removeIssues(<String>{'fx-iss-01'}), 2);
      expect(await copyOf('fx-iss-01'), 'none');
      await auth.signOut();
      auth.signInAs(fxUsr01);
      expect(await listed(), <String>['fx-iss-02']);
    });

    test('mobile data is used only when accepted [FR-DL-004]', () async {
      use(ConnectionType.mobile);
      expect(
        failureCodeOf(
          await downloads.start('fx-iss-01', mobileDataAccepted: false),
        ),
        FailureCode.invalidInput,
      );
      expect(await download('fx-iss-01'), isA<Ok<void>>());
    });

    test('signed out, nothing starts, shows or opens [rule 7]', () async {
      await download('fx-iss-01');
      await auth.signOut();
      expect(
        failureCodeOf(await download('fx-iss-02')),
        FailureCode.unauthenticated,
      );
      expect(await listed(), isEmpty);
      expect(await copyOf('fx-iss-01'), 'none');
      expect(
        failureCodeOf(await downloads.openLocal('fx-iss-01')),
        FailureCode.unauthenticated,
      );
    });
  });
}
