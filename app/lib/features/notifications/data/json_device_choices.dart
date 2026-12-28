import 'dart:io';

import '../../../core/storage/json_file.dart';
import '../domain/device_choices.dart';

/// [DeviceChoices] as a JSON file in the app's private folder, next to the
/// download records. A file that cannot be read counts as empty: the
/// explanation shows again, and a visitor chooses again.
final class JsonDeviceChoices implements DeviceChoices {
  /// Creates the store in the folder that [directory] gives.
  JsonDeviceChoices(Future<Directory> Function() directory)
    : _file = JsonFile<DeviceChoicesRecord>(
        directory: directory,
        name: 'notification_choices.json',
        decode: _recordFrom,
        encode: _jsonOf,
        unopenableIsEmpty: true,
      );

  final JsonFile<DeviceChoicesRecord> _file;

  @override
  Future<DeviceChoicesRecord> load() => _file.load();

  @override
  Future<void> save(DeviceChoicesRecord record) => _file.save(record);

  static DeviceChoicesRecord _recordFrom(Object? json) => json is Map
      ? DeviceChoicesRecord(
          explained: json['explained'] == true,
          visitorCategories: _texts(json['visitor_categories']),
          subscribedTopics: _texts(json['subscribed_topics']),
          held: _held(json['held']),
        )
      : const DeviceChoicesRecord();

  static Map<String, Object> _jsonOf(DeviceChoicesRecord record) {
    final HeldChoices? held = record.held;
    return <String, Object>{
      'explained': record.explained,
      'visitor_categories': (record.visitorCategories.toList()..sort()),
      'subscribed_topics': (record.subscribedTopics.toList()..sort()),
      if (held != null)
        'held': <String, Object>{
          'user_id': held.userId,
          'categories': (held.categories.toList()..sort()),
        },
    };
  }

  static Set<String> _texts(Object? value) => value is List
      ? <String>{
          for (final Object? item in value) ?(item is String ? item : null),
        }
      : <String>{};

  static HeldChoices? _held(Object? value) {
    final Object? userId = value is Map ? value['user_id'] : null;
    return value is Map && userId is String && userId.isNotEmpty
        ? HeldChoices(userId: userId, categories: _texts(value['categories']))
        : null;
  }
}
