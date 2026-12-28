import 'dart:async';
import 'dart:math';

import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/downloads/downloads.dart';

/// A synthetic hash for tests: 32-bit FNV-1a in hex. It stands in for the
/// real algorithm, which waits for a package approval.
String fakeHash(List<int> bytes) {
  int hash = 0x811c9dc5;
  for (final int byte in bytes) {
    hash ^= byte & 0xff;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return 'fnv1a32-${hash.toRadixString(16).padLeft(8, '0')}';
}

/// HashVerifier over [fakeHash].
final class FakeHashVerifier implements HashVerifier {
  /// Creates the verifier.
  const FakeHashVerifier();

  @override
  Future<String> hashOf(Stream<List<int>> bytes) async {
    final List<int> all = <int>[];
    await for (final List<int> chunk in bytes) {
      all.addAll(chunk);
    }
    return fakeHash(all);
  }
}

/// In-memory FileStore with a fixed capacity, for FX-NET-06.
final class FakeFileStore implements FileStore {
  /// Creates a store of [capacityBytes].
  FakeFileStore({this.capacityBytes = 1000000});

  /// Total space; free space is this minus what is held.
  int capacityBytes;

  /// Partial files by name.
  final Map<String, List<int>> partials = <String, List<int>>{};

  /// Complete files by path.
  final Map<String, List<int>> files = <String, List<int>>{};

  static const String _folder = '/fake-app-private/downloads';

  /// Bytes held in partial and complete files.
  int get usedBytes => <List<int>>[
    ...partials.values,
    ...files.values,
  ].fold<int>(0, (int sum, List<int> bytes) => sum + bytes.length);

  @override
  Future<int> freeBytes() async => capacityBytes - usedBytes;

  @override
  Future<int> partialLength(String name) async => partials[name]?.length ?? 0;

  @override
  Future<Result<void>> appendPartial(String name, List<int> chunk) async {
    if (usedBytes + chunk.length > capacityBytes) {
      return const Err<void>(AppFailure(FailureCode.insufficientStorage));
    }
    (partials[name] ??= <int>[]).addAll(chunk);
    return const Ok<void>(null);
  }

  @override
  Stream<List<int>> readPartial(String name) =>
      Stream<List<int>>.value(List<int>.of(partials[name] ?? const <int>[]));

  @override
  Future<void> deletePartial(String name) async => partials.remove(name);

  @override
  Future<List<String>> partialFiles() async => partials.keys.toList();

  @override
  Future<Result<String>> promotePartial(
    String partialName,
    String fileName,
  ) async {
    final List<int>? bytes = partials.remove(partialName);
    if (bytes == null) {
      return const Err<String>(AppFailure(FailureCode.notFound));
    }
    final String path = '$_folder/$fileName';
    files[path] = bytes;
    return Ok<String>(path);
  }

  @override
  Future<int?> fileLength(String path) async => files[path]?.length;

  /// Complete files that cannot be deleted for now.
  final Set<String> locked = <String>{};

  @override
  Future<void> deleteFile(String path) async {
    if (locked.contains(path)) {
      throw Exception('synthetic delete failure');
    }
    files.remove(path);
  }

  /// How many more calls of [completeFiles] fail, to test the repair.
  int completeFilesFailures = 0;

  @override
  Future<List<String>> completeFiles() async {
    if (completeFilesFailures > 0) {
      completeFilesFailures--;
      throw Exception('synthetic file store failure');
    }
    return files.keys.toList();
  }
}

/// Fake transport over in-memory files, with the FX-NET-07 fault.
final class FakeFileTransport implements FileTransport {
  /// Creates the transport over [contents], by issue ID.
  FakeFileTransport(
    this.contents, {
    this.chunkBytes = 100,
    this.chunkDelay = Duration.zero,
  });

  /// File bytes by issue ID.
  final Map<String, List<int>> contents;

  /// Bytes per chunk.
  int chunkBytes;

  /// Pause before each chunk, so a test or a preview can see progress.
  Duration chunkDelay;

  /// FX-NET-07: the connection resets once this many bytes have been sent.
  /// Fires once, so a retry succeeds.
  int? resetAfterBytes;

  /// Flips one byte in the middle, so the hash does not match.
  bool corruptOneByte = false;

  /// Ends the transfer this many bytes early, so the size does not match.
  int? stopShortBy;

  /// When set, a fetch waits for it before sending anything.
  Completer<void>? gate;

  /// How many fetches started.
  int fetches = 0;

  /// The byte offset each fetch started from, in order.
  final List<int> offsets = <int>[];

  /// How many fetches [resetAfterBytes] breaks before it stops firing.
  int resetCount = 1;

  /// Called at the moment of each reset, as when the network drops with it.
  void Function()? onReset;

  /// Failures the next fetches return at once, before any byte, in order:
  /// an expired link (`forbidden`), a range the server ignored
  /// (`invalidResponse`).
  final List<AppFailure> failNext = <AppFailure>[];

  @override
  Future<Result<void>> fetch(
    IssueFileGrant grant, {
    required int offset,
    required Future<Result<void>> Function(List<int> chunk) onChunk,
  }) async {
    fetches++;
    offsets.add(offset);
    if (failNext.isNotEmpty) {
      return Err<void>(failNext.removeAt(0));
    }
    await gate?.future;
    final List<int>? source = contents[grant.issueId];
    if (source == null) {
      return const Err<void>(AppFailure(FailureCode.notFound));
    }
    List<int> bytes = List<int>.of(source);
    if (corruptOneByte) {
      bytes[bytes.length ~/ 2] ^= 0xff;
    }
    final int? short = stopShortBy;
    if (short != null) {
      bytes = bytes.sublist(0, bytes.length - short);
    }
    for (int start = offset; start < bytes.length; start += chunkBytes) {
      final int? reset = resetAfterBytes;
      if (reset != null && start >= reset) {
        onReset?.call();
        resetCount--;
        if (resetCount <= 0) {
          resetAfterBytes = null;
        }
        return const Err<void>(
          AppFailure(FailureCode.network, retryable: true),
        );
      }
      if (chunkDelay > Duration.zero) {
        await Future<void>.delayed(chunkDelay);
      }
      final Result<void> written = await onChunk(
        bytes.sublist(start, min(start + chunkBytes, bytes.length)),
      );
      if (written is Err<void>) {
        return written;
      }
    }
    return const Ok<void>(null);
  }
}

/// In-memory DownloadRegistry. Survives a new manager, as the real table
/// survives a restart.
final class FakeDownloadRegistry implements DownloadRegistry {
  /// Rows by owner and issue.
  final Map<(String, String), DownloadedIssue> rows =
      <(String, String), DownloadedIssue>{};

  /// How many more calls of [load] fail, to test a failed start.
  int loadFailures = 0;

  @override
  Future<List<DownloadedIssue>> load() async {
    if (loadFailures > 0) {
      loadFailures--;
      throw Exception('synthetic registry failure');
    }
    return rows.values.toList();
  }

  @override
  Future<void> save(DownloadedIssue copy) async =>
      rows[(copy.ownerUserId, copy.issueId)] = copy;

  @override
  Future<void> remove({
    required String ownerUserId,
    required String issueId,
  }) async => rows.remove((ownerUserId, issueId));
}

/// In-memory OwedRemovals that can fail to write.
final class FakeOwedRemovals implements OwedRemovals {
  final MemoryOwedRemovals _inner = MemoryOwedRemovals();

  /// While true, nothing can be written.
  bool failing = false;

  void _check() {
    if (failing) {
      throw Exception('synthetic removals failure');
    }
  }

  @override
  Future<Set<String>> load() => _inner.load();

  @override
  Future<void> add(String userId) async {
    _check();
    await _inner.add(userId);
  }

  @override
  Future<void> remove(String userId) async {
    _check();
    await _inner.remove(userId);
  }
}
