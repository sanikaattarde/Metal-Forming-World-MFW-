import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The app's name on the device and its notification channel, by
// configuration inspection (smoke check findings of 18 December 2026,
// `CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.6). Tests run from `app/`.
// That a notification arrives on the channel is checked on a device.
void main() {
  final String manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final String strings = File('android/app/src/main/res/values/strings.xml')
      .readAsStringSync();

  group('Platform labels', () {
    test('Android names the app Metal Forming World', () {
      expect(manifest, contains('android:label="Metal Forming World"'));
    });

    test('iOS shows the same name under the icon', () {
      final String plist = File('ios/Runner/Info.plist').readAsStringSync();

      expect(
        plist,
        matches(
          RegExp(
            r'<key>CFBundleDisplayName</key>\s*<string>Metal Forming World'
            r'</string>',
          ),
        ),
      );
    });

    test('FCM uses the app channel, which MainActivity creates', () {
      expect(
        manifest,
        contains(
          'android:name="com.google.firebase.messaging.'
          'default_notification_channel_id"',
        ),
      );
      expect(
        manifest,
        contains('android:value="@string/default_notification_channel_id"'),
      );
      expect(
        strings,
        contains(
          'name="default_notification_channel_id" '
          'translatable="false">mfw_notifications<',
        ),
      );
      expect(strings, contains('name="notification_channel_name">'));

      final String activity = File(
        'android/app/src/main/kotlin/com/metalformingworld/app/'
        'MainActivity.kt',
      ).readAsStringSync();
      expect(activity, contains('R.string.default_notification_channel_id'));
      expect(activity, contains('createNotificationChannel(channel)'));
    });
  });
}
