import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/downloads/domain/download_ports.dart';
import 'package:mfw_app/features/downloads/domain/file_names.dart';

// MOD06-P2-T01, T04 and T05 (pull request #65) take this from Yuvraj
// Gaykhe's spike on spike/yg-ws-b and add the repair of section 4.4.
// MOD06-P2-T03 resumes from the partial file's length (I-5), waits in
// WaitingForNetwork while the network is down, asks for a new grant after
// expiry (DEC-020), and resumes a stopped download the next time the app is
// open (rule 6, OQ-54 working position).
// MOD06-P3-T01 adds the temporary copy kind, on the OQ-08
// working position of 12 November 2026 (PROVISIONAL).
// MOD06-P3-T02 adds what happens to copies when their reader or their issue
// goes, on the OQ-11 working position.

/// [DownloadManager] over the MOD-06 ports (API_AND_MODULE_CONTRACTS
/// section 6.6; PDF_READER_AND_OFFLINE_DESIGN section 4).
///
/// Copies are kept per reader (rule 7): [listDownloaded] and [openLocal]
/// see only the signed-in reader's copies. A copy is listed only after its
/// size and hash match (rule 4, invariant I-1).
final class IssueDownloadManager implements DownloadManager {
  /// Creates the manager. [currentUserId] gives the signed-in reader's ID,
  /// or null when signed out.
  IssueDownloadManager({
    required this._files,
    required this._transport,
    required this._store,
    required this._verifier,
    required this._registry,
    required this._connectivity,
    required this._currentUserId,
    DateTime Function()? clock,
    PendingDownloads? pending,
    OwedRemovals? removals,
    Future<void> Function(Duration delay)? sleep,
    this.maxAttemptsWithoutProgress = 5,
  }) : _clock = clock ?? _utcNow,
       _pending = pending ?? MemoryPendingDownloads(),
       _removals = removals ?? MemoryOwedRemovals(),
       _sleep = sleep ?? _delay;

  static Future<void> _delay(Duration delay) => Future<void>.delayed(delay);

  /// How many tries in a row may move no bytes before a download stops
  /// with a retry. Its partial file is kept, so it resumes later.
  final int maxAttemptsWithoutProgress;

  final PendingDownloads _pending;
  final OwedRemovals _removals;
  final Future<void> Function(Duration delay) _sleep;
  final Map<(String, String), Completer<void>> _wakers =
      <(String, String), Completer<void>>{};

  static DateTime _utcNow() => DateTime.now().toUtc();

  final IssueFileService _files;
  final FileTransport _transport;
  final FileStore _store;
  final HashVerifier _verifier;
  final DownloadRegistry _registry;
  final ConnectivityService _connectivity;
  final String? Function() _currentUserId;
  final DateTime Function() _clock;

  final Map<(String, String), DownloadedIssue> _copies =
      <(String, String), DownloadedIssue>{};

  /// Temporary copies, in memory only: never in the registry, so the repair
  /// at the next start deletes a file left behind.
  final Map<(String, String), DownloadedIssue> _temporary =
      <(String, String), DownloadedIssue>{};

