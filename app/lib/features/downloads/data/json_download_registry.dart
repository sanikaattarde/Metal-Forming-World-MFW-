import 'dart:io';

import 'package:mfw_app/contracts/contracts.dart';

import '../../../core/storage/json_file.dart';
import '../domain/download_ports.dart';
import 'io_file_store.dart';

/// The [DownloadRegistry] as a JSON file in the issue folder (RS DATA-013;
/// `DATABASE_AND_DATA_MODEL.md` section 7.1). Nothing in it is sent to the
/// server.
///
/// Rows keep the file's name, not its full path, because iOS may move the
/// app's folders when the app is updated; the path is rebuilt on load. A
/// damaged registry counts as empty, and the repair at start then removes
/// the files it no longer lists (`PDF_READER_AND_OFFLINE_DESIGN.md` section
/// 4.4). One that cannot be opened is a failure, so that a passing fault
/// does not cost the reader their copies.
final class JsonDownloadRegistry implements DownloadRegistry {
  /// Creates the registry in [storage]'s folder.
  JsonDownloadRegistry(this._storage);

  final IssueStorage _storage;

  // The folder the rows' paths are in, known before the file is read.
  late Directory _folder;

  late final JsonFile<List<DownloadedIssue>> _file =
      JsonFile<List<DownloadedIssue>>(
        directory: () async => _folder = await _storage.issueDirectory(),
        name: 'registry.json',
        decode: (Object? json) => <DownloadedIssue>[
          if (json case {'rows': final List<Object?> rows})
            for (final Object? row in rows) ?_rowFrom(row, _folder),
        ],
        encode: (List<DownloadedIssue> rows) => <String, Object?>{
          'version': 1,
          'rows': <Object?>[
            for (final DownloadedIssue row in rows) _rowTo(row),
          ],
        },
        unopenableIsEmpty: false,
      );

  @override
  Future<List<DownloadedIssue>> load() async =>
      List<DownloadedIssue>.of(await _file.load());

  @override
  Future<void> save(DownloadedIssue copy) => _file.update(
    (List<DownloadedIssue> rows) => <DownloadedIssue>[
      ..._without(rows, copy.ownerUserId, copy.issueId),
      copy,
    ],
  );

  @override
  Future<void> remove({required String ownerUserId, required String issueId}) =>
      _file.update(
        (List<DownloadedIssue> rows) =>
            _without(rows, ownerUserId, issueId).toList(),
      );

  static Iterable<DownloadedIssue> _without(
    List<DownloadedIssue> rows,
    String ownerUserId,
    String issueId,
  ) => rows.where(
    (DownloadedIssue row) =>
        row.ownerUserId != ownerUserId || row.issueId != issueId,
  );

  static Map<String, Object?> _rowTo(DownloadedIssue row) => <String, Object?>{
    'issue_id': row.issueId,
    'owner_user_id': row.ownerUserId,
    'file_revision': row.fileRevision,
    'file_name': row.localFile.path.substring(
      row.localFile.path.lastIndexOf('/') + 1,
    ),
    'size_bytes': row.sizeBytes,
    'downloaded_at': row.downloadedAt.toUtc().toIso8601String(),
    'content_hash': row.contentHash,
  };

  static DownloadedIssue? _rowFrom(Object? row, Directory directory) {
    if (row is! Map) {
      return null;
    }
    final Object? issueId = row['issue_id'];
    final Object? owner = row['owner_user_id'];
    final Object? revision = row['file_revision'];
    final Object? name = row['file_name'];
    final Object? size = row['size_bytes'];
    final Object? at = row['downloaded_at'];
    final Object? hash = row['content_hash'];
    final DateTime? downloadedAt = at is String ? DateTime.tryParse(at) : null;
    if (issueId is! String ||
        owner is! String ||
        revision is! int ||
        name is! String ||
        name.contains('/') ||
        size is! int ||
        downloadedAt == null ||
        hash is! String) {
      return null;
    }
    return DownloadedIssue(
      issueId: issueId,
      ownerUserId: owner,
      fileRevision: revision,
      localFile: LocalIssueFile(
        issueId: issueId,
        fileRevision: revision,
        path: '${directory.path}/$name',
      ),
      sizeBytes: size,
      downloadedAt: downloadedAt.toUtc(),
      contentHash: hash,
    );
  }
}
