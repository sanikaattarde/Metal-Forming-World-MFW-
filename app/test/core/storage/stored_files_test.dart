// The JSON files the app keeps on a phone: each store reads and writes the
// text below, character for character, so files written by earlier versions
// still load; and quick changes to one file do not disturb each other.
// Synthetic values only (DEC-024).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/downloads/downloads.dart';
import 'package:mfw_app/features/news/news.dart';
import 'package:mfw_app/features/notifications/notifications.dart';
import 'package:mfw_app/features/reader/reader.dart';

final class _Storage implements IssueStorage {
  _Storage(this.directory);

  final Directory directory;

  @override
  Future<Directory> issueDirectory() async => directory;

  @override
  Future<int> freeBytes(Directory directory) async => 0;
}

void main() {
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('mfw-stored-');
  });

  tearDown(() => folder.delete(recursive: true));

  File file(String name) => File('${folder.path}/$name');

  DownloadedIssue copy(String issue) => DownloadedIssue(
    issueId: issue,
    ownerUserId: 'reader-a',
    fileRevision: 2,
    localFile: LocalIssueFile(
      issueId: issue,
      fileRevision: 2,
      path: '${folder.path}/issue-$issue-r2.pdf',
    ),
    sizeBytes: 10,
    downloadedAt: DateTime.utc(2026, 11, 10, 9),
    contentHash: 'abc',
  );

  PendingDownload pending(String issue) => PendingDownload(
    ownerUserId: 'reader-a',
    issueId: issue,
    mobileDataAccepted: true,
  );

  group('a file from an earlier version loads, and is written the same', () {
    test('registry.json', () async {
      const String stored =
          '{"version":1,"rows":[{"issue_id":"a","owner_user_id":"reader-a",'
          '"file_revision":2,"file_name":"issue-a-r2.pdf","size_bytes":10,'
          '"downloaded_at":"2026-11-10T09:00:00.000Z","content_hash":"abc"}]}';
      await file('registry.json').writeAsString(stored);
      final JsonDownloadRegistry registry = JsonDownloadRegistry(
        _Storage(folder),
      );
      final DownloadedIssue row = (await registry.load()).single;
      expect(row.issueId, 'a');
      expect(row.localFile.path, '${folder.path}/issue-a-r2.pdf');
      expect(row.downloadedAt, DateTime.utc(2026, 11, 10, 9));
      await file('registry.json').delete();
      await registry.save(row);
      expect(await file('registry.json').readAsString(), stored);
    });

    test('pending.json', () async {
      const String stored =
          '[{"owner_user_id":"reader-a","issue_id":"a",'
          '"mobile_data_accepted":true}]';
      await file('pending.json').writeAsString(stored);
      final JsonPendingDownloads store = JsonPendingDownloads(_Storage(folder));
      final PendingDownload row = (await store.load()).single;
      expect(row.issueId, 'a');
      expect(row.mobileDataAccepted, isTrue);
      await file('pending.json').delete();
      await store.save(row);
      expect(await file('pending.json').readAsString(), stored);
    });

    test('removals.json', () async {
      const String stored = '["reader-a"]';
      await file('removals.json').writeAsString(stored);
      final JsonOwedRemovals store = JsonOwedRemovals(_Storage(folder));
      expect(await store.load(), <String>{'reader-a'});
      await store.remove('reader-a');
      expect(await file('removals.json').readAsString(), '[]');
      await store.add('reader-a');
      expect(await file('removals.json').readAsString(), stored);
    });

    test('titles.json', () async {
      await file('titles.json').writeAsString('{"a":"Title A"}');
      final IssueTitles titles = IssueTitles(_Storage(folder));
      expect(await titles.load(), <String, String>{'a': 'Title A'});
      await titles.remember('b', 'Title B');
      expect(
        await file('titles.json').readAsString(),
        '{"a":"Title A","b":"Title B"}',
      );
    });

    test('news_cache.json', () async {
      const String post =
          '{"id":"9001","title":"T","content":"<p>x</p>",'
          '"published_at":"2026-03-21T09:30:00.000Z","categories":["7"],'
          '"link":"https://news.example.test/1/","breaking":true,'
          '"image":null}';
      const String stored =
          '{"recent":[$post],"saved":[],"lists":{"all":[$post]}}';
      await file('news_cache.json').writeAsString(stored);
      final JsonNewsCache cache = JsonNewsCache(() async => folder);
      final NewsCacheRecord record = await cache.load();
      expect(record.recent.single.postId, '9001');
      expect(record.lists['all']!.single.isBreaking, isTrue);
      await file('news_cache.json').delete();
      await cache.save(record);
      expect(await file('news_cache.json').readAsString(), stored);
    });

    test('notification_choices.json', () async {
      const String stored =
          '{"explained":true,"visitor_categories":["a"],'
          '"subscribed_topics":["a","b"],'
          '"held":{"user_id":"reader-a","categories":["b"]}}';
      await file('notification_choices.json').writeAsString(stored);
      final JsonDeviceChoices choices = JsonDeviceChoices(() async => folder);
      final DeviceChoicesRecord record = await choices.load();
      expect(record.explained, isTrue);
      expect(record.subscribedTopics, <String>{'a', 'b'});
      expect(record.held?.userId, 'reader-a');
      await file('notification_choices.json').delete();
      await choices.save(record);
      expect(await file('notification_choices.json').readAsString(), stored);
    });

    test('reader_preferences.json', () async {
      const String stored = '{"mode":"swipe"}';
      await file('reader_preferences.json').writeAsString(stored);
      final JsonReaderPreferences store = JsonReaderPreferences(
        () async => folder,
      );
      expect(await store.mode(), ReaderMode.swipe);
      await file('reader_preferences.json').delete();
      await store.setMode(ReaderMode.swipe);
      expect(await file('reader_preferences.json').readAsString(), stored);
    });
  });

  group('two changes at once', () {
    test('the reader mode chosen last is kept', () async {
      final JsonReaderPreferences store = JsonReaderPreferences(
        () async => folder,
      );
      await Future.wait(<Future<void>>[
        store.setMode(ReaderMode.swipe),
        store.setMode(ReaderMode.pageTurn),
        store.setMode(ReaderMode.swipe),
      ]);
      expect(
        await JsonReaderPreferences(() async => folder).mode(),
        ReaderMode.swipe,
      );
      expect(await file('reader_preferences.json.tmp').exists(), isFalse);
    });

    test('a mode chosen while the file is read is not undone', () async {
      await file('reader_preferences.json').writeAsString('{"mode":"swipe"}');
      final JsonReaderPreferences store = JsonReaderPreferences(
        () async => folder,
      );
      final Future<ReaderMode> reading = store.mode();
      await store.setMode(ReaderMode.pageTurn);
      await reading;
      expect(await store.mode(), ReaderMode.pageTurn);
    });

    test('both copies are in the registry', () async {
      final JsonDownloadRegistry registry = JsonDownloadRegistry(
        _Storage(folder),
      );
      await Future.wait(<Future<void>>[
        registry.save(copy('a')),
        registry.save(copy('b')),
      ]);
      expect(await registry.load(), hasLength(2));
      expect(await JsonDownloadRegistry(_Storage(folder)).load(), hasLength(2));
    });

    test('both pending downloads are kept', () async {
      final JsonPendingDownloads store = JsonPendingDownloads(_Storage(folder));
      await Future.wait(<Future<void>>[
        store.save(pending('a')),
        store.save(pending('b')),
      ]);
      expect(await JsonPendingDownloads(_Storage(folder)).load(), hasLength(2));
    });

    test('both titles are kept', () async {
      final IssueTitles titles = IssueTitles(_Storage(folder));
      await Future.wait(<Future<void>>[
        titles.remember('a', 'Title A'),
        titles.remember('b', 'Title B'),
      ]);
      expect(await IssueTitles(_Storage(folder)).load(), <String, String>{
        'a': 'Title A',
        'b': 'Title B',
      });
    });
  });

  group('a file that cannot be opened', () {
    // Bytes that are not text: the file is there and reading it fails.
    Future<void> spoil(String name) =>
        file(name).writeAsBytes(<int>[0xff, 0xfe, 0xff]);

    test('fails the download stores, and is left as it is', () async {
      for (final String name in <String>[
        'registry.json',
        'pending.json',
        'removals.json',
        'titles.json',
      ]) {
        await spoil(name);
      }
      final Matcher fails = throwsA(isA<FileSystemException>());
      final JsonDownloadRegistry registry = JsonDownloadRegistry(
        _Storage(folder),
      );
      await expectLater(registry.load(), fails);
      await expectLater(registry.save(copy('a')), fails);
      await expectLater(JsonPendingDownloads(_Storage(folder)).load(), fails);
      await expectLater(JsonOwedRemovals(_Storage(folder)).load(), fails);
      await expectLater(IssueTitles(_Storage(folder)).load(), fails);
      expect(await file('registry.json').length(), 3);
    });

    test('counts as empty for news, choices and the reader mode', () async {
      for (final String name in <String>[
        'news_cache.json',
        'notification_choices.json',
        'reader_preferences.json',
      ]) {
        await spoil(name);
      }
      expect((await JsonNewsCache(() async => folder).load()).recent, isEmpty);
      expect(
        (await JsonDeviceChoices(() async => folder).load()).explained,
        isFalse,
      );
      expect(
        await JsonReaderPreferences(() async => folder).mode(),
        ReaderMode.pageTurn,
      );
    });
  });
}
