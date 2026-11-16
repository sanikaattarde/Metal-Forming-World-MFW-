import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/mfw_tokens.dart';
import '../../../contracts/news.dart';
import '../../../contracts/result.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/format/display_format.dart';
import '../../../core/ui/adaptive.dart';
import '../../../core/ui/content_widgets.dart';
import 'news_text.dart';

/// SCR-A-18, the news list (MOD09-P2-T01, RS FR-NEWS-001 to FR-NEWS-004,
/// FR-NEWS-007, FR-STATE-005). Open to visitors.
///
/// The posts of the categories MFW selects, newest first, with a filter
/// for one category, pull to refresh and a Show more button for the next
/// page. When the site cannot be reached, the screen says so with Retry,
/// and keeps the posts it already shows. With [loadSaved], a Saved
/// filter lists the articles kept on the device (MOD09-P2-T02).
class NewsScreen extends StatefulWidget {
  /// Creates the screen.
  const NewsScreen({
    required this.news,
    required this.onOpenPost,
    this.loadSaved,
    this.articlePane,
    super.key,
  });

  /// Builds an article beside the list when the screen is wide enough for
  /// two panes (a tablet, PROPOSED for M2). Without it, or on a phone, a
  /// tap calls [onOpenPost].
  final Widget Function(String postId)? articlePane;

  /// The saved articles, with the admin's controls applied.
  final Future<Result<List<NewsPost>>> Function()? loadSaved;

  /// MOD-09's news.
  final NewsRepository news;

  /// Opens an article.
  final ValueChanged<String> onOpenPost;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List<NewsCategory> _categories = const <NewsCategory>[];
  String? _category;
  bool _savedView = false;

  /// The article shown beside the list on a tablet; the first post when
  /// none was chosen.
  String? _selected;

  /// The posts shown, in order, or null before the first page.
  List<NewsPost>? _posts;
  AppFailure? _failure;
  bool _fromCache = false;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _page = 1;

