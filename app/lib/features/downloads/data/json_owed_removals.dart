import '../../../core/storage/json_file.dart';
import '../domain/download_ports.dart';
import 'io_file_store.dart';

/// [OwedRemovals] as a JSON file in the issue folder, so a removal that
/// failed is finished the next time the app is open. It holds reader IDs
/// only, and only until their copies are gone.
final class JsonOwedRemovals implements OwedRemovals {
  /// Creates the store in [storage]'s folder.
  JsonOwedRemovals(IssueStorage storage)
    : _file = JsonFile<Set<String>>(
        directory: storage.issueDirectory,
        name: 'removals.json',
        decode: (Object? json) => <String>{
          if (json is List) ...json.whereType<String>(),
        },
        encode: (Set<String> userIds) => userIds.toList(),
        unopenableIsEmpty: false,
      );

  final JsonFile<Set<String>> _file;

  @override
  Future<Set<String>> load() async => Set<String>.of(await _file.load());

  @override
  Future<void> add(String userId) => _file.update(
    (Set<String> owed) =>
        owed.contains(userId) ? owed : <String>{...owed, userId},
  );

  @override
  Future<void> remove(String userId) => _file.update(
    (Set<String> owed) =>
        owed.contains(userId) ? owed.difference(<String>{userId}) : owed,
  );
}
