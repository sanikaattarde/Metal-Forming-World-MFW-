// MOD02-P2-T01, DEC-028: the Crashlytics adapter sends only the redacted report, with
// no reader identity (NFR-OBS-001, DATA-014). The platform side is checked
// on a device by SM-10 (DEPLOYMENT_PLAN.md section 6).
import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/core/monitoring/crash_reporter.dart';
import 'package:mfw_app/core/monitoring/crashlytics_sink.dart';

final class _Sent {
  _Sent(this.error, this.stack, this.fatal);
  final String error;
  final StackTrace stack;
  final bool fatal;
}

void main() {
  test(
    'a report goes to Crashlytics as its redacted text, fatal or not',
    () async {
      final List<_Sent> sent = <_Sent>[];
      final CrashlyticsSink sink = CrashlyticsSink(
        record: (String error, StackTrace stack, {required bool fatal}) async {
          sent.add(_Sent(error, stack, fatal));
        },
      );
      await sink.send(
        const CrashReport(
          error: 'StateError: x',
          stack: '#0 main (a.dart:1:1)',
          fatal: true,
        ),
      );
      await sink.send(
        const CrashReport(error: 'StateError: y', stack: '', fatal: false),
      );
      expect(sent.map((_Sent s) => s.error), <String>[
        'StateError: x',
        'StateError: y',
      ]);
      expect(sent.map((_Sent s) => s.fatal), <bool>[true, false]);
      expect(sent.first.stack.toString(), contains('a.dart:1:1'));
    },
  );

  test('DATA-014: through the guarded reporter an address never reaches Crashlytics', () async {
    final List<String> errors = <String>[];
    final GuardedCrashReporter reporter = GuardedCrashReporter(
      enabled: true,
      sink: CrashlyticsSink(
        record: (String error, StackTrace stack, {required bool fatal}) async {
          errors.add('$error $stack');
        },
      ),
    );
    await reporter.recordNonFatal(
      StateError('failed for reader@example.test'),
      StackTrace.current,
    );
    expect(errors.single, isNot(contains('reader@example.test')));
  });

  test('a failure to send is swallowed by the guarded reporter', () async {
    final GuardedCrashReporter reporter = GuardedCrashReporter(
      enabled: true,
      sink: CrashlyticsSink(
        record: (String error, StackTrace stack, {required bool fatal}) =>
            Future<void>.error(StateError('down')),
      ),
    );
    await reporter.recordFatal(StateError('x'), StackTrace.current);
  });
}