  /// Counts reads, so a late answer for an earlier filter is ignored.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCategories());
    unawaited(_loadFirst());
  }

  Future<void> _loadCategories() async {
    final Result<List<NewsCategory>> result = await widget.news
        .listCategories();
    if (!mounted) {
      return;
    }
    if (result case Ok<List<NewsCategory>>(:final List<NewsCategory> value)) {
      setState(() {
        _categories = value;
      });
    }
  }

  Future<void> _loadFirst({bool keep = false}) async {
    final int generation = ++_generation;
    if (!keep) {
      setState(() {
        _posts = null;
        _failure = null;
      });
    }
    final Future<Result<List<NewsPost>>> Function()? loadSaved =
        widget.loadSaved;
    final Result<NewsPage> result = _savedView && loadSaved != null
        ? switch (await loadSaved()) {
            Ok<List<NewsPost>>(:final List<NewsPost> value) => Ok<NewsPage>(
              NewsPage(posts: value, hasMore: false, fromCache: false),
            ),
            Err<List<NewsPost>>(:final AppFailure failure) => Err<NewsPage>(
              failure,
            ),
          }
        : await widget.news.listPosts(categoryId: _category);
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      switch (result) {
        case Ok<NewsPage>(:final NewsPage value):
          _posts = value.posts;
          _hasMore = value.hasMore;
          _fromCache = value.fromCache;
          _failure = null;
          _page = 1;
        case Err<NewsPage>(:final AppFailure failure):
          // A refresh that fails keeps what is shown, with the notice.
          _failure = failure;
          if (!keep) {
            _posts = null;
          }
      }
    });
    if (_categories.isEmpty) {
      unawaited(_loadCategories());
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore) {
      return;
    }
    final int generation = _generation;
    setState(() {
      _loadingMore = true;
    });
    final Result<NewsPage> result = await widget.news.listPosts(
      categoryId: _category,
      page: _page + 1,
    );
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      _loadingMore = false;
      switch (result) {
        case Ok<NewsPage>(:final NewsPage value):
          final Set<String> shown = <String>{
            for (final NewsPost post in _posts ?? const <NewsPost>[])
              post.postId,
          };
          _posts = <NewsPost>[
            ...?_posts,
            ...value.posts.where((NewsPost p) => !shown.contains(p.postId)),
          ];
          _hasMore = value.hasMore;
          _page += 1;
        case Err<NewsPage>(:final AppFailure failure):
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text(messageFor(failure))));
      }
    });
  }

  void _choose(String? categoryId) {
    if (categoryId == _category && !_savedView) {
      return;
    }
    setState(() {
      _category = categoryId;
      _savedView = false;
    });
    unawaited(_loadFirst());
  }

  void _chooseSaved() {
    if (_savedView) {
      return;
    }
    setState(() {
      _category = null;
      _savedView = true;
    });
    unawaited(_loadFirst());
  }

  String? _categoryName(NewsPost post) {
    for (final NewsCategory category in _categories) {
      if (post.categoryIds.contains(category.categoryId)) {
        return category.name;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final List<NewsPost>? posts = _posts;
    final Widget Function(String postId)? pane = widget.articlePane;
    return Scaffold(
      appBar: AppBar(title: const Text(NewsText.title)),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (pane == null || !fitsTwoPanes(constraints)) {
            return _list(selected: null, open: widget.onOpenPost);
          }
          final String? shown =
              _selected != null &&
                  (posts ?? const <NewsPost>[]).any(
                    (NewsPost p) => p.postId == _selected,
                  )
              ? _selected
              : (posts == null || posts.isEmpty ? null : posts.first.postId);
          return TwoPane(
            list: _list(
              selected: shown,
              open: (String id) => setState(() => _selected = id),
            ),
            detail: shown == null
                ? const EmptyPane(
                    icon: Icons.article_outlined,
                    text: NewsText.choose,
                  )
                : KeyedSubtree(
                    key: ValueKey<String>(shown),
                    child: pane(shown),
                  ),
          );
        },
      ),
    );
  }

  Widget _list({
    required String? selected,
    required ValueChanged<String> open,
  }) {
    final List<NewsPost>? posts = _posts;
    final AppFailure? failure = _failure;
    final Widget body;
    if (posts == null && failure == null) {
      body = const LoadingContent(label: NewsText.loading);
    } else {
      body = RefreshIndicator(
        onRefresh: () => _loadFirst(keep: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(MfwSpace.lg),
          children: <Widget>[
            if (failure != null)
              ContentNotice(
                _isUnreachable(failure)
                    ? (posts == null || posts.isEmpty
                          ? NewsText.unreachable
                          : NewsText.unreachableKept)
                    : messageFor(failure),
                kind: _isUnreachable(failure)
                    ? NoticeKind.offline
                    : NoticeKind.error,
                action: TextButton(
                  onPressed: () => unawaited(_loadFirst(keep: posts != null)),
                  child: const Text(NewsText.retry),
                ),
              )
            else if (_fromCache)
              const ContentNotice(
                NewsText.unreachableKept,
                kind: NoticeKind.offline,
              ),
            if (_categories.length > 1 || widget.loadSaved != null) _chips(),
            const SizedBox(height: MfwSpace.sm),
            if (posts != null && posts.isEmpty)
              _savedView
                  ? const EmptyState(
                      icon: Icons.bookmark_border,
                      heading: NewsText.savedEmptyHeading,
                      text: NewsText.savedEmptyText,
                    )
                  : EmptyState(
                      icon: Icons.article_outlined,
                      heading: _category == null
                          ? NewsText.noneHeading
                          : NewsText.emptyHeading,
                      text: _category == null
                          ? NewsText.noneText
                          : NewsText.emptyText,
                    ),
            for (final NewsPost post in posts ?? const <NewsPost>[])
              NewsRow(
                key: ValueKey<String>(post.postId),
                post: post,
                categoryName: _categoryName(post),
                selected: post.postId == selected,
                onOpen: () => open(post.postId),
              ),
            if (_hasMore && posts != null && posts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: MfwSpace.md),
                child: Center(
                  child: _loadingMore
                      ? const CircularProgressIndicator()
                      : OutlinedButton(
                          onPressed: () => unawaited(_loadMore()),
                          child: const Text(NewsText.more),
                        ),
                ),
              ),
          ],
        ),
      );
    }
    return body;
  }

  Widget _chips() {
    final List<(String? id, String name)> options = <(String?, String)>[
      (null, NewsText.all),
      for (final NewsCategory c in _categories) (c.categoryId, c.name),
    ];
    return Wrap(
      spacing: MfwSpace.sm,
      runSpacing: MfwSpace.sm,
      children: <Widget>[
        for (final (String? id, String name) in options)
          FilterChip(
            label: Text(name),
            tooltip: NewsText.filterTooltip(
              name,
              selected: !_savedView && id == _category,
            ),
            selected: !_savedView && id == _category,
            onSelected: (_) => _choose(id),
          ),
        if (widget.loadSaved != null)
          FilterChip(
            avatar: _savedView ? null : const Icon(Icons.bookmark_border),
            label: const Text(NewsText.savedFilter),
            tooltip: NewsText.filterTooltip(
              NewsText.savedFilter,
              selected: _savedView,
            ),
            selected: _savedView,
            onSelected: (_) => _chooseSaved(),
          ),
      ],
    );
  }
}

