import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'crash_reporter.dart';

/// Sends one report to the crash service: the redacted error text, the
/// redacted stack and whether it was fatal.
typedef CrashRecorder = Future<void> Function(
  String error,
  StackTrace stack, {
  required bool fatal,
});

/// [CrashSink] over Firebase Crashlytics (MOD02-P2-T01; DEC-028 and TD-16,
/// chosen for OQ-23's crash part on 19 December 2026). It sends only what a
/// [CrashReport] holds, which is already redacted, and it never sets a user
/// identifier, a custom key or a log line, so a report cannot name a reader
/// (NFR-OBS-001, DATA-014).
final class CrashlyticsSink implements CrashSink {
  /// Creates the sink. Tests pass [record]; the app uses Crashlytics, which
  /// is looked up only when a report is sent.
  CrashlyticsSink({CrashRecorder? record})
    : _record = record ?? _sendToCrashlytics;

  final CrashRecorder _record;

  static Future<void> _sendToCrashlytics(
    String error,
    StackTrace stack, {
    required bool fatal,
  }) => FirebaseCrashlytics.instance.recordError(
    error,
    stack,
    fatal: fatal,
    printDetails: false,
  );

  @override
  Future<void> send(CrashReport report) => _record(
    report.error,
    StackTrace.fromString(report.stack),
    fatal: report.fatal,
  );
}

/// Sets the Crashlytics SDK's own collection to CFG-11. The Android manifest
/// and the iOS Info.plist start it off, so with the switch off nothing leaves
/// the device, not even a crash in the platform code.
Future<void> applyCrashCollection({required bool enabled}) =>
    FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(enabled);
