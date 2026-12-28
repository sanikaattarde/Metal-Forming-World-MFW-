import 'dart:io';

import 'package:mfw_app/contracts/contracts.dart';

import '../../../core/storage/json_file.dart';
import '../domain/reader_preferences.dart';

/// [ReaderPreferences] as a JSON file in the app's private folder. A file
/// that cannot be read gives the default mode.
final class JsonReaderPreferences implements ReaderPreferences {
  /// Creates the store in the folder that [directory] gives.
  JsonReaderPreferences(Future<Directory> Function() directory)
    : _file = JsonFile<ReaderMode>(
        directory: directory,
        name: 'reader_preferences.json',
        decode: (Object? json) => switch (json) {
          {'mode': 'swipe'} => ReaderMode.swipe,
          {'mode': 'page_turn'} => ReaderMode.pageTurn,
          _ => ReaderPreferences.defaultMode,
        },
        encode: (ReaderMode mode) => <String, String>{
          'mode': switch (mode) {
            ReaderMode.swipe => 'swipe',
            ReaderMode.pageTurn => 'page_turn',
          },
        },
        unopenableIsEmpty: true,
      );

  final JsonFile<ReaderMode> _file;

  @override
  Future<ReaderMode> mode() => _file.load();

  @override
  Future<void> setMode(ReaderMode mode) => _file.save(mode);
}
