import 'package:flutter/material.dart';
import 'package:mfw_app/contracts/contracts.dart';

import '../../../app/theme/mfw_tokens.dart';
import '../../../core/format/display_format.dart';
import '../../../core/ui/adaptive.dart';
import '../../../core/ui/content_widgets.dart';
import '../../../core/ui/mfw_logo.dart';
import '../../../core/ui/reloadable.dart';
import 'catalogue_screen.dart';
import 'catalogue_text.dart';
import 'issue_row.dart';
import 'offline_notice.dart';

/// What the home screen can ask the shell to do.
final class HomeActions {
  /// Creates the set.
  const HomeActions({
    required this.onOpenIssue,
    required this.onOpenCatalogue,
    this.onOpenPost,
    this.onOpenNews,
    this.onOpenDownloads,
  });

  /// Opens SCR-A-12.
  final ValueChanged<String> onOpenIssue;

  /// Opens SCR-A-11.
  final VoidCallback onOpenCatalogue;

  /// Opens SCR-A-19 for a post.
  final ValueChanged<String>? onOpenPost;

  /// Opens SCR-A-18.
  final VoidCallback? onOpenNews;

  /// Opens SCR-A-15, offered when the catalogue cannot be read.
  final VoidCallback? onOpenDownloads;
}

/// Home (SCR-A-10): the latest issue, the archive, a way to the catalogue
/// and the latest news (RS FR-MAG-001, FR-MAG-006), as drawn in the reader
/// frames (PROPOSED until M2; whether home and catalogue are one screen is
/// SCP-002, SN-03). Open to everyone.
class HomeScreen extends StatefulWidget {
  /// Creates the screen.
  const HomeScreen({
    required this.catalogue,
    required this.actions,
    this.news,
    this.logo,
    super.key,
  });

  /// MOD-05's catalogue.
  final CatalogueRepository catalogue;

  /// MOD-09's news, when the site is set (CFG-03).
  final NewsRepository? news;

  /// The shell's actions.
  final HomeActions actions;

  /// The logo for the bar; MFW's logo when null.
  final Widget? logo;

  /// How many issues the archive row shows after the latest.
  static const int archiveSize = 6;

