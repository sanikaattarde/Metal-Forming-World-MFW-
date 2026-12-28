import '../../../core/storage/json_file.dart';
import '../domain/download_ports.dart';
import 'io_file_store.dart';

/// [PendingDownloads] as a JSON file in the issue folder, so a download
/// stopped by closing the app resumes the next time it is open (section
/// 6.6 rule 6). A damaged file counts as empty, and the partial files it
/// named are then removed by the next download of their issue or kept until
/// one starts.
final class JsonPendingDownloads implements PendingDownloads {
  /// Creates the store in [storage]'s folder.
  JsonPendingDownloads(IssueStorage storage)
    : _file = JsonFile<List<PendingDownload>>(
        directory: storage.issueDirectory,
        name: 'pending.json',
        decode: (Object? json) => <PendingDownload>[
          if (json is List)
            for (final Object? row in json) ?_rowFrom(row),
        ],
        encode: (List<PendingDownload> rows) => <Object?>[
          for (final PendingDownload row in rows)
            <String, Object?>{
              'owner_user_id': row.ownerUserId,
              'issue_id': row.issueId,
              'mobile_data_accepted': row.mobileDataAccepted,
            },
        ],
        unopenableIsEmpty: false,
      );

  final JsonFile<List<PendingDownload>> _file;

  static PendingDownload? _rowFrom(Object? row) => switch (row) {
    {
      'owner_user_id': final String owner,
      'issue_id': final String issue,
      'mobile_data_accepted': final bool accepted,
    } =>
      PendingDownload(
        ownerUserId: owner,
        issueId: issue,
        mobileDataAccepted: accepted,
      ),
    _ => null,
  };

  @override
  Future<List<PendingDownload>> load() async =>
      List<PendingDownload>.of(await _file.load());

  @override
  Future<void> save(PendingDownload pending) => _file.update(
    (List<PendingDownload> rows) => <PendingDownload>[
      ..._without(rows, pending.ownerUserId, pending.issueId),
      pending,
    ],
  );

  @override
  Future<void> remove({required String ownerUserId, required String issueId}) =>
      _file.update((List<PendingDownload> rows) {
        final List<PendingDownload> left = _without(
          rows,
          ownerUserId,
          issueId,
        ).toList();
        return left.length == rows.length ? rows : left;
      });

  static Iterable<PendingDownload> _without(
    List<PendingDownload> rows,
    String ownerUserId,
    String issueId,
  ) => rows.where(
    (PendingDownload row) =>
        row.ownerUserId != ownerUserId || row.issueId != issueId,
  );
}
