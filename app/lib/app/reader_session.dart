import 'dart:async';

import 'package:flutter/foundation.dart';

import '../contracts/contracts.dart';
import '../core/logging/app_logger.dart';
import '../features/downloads/downloads.dart';
import '../features/notifications/notifications.dart';

/// The reader's session: the one place that says what the app does when it
/// changes (PROPOSED, 28 December 2026). It takes its modules through its
/// constructor and does not know Riverpod (DEC-013).
///
/// - The app starts: the removal of a deleted reader's copies is finished if
///   it failed before (IC-08), and the copies of issues deleted for good go
///   (OP-03). Once the session is known, the device's topics follow the
///   reader, or the visitor (DATA-007). Nothing is unregistered.
/// - A reader signs in, or replaces another one: the device's topics follow
///   that reader.
/// - Full access is reached: the notification choices held on the device move
///   to the account (threat T25), then stopped downloads resume (rule 6).
/// - The session ends: the device's topics end, then its push registration
///   (OQ-55 working position). Kept copies stay, hidden until the same reader
///   is back (OQ-11 working position).
/// - The account is deleted: that reader's copies go before the sign-out
///   (IC-08, DEC-029). Then the session ends, as above.
/// - The app returns to the foreground: a removal that failed is finished,
///   stopped downloads resume (OQ-54 working position), then the copies of
///   issues deleted for good go.
///
/// Each reaction is started in that order and none waits for the one before
/// it, so a slow or failed one never holds back the rest: a topic call can
/// wait for the network, and a download must not wait with it. The
/// notification service runs its own calls one at a time, in the order they
/// were started. A reaction that fails is logged by its name and the type of
/// the error only, never with an identifier, and has its next chance at the
/// next transition.
///
/// The screens follow [access] on their own: the guard steers by it
/// (DEC-014), and the server decides (DEC-009).
final class ReaderSession {
  /// Creates the session and starts it. [sessions] is MOD-03's
  /// `watchSession`, listened to only when there are [notifications]. A
  /// module that is null does not exist in this build and is left out.
  ReaderSession({
    required Stream<AuthSession?> Function() sessions,
    required this._logger,
    this._downloads,
    this._notifications,
    this._deletedIssues,
  }) {
    _finishRemovals();
    unawaited(_react('remove copies of deleted issues', _sweep));
    if (_notifications != null) {
      _sessions = sessions().listen(
        _sessionChanged,
        onError: (Object error) => _failed('follow the session', error),
      );
    }
  }

  final AppLogger _logger;
  final DownloadManager? _downloads;
  final DeviceNotificationService? _notifications;
  final DeletedIssueList? _deletedIssues;

  final ValueNotifier<AccessState> _access = ValueNotifier<AccessState>(
    AccessState.signedOut,
  );
  StreamSubscription<AuthSession?>? _sessions;
  bool _known = false;
  String? _readerId;

  /// The latest access state; signed out until the first one arrives.
  ValueListenable<AccessState> get access => _access;

  /// The access state is now [state].
  void accessChanged(AccessState state) {
    if (state == _access.value) {
      return;
    }
    _access.value = state;
    if (state == AccessState.fullAccess) {
      unawaited(
        _react('move held choices', () => _notifications?.adoptHeldChoices()),
      );
      unawaited(_react('resume downloads', () => _downloads?.resumePending()));
    }
  }

  /// The account of [userId] was deleted and its session has not ended yet.
  /// Completes once the reader's copies are gone, or could not be removed.
  Future<void> accountDeleted(String userId) =>
      _react('remove copies', () => _downloads?.removeReader(userId));

  /// The app came back to the foreground.
  void returned() {
    _finishRemovals();
    unawaited(_react('resume downloads', () => _downloads?.resumePending()));
    unawaited(_react('remove copies of deleted issues', _sweep));
  }

  /// Stops following the session.
  void dispose() {
    unawaited(_sessions?.cancel());
    _access.dispose();
  }

  void _sessionChanged(AuthSession? session) {
    final String? readerId = session?.userId;
    if (_known && readerId == _readerId) {
      return;
    }
    // A visitor at start-up has no session that ended.
    final bool ended = _known && readerId == null;
    _known = true;
    _readerId = readerId;
    unawaited(
      ended
          ? _react('end notifications', () => _notifications?.clearDevice())
          : _react(
              'sync notifications',
              () => _notifications?.syncTo(readerId),
            ),
    );
  }

  void _finishRemovals() => unawaited(
    _react('finish removing copies', () => _downloads?.finishRemovals()),
  );

  Future<Object?>? _sweep() {
    final DownloadManager? downloads = _downloads;
    final DeletedIssueList? deletedIssues = _deletedIssues;
    return downloads == null || deletedIssues == null
        ? null
        : sweepDeletedIssues(deletedIssues, downloads);
  }

  Future<void> _react(String step, Future<Object?>? Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _failed(step, error);
    }
  }

  void _failed(String step, Object error) => _logger.warning(
    'session step failed',
    context: <String, Object?>{'step': step, 'error': '${error.runtimeType}'},
  );
}