  /// How many posts the news section shows.
  static const int newsSize = 3;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with Reloadable<HomeScreen, CatalogueContent> {
  late Future<Result<NewsPage>>? _news = widget.news?.listPosts();

  @override
  Future<Result<CatalogueContent>> fetch() => loadCatalogue(widget.catalogue);

  Future<void> _refreshAll() {
    setState(() {
      _news = widget.news?.listPosts();
    });
    return refresh();
  }

  Future<void> _retryAll() {
    setState(() {
      _news = widget.news?.listPosts();
    });
    return retry();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Semantics(
          header: true,
          label: HomeText.title,
          child: ExcludeSemantics(
            child: widget.logo ?? const MfwLogo(height: 36),
          ),
        ),
      ),
      body: switch (result) {
        null => const LoadingContent(label: HomeText.loading),
        Err<CatalogueContent>(:final AppFailure failure) => RefreshIndicator(
          onRefresh: _refreshAll,
          child: _Unavailable(
            failure: failure,
            onRetry: _retryAll,
            onOpenDownloads: widget.actions.onOpenDownloads,
          ),
        ),
        Ok<CatalogueContent>(:final CatalogueContent value) =>
          withOfflineNotice(
            widget.catalogue,
            RefreshIndicator(
              onRefresh: _refreshAll,
              child: _Home(
                content: value,
                news: _news,
                actions: widget.actions,
              ),
            ),
          ),
      },
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({
    required this.failure,
    required this.onRetry,
    this.onOpenDownloads,
  });

  final AppFailure failure;
  final VoidCallback onRetry;
  final VoidCallback? onOpenDownloads;

  @override
  Widget build(BuildContext context) {
    final bool offline = failure.code == FailureCode.network;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(MfwSpace.lg),
      children: <Widget>[
        ContentNotice(
          CatalogueText.failure(failure),
          kind: offline ? NoticeKind.offline : NoticeKind.error,
          action: TextButton(
            onPressed: onRetry,
            child: const Text(CatalogueText.retry),
          ),
        ),
        if (offline) ...<Widget>[
          const EmptyState(
            icon: Icons.cloud_off_outlined,
            heading: HomeText.offlineHeading,
            text: HomeText.offlineText,
          ),
          if (onOpenDownloads != null)
            Center(
              child: OutlinedButton(
                onPressed: onOpenDownloads,
                child: const Text(HomeText.openDownloads),
              ),
            ),
        ],
      ],
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({
    required this.content,
    required this.news,
    required this.actions,
  });

  final CatalogueContent content;
  final Future<Result<NewsPage>>? news;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Future<Result<NewsPage>>? posts = news;
        // A tablet: the editions on the left, the news on the right
        // (PROPOSED for M2, 15 November 2026).
        if (fitsTwoPanes(constraints) && posts != null) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(MfwSpace.xl),
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _editions(wide: true),
                    ),
                  ),
                  const SizedBox(width: MfwSpace.xxl),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const SectionHeading(HomeText.latestNews),
                        _LatestNews(posts: posts, actions: actions),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: readablePadding(constraints.maxWidth, vertical: 0),
          children: <Widget>[
            ..._editions(wide: false),
            if (posts != null) ...<Widget>[
              const SectionHeading(HomeText.latestNews),
              _LatestNews(posts: posts, actions: actions),
            ],
            const SizedBox(height: MfwSpace.lg),
          ],
        );
      },
    );
  }

  /// The current edition, the past editions and the way to the catalogue.
  List<Widget> _editions({required bool wide}) {
    final List<IssueSummary> issues = content.issues;
    return <Widget>[
      const SectionHeading(HomeText.latestIssue),
      if (issues.isEmpty)
        const EmptyState(
          icon: Icons.menu_book_outlined,
          heading: CatalogueText.emptyHeading,
          text: CatalogueText.emptyText,
        )
      else
        _LatestIssue(
          issue: issues.first,
          categoryName: categoryNameOf(
            issues.first.categoryId,
            content.categories,
          ),
          wide: wide,
          onOpen: () => actions.onOpenIssue(issues.first.issueId),
        ),
      if (issues.length > 1) ...<Widget>[
        const SectionHeading(HomeText.archive),
        SizedBox(
          height: 196,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final IssueSummary issue
                  in issues.skip(1).take(HomeScreen.archiveSize))
                _ArchiveIssue(
                  key: ValueKey<String>(issue.issueId),
                  issue: issue,
                  onOpen: () => actions.onOpenIssue(issue.issueId),
                ),
            ],
          ),
        ),
      ],
      if (issues.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: actions.onOpenCatalogue,
            child: const Text(HomeText.seeCatalogue),
          ),
        ),
    ];
  }
}

/// The current edition as a magazine's front page: its cover large on a
/// grey band, then its title, category and date, and the way to open it
/// (PROPOSED for M2, 15 November 2026). On a tablet the cover sits beside
/// the text.
class _LatestIssue extends StatelessWidget {
  const _LatestIssue({
    required this.issue,
    required this.categoryName,
    required this.wide,
    required this.onOpen,
  });

  final IssueSummary issue;
  final String categoryName;
  final bool wide;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final List<Widget> text = <Widget>[
      Semantics(header: true, child: Text(issue.title, style: MfwType.h1)),
      const SizedBox(height: MfwSpace.xs),
      Text(
        CatalogueText.listMeta(categoryName, issue.publicationDate),
        style: MfwType.small,
      ),
      if (issue.description.isNotEmpty) ...<Widget>[
        const SizedBox(height: MfwSpace.md),
        Text(
          issue.description,
          style: MfwType.body,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ],
      const SizedBox(height: MfwSpace.lg),
      FilledButton(onPressed: onOpen, child: const Text(HomeText.viewIssue)),
    ];
    final Widget cover = Semantics(
      button: true,
      label: HomeText.openCover(issue.title),
      child: InkWell(
        onTap: onOpen,
        // The button already names the edition; the cover adds nothing.
        child: ExcludeSemantics(
          child: CoverImage(
            url: issue.coverImageUrl,
            semanticLabel: CatalogueText.coverOf(issue.title),
            width: wide ? 220 : 200,
            showLabel: true,
          ),
        ),
      ),
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          cover,
          const SizedBox(width: MfwSpace.xl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: text,
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ColoredBox(
          color: MfwColours.inputFill,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: MfwSpace.xl),
            child: Center(child: cover),
          ),
        ),
        const SizedBox(height: MfwSpace.lg),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: text),
      ],
    );
  }
}

