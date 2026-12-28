import '../../../core/storage/json_file.dart';
import 'io_file_store.dart';

/// The titles of downloaded issues, kept beside the files so the Downloads
/// screen can name them with no network (RS NFR-OFF-001). A title is public
/// metadata (FR-MAG-002). Written when a download starts; a missing title
/// shows the issue identifier.
final class IssueTitles {
  /// Creates the store in [storage]'s folder.
  IssueTitles(IssueStorage storage)
    : _file = JsonFile<Map<String, String>>(
        directory: storage.issueDirectory,
        name: 'titles.json',
        decode: _titlesFrom,
        encode: (Map<String, String> titles) => titles,
        unopenableIsEmpty: false,
      );

  final JsonFile<Map<String, String>> _file;

  static Map<String, String> _titlesFrom(Object? json) => <String, String>{
    if (json is Map)
      for (final MapEntry<Object?, Object?> entry in json.entries)
        if ((entry.key, entry.value) case (final String id, final String title))
          id: title,
  };

  /// Every title known, by issue identifier.
  Future<Map<String, String>> load() async =>
      Map<String, String>.of(await _file.load());

  /// Keeps [title] for [issueId].
  Future<void> remember(String issueId, String title) => _file.update(
    (Map<String, String> titles) => titles[issueId] == title
        ? titles
        : <String, String>{...titles, issueId: title},
  );

  /// The title kept for [issueId], from memory: null before [load] has
  /// read the file, or when none is kept. A title kept after the load is
  /// found at once.
  String? titleOf(String issueId) => _file.value?[issueId];
}