/// Whether [failure] means the site cannot be reached now (FR-STATE-005).
bool _isUnreachable(AppFailure failure) => switch (failure.code) {
  FailureCode.network ||
  FailureCode.timeout ||
  FailureCode.serviceUnavailable => true,
  _ => false,
};

/// One post in the list: its picture, a Breaking label when it is marked
/// (OQ-17, PROVISIONAL), the title, the date and the category.
class NewsRow extends StatelessWidget {
  /// Creates the row.
  const NewsRow({
    required this.post,
    required this.onOpen,
    this.categoryName,
    this.selected = false,
    super.key,
  });

  /// Whether the row's article is the one shown beside the list.
  final bool selected;

  /// The post.
  final NewsPost post;

  /// The name of its first selected category, if known.
  final String? categoryName;

  /// Opens the article.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final Uri? image = post.imageUrl;
    const Widget placeholder = Icon(
      Icons.image_outlined,
      color: MfwColours.body,
    );
    final String date = DisplayFormat.date(post.publishedAt);
    final String meta = categoryName == null ? date : '$date · $categoryName';
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          // The chosen article on a tablet: a grey ground and a red edge,
          // so the choice is not shown by colour alone.
          decoration: selected
              ? const BoxDecoration(
                  color: MfwColours.inputFill,
                  border: Border(
                    left: BorderSide(color: MfwColours.action, width: 3),
                  ),
                )
              : null,
          padding: EdgeInsets.symmetric(
            vertical: MfwSpace.sm,
            horizontal: selected ? MfwSpace.sm : 0,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 96,
                  height: 72,
                  color: MfwColours.inputFill,
                  alignment: Alignment.center,
                  child: image == null
                      ? placeholder
                      : Image.network(
                          image.toString(),
                          width: 96,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (
                            BuildContext context,
                            Object error,
                            StackTrace? _,
                          ) => placeholder,
                        ),
                ),
              ),
              const SizedBox(width: MfwSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (post.isBreaking)
                      Padding(
                        padding: const EdgeInsets.only(bottom: MfwSpace.xs),
                        child: Text(
                          NewsText.breaking.toUpperCase(),
                          style: MfwType.label,
                        ),
                      ),
                    Text(post.title, style: MfwType.h5),
                    const SizedBox(height: MfwSpace.xs),
                    Text(meta, style: MfwType.small),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
