import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/registrant_address.dart';

// The compiled app holds no folder path of the computer that built it (DEF-07,
// SEC-CHK-09): the package entry that gives Flutter's generated file a neutral
// address, that release builds add it, and the check on an App Store archive.
// The check on the Android bundle is tried by building one. Tests run from
// `app/`.
void main() {
  group('The address of the plugin registrant [DEF-07]', () {
    const String packageMap =
        '{"configVersion":2,"packages":['
        '{"name":"mfw_app","rootUri":"../","packageUri":"lib/"}],'
        '"generator":"pub"}';

    test('its folder becomes a package, and the rest stays', () {
      final Map<String, Object?> map =
          jsonDecode(withRegistrantPackage(packageMap)) as Map<String, Object?>;

      expect(map['generator'], 'pub');
      expect(map['packages'], <Object?>[
        <String, Object?>{
          'name': 'mfw_app',
          'rootUri': '../',
          'packageUri': 'lib/',
        },
        <String, Object?>{
          'name': registrantPackage,
          'rootUri': 'flutter_build/',
        },
      ]);
    });

    test('a second run changes nothing', () {
      final String once = withRegistrantPackage(packageMap);

      expect(withRegistrantPackage(once), once);
    });

    test('the Android release build adds it before it compiles', () {
      final String gradle = File('android/app/build.gradle.kts')
          .readAsStringSync();

      expect(gradle, contains('it.name == "compileFlutterBuildRelease"'));
      expect(gradle, contains('"tool/registrant_address.dart"'));
    });

    test('the Android bundle lists no resource paths, and is checked', () {
      final String gradle = File('android/app/build.gradle.kts')
          .readAsStringSync();

      expect(gradle, contains('.add("--exclude-sources")'));
      expect(gradle, contains('it.name == "bundleRelease"'));
      expect(gradle, contains('System.getProperty("user.home")'));
    });

    test('the iOS build adds it before it compiles, except in debug', () {
      final String project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      expect(project, contains(r'$SRCROOT/scripts/build_flutter.sh'));
      expect(project, isNot(contains(r'xcode_backend.sh\" build')));

      // A Flutter SDK of stand-ins that print what they are asked to do.
      final Directory root = Directory.systemTemp.createTempSync('mfw paths ');
      addTearDown(() => root.deleteSync(recursive: true));
      final File dart = File('${root.path}/bin/cache/dart-sdk/bin/dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('#!/bin/sh\necho "dart \$1"\n');
      Process.runSync('chmod', <String>['+x', dart.path]);
      File('${root.path}/packages/flutter_tools/bin/xcode_backend.sh')
        ..createSync(recursive: true)
        ..writeAsStringSync('echo "flutter \$1"\n');

      List<String> steps(String configuration) {
        final ProcessResult result = Process.runSync(
          '/bin/sh',
          <String>['ios/scripts/build_flutter.sh'],
          environment: <String, String>{
            'CONFIGURATION': configuration,
            'FLUTTER_ROOT': root.path,
            'SRCROOT': '/app/ios',
          },
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        return LineSplitter.split('${result.stdout}').toList();
      }

      const String address = 'dart /app/ios/../tool/registrant_address.dart';
      expect(steps('Release'), <String>[address, 'flutter build']);
      expect(steps('Profile'), <String>[address, 'flutter build']);
      expect(steps('Debug'), <String>['flutter build']);
    });
  });

  group('An App Store archive with a home folder in it [DEF-07]', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('mfw archive '));
    tearDown(() => root.deleteSync(recursive: true));

    ProcessResult check(
      String binary, {
      String action = 'install',
      String environment = 'prod',
    }) {
      File('${root.path}/Runner.app/Frameworks/App.framework/App')
        ..createSync(recursive: true)
        ..writeAsBytesSync(<int>[0, 255, 0, ...utf8.encode(binary), 0]);
      return Process.runSync(
        '/bin/sh',
        <String>['ios/scripts/check_build_paths.sh'],
        environment: <String, String>{
          'ACTION': action,
          'HOME': '/home/example',
          'TARGET_BUILD_DIR': root.path,
          'WRAPPER_NAME': 'Runner.app',
          'DART_DEFINES': base64.encode(utf8.encode('MFW_ENV=$environment')),
        },
      );
    }

    test('is refused, and the file is named', () {
      final ProcessResult result = check('file:///home/example/mfw/a.dart');

      expect(result.exitCode, 1);
      expect(result.stderr, contains('Frameworks/App.framework/App'));
    });

    test('is accepted once the path is gone', () {
      expect(check('package:mfw_registrant/a.dart').exitCode, 0);
    });

    test('is checked only as an archive of the prod environment', () {
      const String path = 'file:///home/example/mfw/a.dart';

      expect(check(path, action: 'build').exitCode, 0);
      expect(check(path, environment: 'test').exitCode, 0);
    });

    test('is a build phase of the app', () {
      expect(
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
        contains(r'$SRCROOT/scripts/check_build_paths.sh'),
      );
    });
  });
}
