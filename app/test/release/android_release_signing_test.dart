import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/core/config/app_config.dart';
import 'package:mfw_app/core/config/firebase_settings.dart';

// The Android bundle for Google Play (AND-04, T-12.2), by configuration
// inspection: how the build is signed, and that the build refuses exactly the
// settings a prod build cannot start without. That the bundle is signed with
// the upload key is checked by building one. Tests run from `app/`.
void main() {
  final String gradle = File('android/app/build.gradle.kts').readAsStringSync();

  // The names in `val <list> = listOf(...)`.
  List<String> keysOf(String list) {
    final String body = RegExp('val $list =\\s*listOf\\(([^)]*)\\)')
        .firstMatch(gradle)!
        .group(1)!;
    return RegExp('"([^"]+)"')
        .allMatches(body)
        .map((RegExpMatch m) => m.group(1)!)
        .toList();
  }

  final List<String> httpsKeys = keysOf('storeHttpsSettings');
  final Set<String> checkedKeys = <String>{
    ...keysOf('storeSettings'),
    ...httpsKeys,
  };

  // A prod build that starts. Synthetic values.
  final Map<String, String> complete = <String, String>{
    AppConfig.environmentKey: 'prod',
    AppConfig.wordPressSiteKey: 'https://example.com',
    AppConfig.wordPressCategoriesKey: '1,2',
    AppConfig.privacyPolicyKey: 'https://example.com/privacy',
    AppConfig.termsOfUseKey: 'https://example.com/terms',
    AppConfig.storeLinkAndroidKey: 'https://example.com/android',
    AppConfig.storeLinkIosKey: 'https://example.com/ios',
    FirebaseSettings.projectIdKey: 'example',
    FirebaseSettings.messagingSenderIdKey: '1',
    FirebaseSettings.androidApiKeyKey: 'key',
    FirebaseSettings.androidAppIdKey: '1:1:android:1',
    FirebaseSettings.iosApiKeyKey: 'key',
    FirebaseSettings.iosAppIdKey: '1:1:ios:1',
    FirebaseSettings.storageBucketKey: 'bucket',
  };

  bool starts(Map<String, String> defines) {
    try {
      final AppConfig config = AppConfig.fromDefines(
        defines,
        requireEnvironment: true,
      );
      FirebaseSettings.fromDefines(defines, config.environment);
      return true;
    } on AppConfigException {
      return false;
    }
  }

  group('Android release bundle [AND-04, T-12.2]', () {
    test('the build checks the settings the app needs, and no others', () {
      expect(starts(complete), isTrue);

      final Set<String> needed = <String>{
        for (final String key in complete.keys)
          if (!starts(<String, String>{...complete}..remove(key))) key,
      };

      expect(
        checkedKeys,
        needed.difference(<String>{AppConfig.environmentKey}),
      );
    });

    test('the build asks for HTTPS where the app does', () {
      final Set<String> httpsInApp = <String>{
        for (final String key in checkedKeys)
          if (!starts(<String, String>{...complete, key: 'http://example.com'}))
            key,
      }..remove(AppConfig.wordPressCategoriesKey);

      expect(httpsKeys.toSet(), httpsInApp);
    });

    test('the bundle needs a prod build and the upload key', () {
      expect(gradle, contains('hasTask(":app:bundleRelease")'));
      expect(gradle, contains('dartDefines["MFW_ENV"] != "prod"'));
      expect(gradle, contains('"there is no upload key"'));
    });

    test('no key or password is written in the build file', () {
      expect(
        gradle,
        isNot(matches(RegExp(r'(storePassword|keyPassword|keyAlias) = "'))),
      );
      final ProcessResult ignored = Process.runSync('git', <String>[
        'check-ignore',
        'android/key.properties',
        'android/upload-keystore.jks',
        'android/app/upload.keystore',
      ]);
      expect('${ignored.stdout}'.trim().split('\n'), hasLength(3));
    });
  });
}
