import 'dart:convert';
import 'dart:io';

/// One value of type [T], kept as a JSON file in the app's private folder
/// and in memory.
///
/// - The file is read once. After that the value in memory answers, and a
///   change is in memory at once, before it is on the device.
/// - Writes run one after another. Each goes to `<name>.tmp`, which is then
///   renamed, so a crash leaves the old file or the new one, never half of
///   one. A failed write fails its own caller only; the next one still runs.
/// - A file whose text is not JSON counts as missing.
///
/// A [T] is never changed in place: a change is a new value.
final class JsonFile<T extends Object> {
  /// Creates the file [name] in the folder that [directory] gives.
  ///
  /// [decode] makes the value from the file's JSON, or from null when the
  /// file is missing or damaged, so it must accept anything. [encode] gives
  /// the JSON to write.
  ///
  /// [unopenableIsEmpty] says what a file means that is there and cannot be
  /// read. True counts it as missing, for values the reader can choose or
  /// the app can fetch again: the next save replaces the file. False fails
  /// [load] and [update] with the [FileSystemException], and the next call
  /// tries again. The records of downloads need that: with an empty list,
  /// the repair at start would delete every copy the reader kept.
  JsonFile({
    required this._directory,
    required this._name,
    required this._decode,
    required this._encode,
    required this._unopenableIsEmpty,
  });

  final Future<Directory> Function() _directory;
  final String _name;
  final T Function(Object? json) _decode;
  final Object? Function(T value) _encode;
  final bool _unopenableIsEmpty;

  T? _value;
  Future<T>? _reading;

  // Null until the first write, so that no future is made outside the zone
  // of the call that needs it.
  Future<void>? _writing;

  /// The value in memory, or null before the first [load] or [save].
  T? get value => _value;

  Future<File> _file() async => File('${(await _directory()).path}/$_name');

  /// The value, read from the file the first time. Calls at once share one
  /// read, so that their changes apply in the order they were made.
  Future<T> load() {
    final T? known = _value;
    return known != null ? Future<T>.value(known) : _reading ??= _read();
  }

  Future<T> _read() async {
    try {
      Object? json;
      try {
        final File file = await _file();
        if (await file.exists()) {
          json = jsonDecode(await file.readAsString());
        }
      } on FormatException {
        // A damaged file counts as missing.
      } on FileSystemException {
        if (!_unopenableIsEmpty) {
          rethrow;
        }
      }
      // A value saved while the file was read is the newer one.
      return _value ??= _decode(json);
    } finally {
      _reading = null;
    }
  }

  /// Keeps [value]: in memory at once, and on the device when this ends.
  Future<void> save(T value) {
    _value = value;
    final String text = jsonEncode(_encode(value));
    final Future<void> write = (_writing ?? Future<void>.value()).then((
      _,
    ) async {
      final File file = await _file();
      final File temporary = File('${file.path}.tmp');
      await temporary.writeAsString(text, flush: true);
      await temporary.rename(file.path);
    });
    _writing = write.catchError((Object _) {});
    return write;
  }

  /// Saves what [change] makes of the current value, so that two changes at
  /// once both count. Writes nothing when [change] returns the value it was
  /// given.
  Future<void> update(T Function(T value) change) async {
    await load();
    final T current = _value!;
    final T next = change(current);
    if (!identical(next, current)) {
      await save(next);
    }
  }
}