  /// Downloads under way that end as temporary copies.
  final Set<(String, String)> _temporaryWanted = <(String, String)>{};
  final Map<(String, String), DownloadStatus> _status =
      <(String, String), DownloadStatus>{};
  final Map<(String, String), Future<Result<void>>> _running =
      <(String, String), Future<Result<void>>>{};
  final Set<(String, String)> _cancelRequested = <(String, String)>{};
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );
  Future<void>? _loading;

  /// True while the repair of section 4.4 is still owed: it failed at load,
  /// so it runs in full before the next list.
  bool _repairPending = false;

  /// Loads the registry once. A failed load is not kept, so the next call
  /// tries again instead of failing for the rest of the session.
  Future<void> get _ready => _loading ??= _loadRegistry().catchError((
    Object error,
    StackTrace stackTrace,
  ) {
    _loading = null;
    Error.throwWithStackTrace(error, stackTrace);
  });

  static const Err<void> _unauthenticated = Err<void>(
    AppFailure(FailureCode.unauthenticated),
  );

  @override
  Stream<DownloadStatus> watch(String issueId) {
    StreamSubscription<void>? subscription;
    bool cancelled = false;
    late final StreamController<DownloadStatus> out;
    out = StreamController<DownloadStatus>(
      onListen: () => unawaited(
        _ready.then((_) {
          if (cancelled) {
            return;
          }
          out.add(_statusOf(issueId));
          subscription = _changes.stream.listen(
            (_) => out.add(_statusOf(issueId)),
          );
        }),
      ),
      onCancel: () {
        cancelled = true;
        return subscription?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<Result<DownloadPlan>> prepare(String issueId) async {
    switch (await _files.requestIssueFile(issueId)) {
      case Err<IssueFileGrant>(:final AppFailure failure):
        return Err<DownloadPlan>(failure);
      case Ok<IssueFileGrant>(:final IssueFileGrant value):
        final ConnectionType connection = await _connectivity.current();
        // TODO(yg): the margin above the file size is RD-02.
        final int free = await _store.freeBytes();
        return Ok<DownloadPlan>(
          DownloadPlan(
            sizeBytes: value.sizeBytes,
            onMobileData: connection == ConnectionType.mobile,
            enoughSpace: free >= value.sizeBytes,
          ),
        );
    }
  }

  /// Starts a download. On mobile data it fails with `invalidInput` until
  /// [mobileDataAccepted] is true (RS FR-DL-004). A second start while one
  /// runs returns the first one's result (invariant I-4).
  @override
  Future<Result<void>> start(
    String issueId, {
    required bool mobileDataAccepted,
    bool temporary = false,
  }) {
    final String? userId = _currentUserId();
    if (userId == null) {
      return Future<Result<void>>.value(_unauthenticated);
    }
    final (String, String) key = (userId, issueId);
    if (temporary) {
      return _startTemporary(key, mobileDataAccepted);
    }
    // Download while reading a temporary copy keeps that copy.
    _temporaryWanted.remove(key);
    final DownloadedIssue? reading = _temporary.remove(key);
    if (reading != null) {
      return _keep(key, reading);
    }
    return _running[key] ?? _run(key, mobileDataAccepted);
  }

  Future<Result<void>> _run((String, String) key, bool mobileDataAccepted) =>
      _running[key] = _guarded(key, mobileDataAccepted).whenComplete(() {
        _running.remove(key);
        _cancelRequested.remove(key);
        _temporaryWanted.remove(key);
      });

  Future<Result<void>> _keep((String, String) key, DownloadedIssue copy) async {
    await _registry.save(copy);
    _copies[key] = copy;
    _notify();
    return const Ok<void>(null);
  }

  Future<Result<void>> _startTemporary(
    (String, String) key,
    bool mobileDataAccepted,
  ) async {
    await _ready;
    if (_copies.containsKey(key) || _temporary.containsKey(key)) {
      return const Ok<void>(null);
    }
    final Future<Result<void>>? running = _running[key];
    if (running != null) {
      return running;
    }
    _temporaryWanted.add(key);
    return _run(key, mobileDataAccepted);
  }

  /// The copies are found by their issue, not by the signed-in reader: the
  /// session may have ended before the reader closed.
  @override
  Future<void> closeLocal(String issueId) => _discard(<(String, String)>{
    for (final (String, String) key in <(String, String)>{
      ..._temporary.keys,
      ..._temporaryWanted,
    })
      if (key.$2 == issueId) key,
  });

  @override
  Future<AppFailure> removeDamaged(String issueId) async {
    final String? userId = _currentUserId();
    if (userId != null && _temporary.containsKey((userId, issueId))) {
      await _discard(<(String, String)>{(userId, issueId)});
      return const AppFailure(FailureCode.notFound);
    }
    await delete(issueId);
    return const AppFailure(FailureCode.fileCorrupt, retryable: true);
  }

  /// Removes the temporary copies of [keys], and stops any being fetched.
  Future<void> _discard(Set<(String, String)> keys) async {
    if (keys.isEmpty) {
      return;
    }
    await _cancelWhere(
      ((String, String) key) =>
          keys.contains(key) && _temporaryWanted.contains(key),
    );
    await _dropTemporaries(keys.contains);
    keys.forEach(_status.remove);
    _notify();
  }

  /// Stops a running download and deletes its partial file (RD-01,
  /// PROPOSED). Does nothing when none runs.
  @override
  Future<Result<void>> cancel(String issueId) async {
    final String? userId = _currentUserId();
    if (userId == null) {
      return _unauthenticated;
    }
    final (String, String) key = (userId, issueId);
    final Future<Result<void>>? running = _running[key];
    if (running == null) {
      return const Ok<void>(null);
    }
    _cancelRequested.add(key);
    _wake(key);
    await running;
    return const Ok<void>(null);
  }

  /// Deletes the reader's copy and frees its space (RS FR-DL-009). The file
  /// goes first, then the row.
  @override
  Future<Result<void>> delete(String issueId) async {
    await _ready;
    final String? userId = _currentUserId();
    if (userId == null) {
      return _unauthenticated;
    }
    final DownloadedIssue? copy = _copies[(userId, issueId)];
    if (copy == null) {
      return const Err<void>(AppFailure(FailureCode.notFound));
    }
    await _store.deleteFile(copy.localFile.path);
    await _forget(copy);
    return const Ok<void>(null);
  }

  /// Removes [userId]'s copies, downloads under way, stopped downloads and
  /// their partial files, as after account deletion (IC-08). A partial
  /// file that another reader's stopped download of the same issue may
  /// share is left to that download.
  ///
  /// The removal is noted first, so [finishRemovals] can finish one that
  /// fails here. One that cannot be noted is still made.
  @override
  Future<void> removeReader(String userId) async {
    try {
      await _removals.add(userId);
    } on Exception {
      // The removal itself matters more than the note.
    }
    await _removeReader(userId);
  }

  @override
  Future<void> finishRemovals() async => _all(<Future<void> Function()>[
    for (final String userId in await _removals.load())
      () => _removeReader(userId),
  ]);

  Future<void> _removeReader(String userId) async {
    await _ready;
    await _cancelWhere(((String, String) key) => key.$1 == userId);
    await _all(<Future<void> Function()>[
      ..._removalsOf((DownloadedIssue copy) => copy.ownerUserId == userId),
      () => _dropTemporaries(((String, String) key) => key.$1 == userId),
      () => _dropPendingOf(userId),
    ]);
    await _removals.remove(userId);
  }

  /// One step for each kept copy that [matches], to remove it.
  List<Future<void> Function()> _removalsOf(
    bool Function(DownloadedIssue copy) matches,
  ) => <Future<void> Function()>[
    for (final DownloadedIssue copy in _copies.values.where(matches).toList())
      () async {
        await _store.deleteFile(copy.localFile.path);
        await _forget(copy);
      },
  ];

  /// Runs [steps] one after another. One that fails holds back no other, and
  /// the first failure is thrown at the end.
  static Future<void> _all(List<Future<void> Function()> steps) async {
    (Object, StackTrace)? failed;
    for (final Future<void> Function() step in steps) {
      try {
        await step();
      } on Exception catch (error, stackTrace) {
        failed ??= (error, stackTrace);
      }
    }
    if (failed != null) {
      Error.throwWithStackTrace(failed.$1, failed.$2);
    }
  }

  Future<void> _dropPendingOf(String userId) async {
    final List<PendingDownload> pending = await _pending.load();
    final Set<String> others = <String>{
      for (final PendingDownload p in pending)
        if (p.ownerUserId != userId) p.issueId,
    };
    for (final PendingDownload p in pending) {
      if (p.ownerUserId == userId) {
        // The record goes last: it is how a second try finds the files.
        if (!others.contains(p.issueId)) {
          await _dropPartials(p.issueId);
        }
        await _pending.remove(ownerUserId: userId, issueId: p.issueId);
      }
    }
    _status.removeWhere(
      ((String, String) key, DownloadStatus _) => key.$1 == userId,
    );
    _notify();
  }

  /// Removes every reader's copies of [issueIds], and any download of them,
  /// once OP-03 lists them as deleted for good.
  @override
  Future<int> removeIssues(Set<String> issueIds) async {
    if (issueIds.isEmpty) {
      return 0;
    }
    await _ready;
    await _cancelWhere(((String, String) key) => issueIds.contains(key.$2));
    final List<Future<void> Function()> kept = _removalsOf(
      (DownloadedIssue copy) => issueIds.contains(copy.issueId),
    );
    await _all(kept);
    final int removed =
        kept.length +
        await _dropTemporaries(
          ((String, String) key) => issueIds.contains(key.$2),
        );
    for (final PendingDownload p in await _pending.load()) {
      if (issueIds.contains(p.issueId)) {
        await _pending.remove(ownerUserId: p.ownerUserId, issueId: p.issueId);
      }
    }
    for (final String issueId in issueIds) {
      await _dropPartials(issueId);
    }
    _status.removeWhere(
      ((String, String) key, DownloadStatus _) => issueIds.contains(key.$2),
    );
    _notify();
    return removed;
  }

  /// Cancels each download under way whose key [matches], and waits for it.
  Future<void> _cancelWhere(bool Function((String, String) key) matches) async {
    final List<Future<Result<void>>> stopping = <Future<Result<void>>>[];
    for (final MapEntry<(String, String), Future<Result<void>>> running
        in _running.entries.toList()) {
      if (matches(running.key)) {
        _cancelRequested.add(running.key);
        _wake(running.key);
        stopping.add(running.value);
      }
    }
    await Future.wait(stopping);
  }

  /// The signed-in reader's copies, after the same check of each row
  /// against its file as at start (section 4.4).
  @override
  Future<List<DownloadedIssue>> listDownloaded() async {
    await _ready;
    final String? userId = _currentUserId();
    if (_repairPending) {
      await _repairAll();
      _repairPending = false;
    } else {
      await _repairRows(
        _copies.values
            .where((DownloadedIssue copy) => copy.ownerUserId == userId)
            .toList(),
      );
    }
    return _keptCopies();
  }

  /// The signed-in reader's copies in memory, by issue.
  List<DownloadedIssue> _keptCopies() {
    final String? userId = _currentUserId();
    return _copies.values
        .where((DownloadedIssue copy) => copy.ownerUserId == userId)
        .toList()
      ..sort(
        (DownloadedIssue a, DownloadedIssue b) =>
            a.issueId.compareTo(b.issueId),
      );
  }

  /// Follows the copies in memory after the first list, so the progress of
  /// a download costs no file check and emits nothing.
  @override
  Stream<List<DownloadedIssue>> watchDownloaded() {
    StreamSubscription<void>? subscription;
    bool cancelled = false;
    late final StreamController<List<DownloadedIssue>> out;
    Future<void> follow() async {
      try {
        await listDownloaded();
      } on Object catch (error, stackTrace) {
        if (!cancelled) {
          out.addError(error, stackTrace);
          unawaited(out.close());
        }
        return;
      }
      if (cancelled) {
        return;
      }
      List<DownloadedIssue> last = _keptCopies();
      out.add(last);
      subscription = _changes.stream.listen((_) {
        final List<DownloadedIssue> now = _keptCopies();
        if (!listEquals(now, last)) {
          last = now;
          out.add(now);
        }
      });
    }

    out = StreamController<List<DownloadedIssue>>(
      onListen: () => unawaited(follow()),
      onCancel: () {
        cancelled = true;
        return subscription?.cancel();
      },
    );
    return out.stream;
  }

  /// Hands a complete copy to MOD-07. The length is checked again on open;
  /// a missing file drops the row (`notFound`), and a file of the wrong
  /// length is deleted as damaged (`fileCorrupt`, retryable).
  @override
  Future<Result<LocalIssueFile>> openLocal(String issueId) async {
    await _ready;
    final String? userId = _currentUserId();
    if (userId == null) {
      return const Err<LocalIssueFile>(AppFailure(FailureCode.unauthenticated));
    }
    final (String, String) key = (userId, issueId);
    final DownloadedIssue? copy = _copies[key] ?? _temporary[key];
    if (copy == null) {
      return const Err<LocalIssueFile>(AppFailure(FailureCode.notFound));
    }
    final bool temporary = !_copies.containsKey(key);
    final int? length = await _store.fileLength(copy.localFile.path);
    if (length == null) {
      temporary ? _dropTemporary(key) : await _forget(copy);
      return const Err<LocalIssueFile>(AppFailure(FailureCode.notFound));
    }
    if (length != copy.sizeBytes) {
      await _store.deleteFile(copy.localFile.path);
      temporary ? _dropTemporary(key) : await _forget(copy);
      return const Err<LocalIssueFile>(
        AppFailure(FailureCode.fileCorrupt, retryable: true),
      );
    }
    return Ok<LocalIssueFile>(copy.localFile);
  }

  /// Loads the registry and repairs it against the files on disk
  /// (`PDF_READER_AND_OFFLINE_DESIGN.md` section 4.4, PROPOSED). The
  /// checksum is not recomputed, so the first page is not delayed
  /// (NFR-PERF-001).
  ///
  /// The repair is best effort: if the file store fails during it, the rows
  /// still load, so kept copies can open, and the whole repair runs again
  /// before the next list.
  Future<void> _loadRegistry() async {
    for (final DownloadedIssue copy in await _registry.load()) {
      _copies[(copy.ownerUserId, copy.issueId)] = copy;
    }
    try {
      await _repairAll();
      _repairPending = false;
    } on Exception {
      _repairPending = true;
    }
  }

  /// The repair of every row, then of orphan files: a file with no row, as
  /// after a crash between the move and the row (invariant I-3). Rows of
  /// every reader count, so another reader's copy is left alone (section
  /// 6.2).
  Future<void> _repairAll() async {
    await _repairRows(_copies.values.toList());
    final Set<String> known = <String>{
      for (final DownloadedIssue copy in _copies.values) copy.localFile.path,
      // A temporary copy of this session is known; one of an earlier
      // session has no row and goes here.
      for (final DownloadedIssue copy in _temporary.values) copy.localFile.path,
    };
    await Future.wait(<Future<void>>[
      for (final String path in await _store.completeFiles())
        if (!known.contains(path)) _store.deleteFile(path),
    ]);
  }

  /// Drops each row in [copies] whose file is missing, and deletes the file
  /// and the row where the length differs: the issue then shows as not
  /// downloaded (FR-STATE-004).
  /// The checks run side by side, so a long list is not checked file by
  /// file.
  Future<void> _repairRows(List<DownloadedIssue> copies) async {
    await Future.wait(<Future<void>>[
      for (final DownloadedIssue copy in copies) _repairRow(copy),
    ]);
  }

  Future<void> _repairRow(DownloadedIssue copy) async {
    final int? length = await _store.fileLength(copy.localFile.path);
    if (length == null) {
      await _forget(copy);
    } else if (length != copy.sizeBytes) {
      await _store.deleteFile(copy.localFile.path);
      await _forget(copy);
    }
  }

  /// [_download], where a storage error fails the download instead of
  /// leaving it queued.
  Future<Result<void>> _guarded(
    (String, String) key,
    bool mobileDataAccepted,
  ) async {
    try {
      return await _download(key, mobileDataAccepted);
    } on Exception {
      return _fail(
        key,
        const AppFailure(
          FailureCode.unknown,
          retryable: true,
          detail: 'storage',
        ),
      );
    }
  }

  Future<Result<void>> _download(
    (String, String) key,
    bool mobileDataAccepted,
  ) async {
    await _ready;
    final (String userId, String issueId) = key;
    if (_copies.containsKey(key)) {
      await _forgetPending(key);
      return const Ok<void>(null);
    }
    final ConnectionType connection = await _connectivity.current();
    if (connection == ConnectionType.none) {
      return _fail(key, const AppFailure(FailureCode.network, retryable: true));
    }
    if (connection == ConnectionType.mobile && !mobileDataAccepted) {
      return const Err<void>(
        AppFailure(
          FailureCode.invalidInput,
          detail: 'mobile data not accepted',
        ),
      );
    }
    _setStatus(key, const Queued());
    IssueFileGrant grant;
    switch (await _files.requestIssueFile(issueId)) {
      case Err<IssueFileGrant>(:final AppFailure failure):
        if (failure.code == FailureCode.notFound) {
          // The issue was unpublished or removed, so a stopped download of
          // it never resumes: its bytes and its record go.
          await _dropPartials(issueId);
          await _forgetPending(key);
        }
        return _fail(key, failure);
      case Ok<IssueFileGrant>(:final IssueFileGrant value):
        grant = value;
    }
    // A temporary copy is not resumed after a restart.
    if (!_temporaryWanted.contains(key)) {
      await _pending.save(
        PendingDownload(
          ownerUserId: userId,
          issueId: issueId,
          mobileDataAccepted: mobileDataAccepted,
        ),
      );
    }

    String fileName = _freeFileName(issueId, grant.revision);
    String partial = partialFileName(fileName);
    // Rule 1: go on from the bytes held. A partial file longer than the
    // file cannot be this file, so it is dropped.
    int received = await _store.partialLength(partial);
    // A partial file of another revision, left when the app closed, can
    // never be resumed (rule 8).
    await _dropPartials(issueId, keep: partial);
    if (received > grant.sizeBytes) {
      await _store.deletePartial(partial);
      received = 0;
    }
    if (await _store.freeBytes() < grant.sizeBytes - received) {
      await _store.deletePartial(partial);
      await _forgetPending(key);
      return _fail(key, const AppFailure(FailureCode.insufficientStorage));
    }

    int stalled = 0;
    bool rangeIgnored = false;
    while (true) {
      if (_cancelRequested.contains(key)) {
        return _cancelled(key, partial);
      }
      // Rule 2: an expired grant is renewed before it is used.
      if (!grant.expiresAt.isAfter(_clock())) {
        switch (await _files.requestIssueFile(issueId)) {
          case Err<IssueFileGrant>(:final AppFailure failure):
            return _stop(key, partial, failure);
          case Ok<IssueFileGrant>(:final IssueFileGrant value):
            if (_changed(grant, value)) {
              await _store.deletePartial(partial);
              received = 0;
              fileName = _freeFileName(issueId, value.revision);
              partial = partialFileName(fileName);
            }
            grant = value;
        }
      }
      if (received == grant.sizeBytes) {
        // Every byte is held, as when the app closed before the check.
        break;
      }
      final int before = received;
      final IssueFileGrant current = grant;
      final String target = partial;
      _setStatus(key, InProgress(received, current.sizeBytes));
      final Result<void> transfer = await _transport.fetch(
        current,
        offset: received,
        onChunk: (List<int> chunk) async {
          if (_cancelRequested.contains(key)) {
            return const Err<void>(AppFailure(FailureCode.cancelled));
          }
          final Result<void> written = await _store.appendPartial(
            target,
            chunk,
          );
          if (written is Ok<void>) {
            received += chunk.length;
            _setStatus(key, InProgress(received, current.sizeBytes));
          }
          return written;
        },
      );
      if (transfer is Ok<void>) {
        break;
      }
      final AppFailure failure = (transfer as Err<void>).failure;
      if (failure.code == FailureCode.cancelled ||
          _cancelRequested.contains(key)) {
        return _cancelled(key, partial);
      }
      stalled = received > before ? 0 : stalled + 1;
      if (stalled >= maxAttemptsWithoutProgress) {
        return _stop(key, partial, failure);
      }
      switch (failure.code) {
        case FailureCode.network || FailureCode.timeout:
          // Rule 1: wait for the network, then go on from the bytes held.
          _setStatus(key, WaitingForNetwork(received, current.sizeBytes));
          if (!await _waitForNetwork(key, mobileDataAccepted) ||
              !await _pause(key, _backoff(stalled))) {
            return _cancelled(key, partial);
          }
        case FailureCode.forbidden when failure.retryable:
          // Rule 2: the link expired or was refused; ask for a new grant.
          switch (await _files.requestIssueFile(issueId)) {
            case Err<IssueFileGrant>(:final AppFailure failure):
              return _stop(key, partial, failure);
            case Ok<IssueFileGrant>(:final IssueFileGrant value):
              if (_changed(grant, value)) {
                await _store.deletePartial(partial);
                received = 0;
                fileName = _freeFileName(issueId, value.revision);
                partial = partialFileName(fileName);
              }
              grant = value;
          }
        case FailureCode.invalidResponse when before > 0 && !rangeIgnored:
          // The server ignored the range: start the file again, once.
          rangeIgnored = true;
          await _store.deletePartial(partial);
          received = 0;
        case FailureCode.serviceUnavailable when failure.retryable:
          if (!await _pause(key, _backoff(stalled))) {
            return _cancelled(key, partial);
          }
        default:
          return _stop(key, partial, failure);
      }
    }

    _setStatus(key, const Verifying());
    final bool verified =
        await _store.partialLength(partial) == grant.sizeBytes &&
        await _verifier.hashOf(_store.readPartial(partial)) ==
            grant.contentHash;
    if (!verified) {
      await _store.deletePartial(partial);
      await _forgetPending(key);
      return _fail(
        key,
        const AppFailure(FailureCode.fileCorrupt, retryable: true),
      );
    }
    final String path;
    switch (await _store.promotePartial(partial, fileName)) {
      case Err<String>(:final AppFailure failure):
        return _fail(key, failure);
      case Ok<String>(:final String value):
        path = value;
    }
    final DownloadedIssue copy = DownloadedIssue(
      issueId: issueId,
      ownerUserId: userId,
      fileRevision: grant.revision,
      localFile: LocalIssueFile(
        issueId: issueId,
        fileRevision: grant.revision,
        path: path,
      ),
      sizeBytes: grant.sizeBytes,
      downloadedAt: _clock(),
      contentHash: grant.contentHash,
    );
    if (_temporaryWanted.contains(key)) {
      // Read: kept in memory only, so it is not listed and not resumed.
      _temporary[key] = copy;
      await _forgetPending(key);
      _status.remove(key);
      _notify();
      return const Ok<void>(null);
    }
    await _registry.save(copy);
    await _forgetPending(key);
    _copies[key] = copy;
    _status.remove(key);
    _notify();
    return const Ok<void>(null);
  }

  /// Resumes the signed-in reader's downloads that stopped before they
  /// finished, as when the app was closed or left (rule 6). Each runs as
  /// [start] would; one that already runs is left alone.
  @override
  Future<void> resumePending() async {
    await _ready;
    // The signed-in reader may be another one than before.
    _notify();
    final String? userId = _currentUserId();
    if (userId == null) {
      return;
    }
    for (final PendingDownload pending in await _pending.load()) {
      if (pending.ownerUserId != userId ||
          _running.containsKey((userId, pending.issueId))) {
        continue;
      }
      unawaited(
        start(pending.issueId, mobileDataAccepted: pending.mobileDataAccepted),
      );
    }
  }

  /// Whether [next] is for other bytes than [old], so the bytes held
  /// cannot be kept.
  static bool _changed(IssueFileGrant old, IssueFileGrant next) =>
      old.revision != next.revision ||
      old.contentHash != next.contentHash ||
      old.sizeBytes != next.sizeBytes;

  /// Waits until a usable connection is back: any but none, and mobile
  /// data only when the reader accepted it. False when the download was
  /// cancelled meanwhile.
  Future<bool> _waitForNetwork((String, String) key, bool mobileOk) async {
    bool usable(ConnectionType type) =>
        type != ConnectionType.none &&
        (type != ConnectionType.mobile || mobileOk);
    if (usable(await _connectivity.current())) {
      return !_cancelRequested.contains(key);
    }
    final Completer<void> waker = _wakers[key] = Completer<void>();
    final StreamSubscription<ConnectionType> watching = _connectivity
        .watch()
        .listen((ConnectionType type) {
          if (usable(type) && !waker.isCompleted) {
            waker.complete();
          }
        });
    await waker.future;
    await watching.cancel();
    _wakers.remove(key);
    return !_cancelRequested.contains(key);
  }

  /// Waits [delay] before the next try. A cancel ends the wait at once;
  /// false then.
  Future<bool> _pause((String, String) key, Duration delay) async {
    if (_cancelRequested.contains(key)) {
      return false;
    }
    final Completer<void> waker = _wakers[key] = Completer<void>();
    await Future.any(<Future<void>>[_sleep(delay), waker.future]);
    _wakers.remove(key);
    return !_cancelRequested.contains(key);
  }

  void _wake((String, String) key) {
    final Completer<void>? waker = _wakers[key];
    if (waker != null && !waker.isCompleted) {
      waker.complete();
    }
  }

  /// The pause before the next try: 1, 2, 4, 8 and at most 30 seconds.
  static Duration _backoff(int attempt) =>
      Duration(seconds: attempt <= 0 ? 1 : (1 << attempt).clamp(1, 30));

  /// Stops with [failure]. A retryable one keeps the partial file and the
  /// pending record, so the download resumes later (rule 6); any other
  /// drops both.
  Future<Err<void>> _stop(
    (String, String) key,
    String partial,
    AppFailure failure,
  ) async {
    if (!failure.retryable) {
      await _store.deletePartial(partial);
      await _forgetPending(key);
    }
    return _fail(key, failure);
  }

  /// A cancelled download keeps nothing (RD-01, PROPOSED).
  Future<Err<void>> _cancelled((String, String) key, String partial) async {
    await _store.deletePartial(partial);
    await _forgetPending(key);
    _status.remove(key);
    _notify();
    return const Err<void>(AppFailure(FailureCode.cancelled));
  }

  /// Deletes the partial files of [issueId], of any revision, except
  /// [keep].
  Future<void> _dropPartials(String issueId, {String? keep}) async {
    for (final String name in await _store.partialFiles()) {
      if (name != keep && isPartialOf(name, issueId)) {
        await _store.deletePartial(name);
      }
    }
  }

  Future<void> _forgetPending((String, String) key) =>
      _pending.remove(ownerUserId: key.$1, issueId: key.$2);

  /// The first file name for [issueId] that no copy on the device uses, so
  /// a second reader's copy does not replace the first (RD-05).
  String _freeFileName(String issueId, int revision) {
    final Set<String> used = <String>{
      for (final DownloadedIssue copy in <DownloadedIssue>[
        ..._copies.values,
        ..._temporary.values,
      ])
        copy.localFile.path.substring(copy.localFile.path.lastIndexOf('/') + 1),
    };
    for (int copy = 1; ; copy++) {
      final String name = issueFileName(issueId, revision, copy: copy);
      if (!used.contains(name)) {
        return name;
      }
    }
  }

  DownloadStatus _statusOf(String issueId) {
    final String? userId = _currentUserId();
    if (userId == null) {
      return const NotDownloaded();
    }
    final DownloadedIssue? copy = _copies[(userId, issueId)];
    if (copy != null) {
      return Downloaded(copy);
    }
    final DownloadedIssue? temporary = _temporary[(userId, issueId)];
    if (temporary != null) {
      return Downloaded(temporary, kept: false);
    }
    return _status[(userId, issueId)] ?? const NotDownloaded();
  }

  /// Deletes each temporary copy whose key [matches]; returns how many.
  Future<int> _dropTemporaries(
    bool Function((String, String) key) matches,
  ) async {
    final List<(String, String)> keys = _temporary.keys.where(matches).toList();
    for (final (String, String) key in keys) {
      final DownloadedIssue? copy = _temporary.remove(key);
      if (copy != null) {
        await _store.deleteFile(copy.localFile.path);
      }
    }
    return keys.length;
  }

  void _dropTemporary((String, String) key) {
    _temporary.remove(key);
    _notify();
  }

  Future<void> _forget(DownloadedIssue copy) async {
    await _registry.remove(
      ownerUserId: copy.ownerUserId,
      issueId: copy.issueId,
    );
    _copies.remove((copy.ownerUserId, copy.issueId));
    _notify();
  }

  Err<void> _fail((String, String) key, AppFailure failure) {
    _setStatus(key, Failed(failure));
    return Err<void>(failure);
  }

  void _setStatus((String, String) key, DownloadStatus status) {
    _status[key] = status;
    _notify();
  }

  void _notify() => _changes.add(null);
}
