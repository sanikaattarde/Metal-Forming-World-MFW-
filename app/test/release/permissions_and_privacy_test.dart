import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// What the app asks of a phone and says about the reader's data, by
// configuration inspection: Android permissions and backup (AND-08), iOS
// usage descriptions (IOS-07) and the app's privacy manifest (IOS-09). The
// packages add permissions of their own when the app is built, so the merged
// manifest is read again before a release. Tests run from `app/`.
void main() {
  group('Android [AND-08]', () {
    final String manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    test('the app only removes permissions that its packages bring', () {
      final List<String> permissions = RegExp('<uses-permission[^>]*>')
          .allMatches(manifest)
          .map((RegExpMatch m) => m.group(0)!)
          .toList();

      expect(permissions, <String>[
        '<uses-permission android:name="android.permission.USE_BIOMETRIC" '
            'tools:node="remove"/>',
        '<uses-permission android:name="android.permission.USE_FINGERPRINT" '
            'tools:node="remove"/>',
      ]);
    });

    test('nothing is backed up or copied to a new phone', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );

      final String rules = File(
        'android/app/src/main/res/xml/data_extraction_rules.xml',
      ).readAsStringSync();
      expect(rules, isNot(contains('<include')));
      for (final String way in <String>['cloud-backup', 'device-transfer']) {
        final String section = RegExp(
          '<$way>(.*)</$way>',
          dotAll: true,
        ).firstMatch(rules)!.group(1)!;
        for (final String domain in <String>[
          for (final String store in <String>['', 'device_'])
            for (final String kind in <String>[
              'root',
              'file',
              'database',
              'sharedpref',
            ])
              '$store$kind',
          'external',
        ]) {
          expect(
            section,
            contains('<exclude domain="$domain" path="."/>'),
            reason: '$way, $domain',
          );
        }
      }
    });
  });

  group('iOS [IOS-07, IOS-09]', () {
    final String privacy = File('ios/Runner/PrivacyInfo.xcprivacy')
        .readAsStringSync();

    List<String> valuesOf(String prefix) =>
        RegExp('<string>$prefix(\\w+)<')
            .allMatches(privacy)
            .map((RegExpMatch m) => m.group(1)!)
            .toList();

    test('the app asks for no protected data, so it describes no use', () {
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        isNot(contains('UsageDescription')),
      );
    });

    test('the privacy manifest is part of the app', () {
      expect(
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
        contains('/* PrivacyInfo.xcprivacy in Resources */,'),
      );
    });

    test('it gives a reason for each API that needs one', () {
      expect(valuesOf('NSPrivacyAccessedAPICategory'), <String>[
        'DiskSpace',
        'FileTimestamp',
      ]);
      expect(
        RegExp(r'<string>(\w{4}\.\d)<')
            .allMatches(privacy)
            .map((RegExpMatch m) => m.group(1)),
        <String>['E174.1', 'C617.1'],
      );
      // The free space read that E174.1 covers.
      expect(
        File('ios/Runner/AppDelegate.swift').readAsStringSync(),
        contains('volumeAvailableCapacityForImportantUsageKey'),
      );
    });

    test('it names the data collected, and no tracking', () {
      expect(valuesOf('NSPrivacyCollectedDataType(?!Purpose)'), <String>[
        'Name',
        'EmailAddress',
        'UserID',
        'OtherDataTypes',
        'ProductInteraction',
        'CrashData',
      ]);
      expect(
        privacy,
        matches(RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>')),
      );
      expect(
        privacy,
        isNot(
          matches(
            RegExp(r'<key>NSPrivacyCollectedDataTypeTracking</key>\s*<true/>'),
          ),
        ),
      );
    });
  });
}
