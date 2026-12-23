import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The Xcode build phase that uploads the symbol files of an iOS build to
// Crashlytics (IOS-20, CFG-11): when it uploads, when it does nothing, and
// when it stops the build. Firebase's tool is replaced by a stand-in that
// writes down its arguments, so nothing leaves the machine. Tests run from
// `app/`.
void main() {
  const String appId = '1:000000000000:ios:0000000000000000';
  late Directory root;

  // Lays out a build as Xcode and Swift Package Manager do.
  setUp(() {
    root = Directory.systemTemp.createTempSync('mfw symbols ');
    Directory('${root.path}/app/ios').createSync(recursive: true);
    for (final String name in <String>['Runner.app', 'App.framework']) {
      Directory('${root.path}/products/$name.dSYM').createSync(recursive: true);
    }
  });

  tearDown(() => root.deleteSync(recursive: true));

  void addTool({int exitCode = 0}) {
    final File tool = File(
      '${root.path}/app/build/ios/SourcePackages/checkouts/'
      'firebase-ios-sdk/Crashlytics/upload-symbols',
    )..createSync(recursive: true);
    tool.writeAsStringSync(
      '#!/bin/sh\n'
      'printf \'%s\\n\' "\$@" > "${root.path}/arguments"\n'
      'exit $exitCode\n',
    );
    Process.runSync('chmod', <String>['+x', tool.path]);
  }

  ProcessResult run({
    Map<String, String> defines = const <String, String>{
      'MFW_ENV': 'prod',
      'FIREBASE_IOS_APP_ID': appId,
      'CFG_11_CRASH_REPORTING_ENABLED': 'true',
    },
    String configuration = 'Release',
    String platform = 'iphoneos',
  }) => Process.runSync(
    '/bin/sh',
    <String>[File('ios/scripts/upload_crash_symbols.sh').absolute.path],
    environment: <String, String>{
      'CONFIGURATION': configuration,
      'PLATFORM_NAME': platform,
      'SRCROOT': '${root.path}/app/ios',
      'BUILD_DIR': '${root.path}/DerivedData/Build/Products',
      'DWARF_DSYM_FOLDER_PATH': '${root.path}/products',
      'DWARF_DSYM_FILE_NAME': 'Runner.app.dSYM',
      'DART_DEFINES': defines.entries
          .map(
            (MapEntry<String, String> e) =>
                base64.encode(utf8.encode('${e.key}=${e.value}')),
          )
          .join(','),
    },
  );

  List<String>? sent() {
    final File arguments = File('${root.path}/arguments');
    return arguments.existsSync() ? arguments.readAsLinesSync() : null;
  }

  group('Crash symbol upload [IOS-20, CFG-11]', () {
    test('a build that reports crashes uploads every symbol file', () {
      addTool();

      final ProcessResult result = run();

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(sent(), <String>[
        '--app-id',
        appId,
        '--platform',
        'ios',
        '--',
        '${root.path}/products/App.framework.dSYM',
        '${root.path}/products/Runner.app.dSYM',
      ]);
    });

    test('nothing is uploaded when crash reporting is off', () {
      addTool();

      for (final Map<String, String> defines in <Map<String, String>>[
        <String, String>{},
        <String, String>{'FIREBASE_IOS_APP_ID': appId},
        <String, String>{
          'FIREBASE_IOS_APP_ID': appId,
          'CFG_11_CRASH_REPORTING_ENABLED': 'replace-me',
        },
      ]) {
        expect(run(defines: defines).exitCode, 0);
      }

      expect(sent(), isNull);
    });

    test('nothing is uploaded for a debug or simulator build', () {
      addTool();

      expect(run(configuration: 'Debug').exitCode, 0);
      expect(run(platform: 'iphonesimulator').exitCode, 0);

      expect(sent(), isNull);
    });

    test('a local build without a Firebase app uploads nothing', () {
      addTool();

      final ProcessResult result = run(
        defines: <String, String>{'CFG_11_CRASH_REPORTING_ENABLED': 'true'},
      );

      expect(result.exitCode, 0);
      expect(sent(), isNull);
    });

    test('a missing app ID stops any other build', () {
      addTool();

      final ProcessResult result = run(
        defines: <String, String>{
          'MFW_ENV': 'prod',
          'FIREBASE_IOS_APP_ID': 'replace-me',
          'CFG_11_CRASH_REPORTING_ENABLED': 'true',
        },
      );

      expect(result.exitCode, 1);
      expect(result.stderr, startsWith('error: '));
      expect(sent(), isNull);
    });

    test('a missing symbol file stops the build', () {
      addTool();
      Directory('${root.path}/products/Runner.app.dSYM').deleteSync();

      expect(run().exitCode, 1);
      expect(sent(), isNull);
    });

    test('a missing or failing tool stops the build', () {
      expect(run().exitCode, 1);

      addTool(exitCode: 3);
      final ProcessResult result = run();

      expect(result.exitCode, 1);
      expect(result.stderr, contains('error: '));
    });

    test('the Runner target runs it as its last build phase', () {
      final String project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();

      expect(
        project,
        contains(r'/bin/sh \"$SRCROOT/scripts/upload_crash_symbols.sh\"'),
      );
      expect(
        project,
        matches(
          RegExp(r'/\* Upload Crash Symbols \*/,\n\t+\);\n\t+buildRules'),
        ),
      );
    });
  });
}
