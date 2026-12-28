/// What this device keeps about notifications: whether the reader has seen
/// the explanation (SCR-A-20), a visitor's chosen categories, which the
/// backend never stores (GS-Q46, OQ-09), the choices of a signed-in reader
/// whose account cannot hold them yet, and the topics this device is
/// subscribed to, so that a change ends the old ones (FR-NOTIF-003).
final class DeviceChoicesRecord {
  /// Creates the record.
  const DeviceChoicesRecord({
    this.explained = false,
    this.visitorCategories = const <String>{},
    this.subscribedTopics = const <String>{},
    this.held,
  });

  /// Whether the explanation was shown and answered.
  final bool explained;

  /// A visitor's chosen categories.
  final Set<String> visitorCategories;

  /// The topics this device is subscribed to.
  final Set<String> subscribedTopics;

  /// Choices waiting for the account of the reader they belong to, or null.
  final HeldChoices? held;

  /// This record with [held] in place of its own.
  DeviceChoicesRecord withHeld(HeldChoices? held) => DeviceChoicesRecord(
    explained: explained,
    visitorCategories: visitorCategories,
    subscribedTopics: subscribedTopics,
    held: held,
  );

  /// A copy with the given parts changed.
  DeviceChoicesRecord copyWith({
    bool? explained,
    Set<String>? visitorCategories,
    Set<String>? subscribedTopics,
  }) => DeviceChoicesRecord(
    explained: explained ?? this.explained,
    visitorCategories: visitorCategories ?? this.visitorCategories,
    subscribedTopics: subscribedTopics ?? this.subscribedTopics,
    held: held,
  );
}

/// The categories that the signed-in reader [userId] chose before the
/// account could hold them. Never logged (CODING_STANDARDS section 6.2).
final class HeldChoices {
  /// Creates the choices.
  const HeldChoices({required this.userId, required this.categories});

  /// The reader they belong to.
  final String userId;

  /// The chosen categories.
  final Set<String> categories;
}

/// The device's [DeviceChoicesRecord]. A JSON file in the app, a fake in
/// tests. A record that cannot be read counts as empty.
abstract interface class DeviceChoices {
  /// The record now.
  Future<DeviceChoicesRecord> load();

  /// Replaces the record.
  Future<void> save(DeviceChoicesRecord record);
}
