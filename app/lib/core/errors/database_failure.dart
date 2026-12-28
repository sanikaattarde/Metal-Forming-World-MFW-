import '../../contracts/result.dart';

/// What a call to the database was for. It decides what a refusal means.
enum DatabaseCall {
  /// The reader's own records, read or changed because the reader asked: a
  /// refusal is about the reader or the request.
  ownRecords,

  /// The published catalogue. The rules refuse a hidden issue and a missing
  /// one alike, so a refusal is `notFound`, never `forbidden`.
  catalogue,

  /// Records the app needs before it can go on, such as the profile and the
  /// news controls. The reader did nothing that can be refused, so whatever
  /// is not the connection is the service, and can be tried again.
  needed,
}

/// Turns the database's error [code], such as `unavailable`, into an
/// [AppFailure] (MOD-02). `failureFromBackend` does the same for the
/// callable operations.
///
/// The code is the text the database gives, so this file needs no SDK: the
/// data layer reads it from the SDK's exception (`CODING_STANDARDS.md`
/// section 3).
///
/// - `unavailable` is [FailureCode.network] for every [call]: the database
///   gives it when the device is offline.
/// - `deadline-exceeded` is [FailureCode.timeout], and a fault of the
///   service is [FailureCode.serviceUnavailable].
/// - The rest depends on [call].
/// - The code decides whether the call can be tried again: a refusal
///   cannot, everything else can.
///
/// [AppFailure.detail] holds [subject], a fixed name for what was read, and
/// the code, so it carries no personal data. A code that is not a lower-case
/// identifier is written as `?`.
AppFailure failureFromDatabase(
  String code, {
  required DatabaseCall call,
  required String subject,
}) {
  final FailureCode failure = switch ((code, call)) {
    ('unavailable', _) => FailureCode.network,
    ('deadline-exceeded', _) => FailureCode.timeout,
    ('resource-exhausted' || 'internal' || 'aborted', _) ||
    (_, DatabaseCall.needed) => FailureCode.serviceUnavailable,
    ('not-found', _) ||
    ('permission-denied', DatabaseCall.catalogue) => FailureCode.notFound,
    ('permission-denied', DatabaseCall.ownRecords) => FailureCode.forbidden,
    ('unauthenticated', DatabaseCall.ownRecords) => FailureCode.unauthenticated,
    ('invalid-argument', DatabaseCall.ownRecords) => FailureCode.invalidInput,
    _ => FailureCode.unknown,
  };
  return AppFailure(
    failure,
    retryable: switch (failure) {
      FailureCode.network ||
      FailureCode.timeout ||
      FailureCode.serviceUnavailable ||
      FailureCode.unknown => true,
      _ => false,
    },
    detail: '$subject ${_identifier.hasMatch(code) ? code : '?'}',
  );
}

final RegExp _identifier = RegExp(r'^[a-z][a-z0-9-]{0,63}$');
