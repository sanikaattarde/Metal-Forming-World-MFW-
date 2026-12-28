// Keeps the build computer's folder path out of the compiled app (DEF-07,
// SEC-CHK-09). A release build runs it by itself, just before Flutter compiles
// the Dart code: android/app/build.gradle.kts and ios/scripts/build_flutter.sh.
//
// Flutter generates one Dart file outside lib/, the plugin registrant in
// .dart_tool/flutter_build/, and compiles that file's address into the app,
// because the engine looks the file up by it. A file that no package holds has
// its full path as its address. This script adds a package for that folder to
// the package map, so the address is
// package:mfw_registrant/dart_plugin_registrant.dart on every computer.
//
// `flutter pub get` writes the package map again without the entry, and every
// Flutter build adds it again.
//
// Run with the app's folder:
//   dart tool/registrant_address.dart .

import 'dart:convert';
import 'dart:io';

const String registrantPackage = 'mfw_registrant';

/// [packageMap], the text of a package_config.json, with the registrant's
/// folder as a package. The same text comes back when it is there already.
String withRegistrantPackage(String packageMap) {
  final Map<String, Object?> map =
      jsonDecode(packageMap) as Map<String, Object?>;
  final List<Object?> packages = map['packages']! as List<Object?>;
  for (final Object? package in packages) {
    if ((package! as Map<String, Object?>)['name'] == registrantPackage) {
      return packageMap;
    }
  }
  // The folder is relative to .dart_tool, where the package map is.
  packages.add(<String, Object?>{
    'name': registrantPackage,
    'rootUri': 'flutter_build/',
  });
  return '${const JsonEncoder.withIndent('  ').convert(map)}\n';
}

void main(List<String> arguments) {
  final File file = File('${arguments.single}/.dart_tool/package_config.json');
  final String before = file.readAsStringSync();
  final String after = withRegistrantPackage(before);
  if (after != before) file.writeAsStringSync(after);
}