class _ArchiveIssue extends StatelessWidget {
  const _ArchiveIssue({required this.issue, required this.onOpen, super.key});

  final IssueSummary issue;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: MfwSpace.md),
      child: Semantics(
        button: true,
        label: issue.title,
        child: InkWell(
          onTap: onOpen,
          child: SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CoverImage(
                  url: issue.coverImageUrl,
                  semanticLabel: CatalogueText.coverOf(issue.title),
                ),
                const SizedBox(height: MfwSpace.xs),
                ExcludeSemantics(
                  child: Text(
                    issue.title,
                    style: MfwType.small,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LatestNews extends StatelessWidget {
  const _LatestNews({required this.posts, required this.actions});

  final Future<Result<NewsPage>> posts;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Result<NewsPage>>(
      future: posts,
      builder:
          (BuildContext context, AsyncSnapshot<Result<NewsPage>> snapshot) =>
              switch (snapshot.data) {
                null => const LinearProgressIndicator(
                  semanticsLabel: HomeText.loadingNews,
                ),
                Err<NewsPage>() => const ContentNotice(
                  HomeText.newsUnavailable,
                  kind: NoticeKind.offline,
                ),
                Ok<NewsPage>(:final NewsPage value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (value.posts.isEmpty)
                      Text(HomeText.noNews, style: MfwType.body),
                    for (final NewsPost post in value.posts.take(
                      HomeScreen.newsSize,
                    ))
                      _NewsRow(
                        key: ValueKey<String>(post.postId),
                        post: post,
                        onOpen: actions.onOpenPost == null
                            ? null
                            : () => actions.onOpenPost!(post.postId),
                      ),
                    if (actions.onOpenNews != null)
                      TextButton(
                        onPressed: actions.onOpenNews,
                        child: const Text(HomeText.seeNews),
                      ),
                  ],
                ),
              },
    );
  }
}

class _NewsRow extends StatelessWidget {
  const _NewsRow({required this.post, this.onOpen, super.key});

  final NewsPost post;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final Uri? image = post.imageUrl;
    return Semantics(
      button: onOpen != null,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: MfwSpace.sm),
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
                      ? const Icon(Icons.image_outlined, color: MfwColours.body)
                      : Image.network(
                          image.toString(),
                          width: 96,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (
                                BuildContext context,
                                Object error,
                                StackTrace? _,
                              ) => const Icon(
                                Icons.image_outlined,
                                color: MfwColours.body,
                              ),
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
                          HomeText.breaking.toUpperCase(),
                          style: MfwType.label,
                        ),
                      ),
                    Text(post.title, style: MfwType.h5),
                    const SizedBox(height: MfwSpace.xs),
                    Text(
                      DisplayFormat.date(post.publishedAt),
                      style: MfwType.small,
                    ),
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

/// User-facing text of SCR-A-10, in the editorial voice chosen on
/// 15 November 2026. PROPOSED for M2: MFW approves the wording with the
/// screens (MOD16-P2-T01).
abstract final class HomeText {
  /// What a screen reader calls the screen.
  static const String title = 'Home';

  /// Spoken while home loads.
  static const String loading = 'Loading the latest editions';

  /// Spoken while the news loads.
  static const String loadingNews = 'Loading industry news';

  /// The current edition section.
  static const String latestIssue = 'Current edition';

  /// The past editions section.
  static const String archive = 'Past editions';

  /// The industry news section.
  static const String latestNews = 'Industry news';

  /// Opens the current edition.
  static const String viewIssue = 'Open this edition';

  /// What a screen reader says for the current edition's cover.
  static String openCover(String title) => 'Open $title';

  /// Opens the catalogue.
  static const String seeCatalogue = 'Browse all editions';

  /// Opens the news list.
  static const String seeNews = 'All industry news';

  /// The breaking label, PROVISIONAL until OQ-17.
  static const String breaking = 'Breaking';

  /// Shown when the news cannot be read.
  static const String newsUnavailable =
      'Industry news cannot be loaded at the moment.';

  /// Shown when there are no posts.
  static const String noNews = 'No news has been published yet.';

  /// Heading when the catalogue needs a connection.
  static const String offlineHeading = 'The latest editions need a connection';

  /// Line when the catalogue needs a connection.
  static const String offlineText =
      'Editions you have downloaded remain available on this device.';

  /// Opens SCR-A-15.
  static const String openDownloads = 'Go to Downloads';
}
