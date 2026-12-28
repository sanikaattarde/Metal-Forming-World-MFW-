import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/contracts/result.dart';
import 'package:mfw_app/core/errors/database_failure.dart';

void main() {
  AppFailure read(String code, DatabaseCall call) =>
      failureFromDatabase(code, call: call, subject: 'test read');

  group('whatever the call was for', () {
    for (final DatabaseCall call in DatabaseCall.values) {
      for (final (String code, FailureCode expected) in <(String, FailureCode)>[
        ('unavailable', FailureCode.network),
        ('deadline-exceeded', FailureCode.timeout),
        ('resource-exhausted', FailureCode.serviceUnavailable),
        ('internal', FailureCode.serviceUnavailable),
        ('aborted', FailureCode.serviceUnavailable),
      ]) {
        test('${call.name}: $code is ${expected.name}, retryable '
            '[FR-STATE-003]', () {
          final AppFailure failure = read(code, call);
          expect(failure.code, expected);
          expect(failure.retryable, isTrue);
        });
      }
    }
  });

  group('what depends on the call', () {
    for (final (String code, FailureCode ownRecords, FailureCode catalogue)
        in <(String, FailureCode, FailureCode)>[
          ('permission-denied', FailureCode.forbidden, FailureCode.notFound),
          ('not-found', FailureCode.notFound, FailureCode.notFound),
          ('unauthenticated', FailureCode.unauthenticated, FailureCode.unknown),
          ('invalid-argument', FailureCode.invalidInput, FailureCode.unknown),
          ('something-else', FailureCode.unknown, FailureCode.unknown),
        ]) {
      test(code, () {
        for (final (DatabaseCall call, FailureCode expected)
            in <(DatabaseCall, FailureCode)>[
              (DatabaseCall.ownRecords, ownRecords),
              (DatabaseCall.catalogue, catalogue),
              (DatabaseCall.needed, FailureCode.serviceUnavailable),
            ]) {
          final AppFailure failure = read(code, call);
          expect(failure.code, expected, reason: call.name);
          expect(
            failure.retryable,
            expected == FailureCode.unknown ||
                expected == FailureCode.serviceUnavailable,
            reason: call.name,
          );
        }
      });
    }
  });

  test('the detail is the subject and the code, and nothing else', () {
    expect(
      read('unavailable', DatabaseCall.needed).detail,
      'test read unavailable',
    );
    expect(
      read('Reader@example.test', DatabaseCall.needed).detail,
      'test read ?',
    );
  });
}
