import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/core/storage/json_file.dart';

void main() {
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('mfw-json-file-');
  });

  tearDown(() => folder.delete(recursive: true));

  File stored() => File('${folder.path}/numbers.json');

  JsonFile<List<int>> numbers({bool unopenableIsEmpty = false}) =>
      JsonFile<List<int>>(
        directory: () async => folder,
        name: 'numbers.json',
        decode: (Object? json) => <int>[if (json is List) ...json.cast<int>()],
        encode: (List<int> value) => value,
        unopenableIsEmpty: unopenableIsEmpty,
      );

  test('the value is null before the first read, then in memory', () async {
    await stored().writeAsString('[1]');
    final JsonFile<List<int>> file = numbers();
    expect(file.value, isNull);
    expect(await file.load(), <int>[1]);
    expect(file.value, <int>[1]);
    await stored().delete();
    expect(await file.load(), <int>[1], reason: 'the file is read once');
  });

  test('a saved value is in memory before it is on the device', () async {
    final JsonFile<List<int>> file = numbers();
    final Future<void> saving = file.save(<int>[1]);
    expect(file.value, <int>[1]);
    expect(await stored().exists(), isFalse);
    await saving;
    expect(await stored().readAsString(), '[1]');
  });

  test('changes at once all count, in order', () async {
    await stored().writeAsString('[0]');
    final JsonFile<List<int>> file = numbers();
    await Future.wait(<Future<void>>[
      for (int i = 1; i <= 20; i++)
        file.update((List<int> value) => <int>[...value, i]),
    ]);
    expect(await numbers().load(), <int>[for (int i = 0; i <= 20; i++) i]);
    expect(await File('${stored().path}.tmp').exists(), isFalse);
  });

  test('calls at once share one read of the file', () async {
    int reads = 0;
    final JsonFile<List<int>> file = JsonFile<List<int>>(
      directory: () async {
        reads += 1;
        return folder;
      },
      name: 'numbers.json',
      decode: (Object? json) => <int>[],
      encode: (List<int> value) => value,
      unopenableIsEmpty: false,
    );
    await Future.wait(<Future<Object?>>[file.load(), file.load(), file.load()]);
    expect(reads, 1);
  });

  test('a change that returns the value it was given writes nothing', () async {
    await numbers().update((List<int> value) => value);
    expect(await stored().exists(), isFalse);
  });

  test('damaged JSON counts as missing', () async {
    await stored().writeAsString('[1');
    expect(await numbers().load(), isEmpty);
  });

  group('a file that is there and cannot be opened', () {
    // Bytes that are not text make reading fail as a file error.
    setUp(() => stored().writeAsBytes(<int>[0xff]));

    test('fails, is left alone, and is read once it can be', () async {
      final JsonFile<List<int>> file = numbers();
      final Matcher fails = throwsA(isA<FileSystemException>());
      await expectLater(file.load(), fails);
      await expectLater(file.update((_) => <int>[2]), fails);
      expect(await stored().readAsBytes(), <int>[0xff]);
      await stored().writeAsString('[1]');
      expect(await file.load(), <int>[1]);
    });

    test('is empty for a store that chose so', () async {
      expect(await numbers(unopenableIsEmpty: true).load(), isEmpty);
    });
  });
}
