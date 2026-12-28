import 'dart:io';

import '../../../contracts/news.dart';
import '../../../core/storage/json_file.dart';
import '../domain/news_cache.dart';

/// [NewsCacheStore] as a JSON file in the app's private folder, next to the
/// download records (MOD09-P2-T02). A file that cannot be read counts as
/// empty, and so does a post in it that has lost a field. The articles are
/// public, so the file holds no personal data.
final class JsonNewsCache implements NewsCacheStore {
  /// Creates the store in the folder that [directory] gives.
  JsonNewsCache(Future<Directory> Function() directory)
    : _file = JsonFile<NewsCacheRecord>(
        directory: directory,
        name: 'news_cache.json',
        decode: _recordFrom,
        encode: (NewsCacheRecord record) => <String, Object>{
          'recent': record.recent.map(newsPostToJson).toList(),
          'saved': record.saved.map(newsPostToJson).toList(),
          'lists': <String, Object>{
            for (final MapEntry<String, List<NewsPost>> entry
                in record.lists.entries)
              entry.key: entry.value.map(newsPostToJson).toList(),
          },
        },
        unopenableIsEmpty: true,
      );

  final JsonFile<NewsCacheRecord> _file;

  @override
  Future<NewsCacheRecord> load() => _file.load();

  @override
  Future<void> save(NewsCacheRecord record) => _file.save(record);

  static NewsCacheRecord _recordFrom(Object? json) {
    if (json is! Map) {
      return const NewsCacheRecord();
    }
    final Object? lists = json['lists'];
    return NewsCacheRecord(
      recent: _posts(json['recent']),
      saved: _posts(json['saved']),
      lists: <String, List<NewsPost>>{
        if (lists is Map)
          for (final MapEntry<Object?, Object?> entry in lists.entries)
            if (entry.key case final String key) key: _posts(entry.value),
      },
    );
  }

  static List<NewsPost> _posts(Object? value) => value is List
      ? <NewsPost>[
          for (final Object? item in value) ?newsPostFromCacheJson(item),
        ]
      : <NewsPost>[];
}

/// [post] as the cache writes it.
Map<String, Object?> newsPostToJson(NewsPost post) => <String, Object?>{
  'id': post.postId,
  'title': post.title,
  'content': post.contentHtml,
  'published_at': post.publishedAt.toUtc().toIso8601String(),
  'categories': post.categoryIds,
  'link': post.link.toString(),
  'breaking': post.isBreaking,
  'image': post.imageUrl?.toString(),
};

/// A post the cache wrote, or null when a field is missing or wrong.
NewsPost? newsPostFromCacheJson(Object? json) {
  if (json is! Map) {
    return null;
  }
  final Object? id = json['id'];
  final Object? title = json['title'];
  final Object? content = json['content'];
  final Object? published = json['published_at'];
  final Object? categories = json['categories'];
  final Object? link = json['link'];
  final Object? image = json['image'];
  if (id is! String ||
      title is! String ||
      content is! String ||
      published is! String ||
      categories is! List ||
      link is! String) {
    return null;
  }
  final DateTime? date = DateTime.tryParse(published);
  final Uri? address = Uri.tryParse(link);
  if (date == null || address == null) {
    return null;
  }
  return NewsPost(
    postId: id,
    title: title,
    contentHtml: content,
    publishedAt: date.toUtc(),
    categoryIds: <String>[
      for (final Object? category in categories)
        ?(category is String ? category : null),
    ],
    link: address,
    isBreaking: json['breaking'] == true,
    imageUrl: image is String ? Uri.tryParse(image) : null,
  );
}
