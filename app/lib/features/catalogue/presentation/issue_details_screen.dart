import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mfw_app/contracts/contracts.dart';

import '../../../app/theme/mfw_tokens.dart';
import '../../../core/ui/adaptive.dart';
import '../../../core/ui/content_widgets.dart';
import '../../../core/ui/reloadable.dart';
import 'catalogue_text.dart';
import 'issue_row.dart';
import 'offline_notice.dart';

/// What SCR-A-12 can ask the shell to do. Navigation stays in the shell
/// (DEC-013), so the screen only calls these.
final class IssueDetailsActions {
  /// Creates the set.
  const IssueDetailsActions({
    required this.onRead,
    required this.onSignIn,
    required this.onRegister,
    required this.onContinueSignUp,
    this.onDownload,
    this.onDeleteDownload,
    this.onBack,
  });

  /// Opens the reader (SCR-A-14) for the issue.
  final ValueChanged<IssueSummary> onRead;

  /// Opens the download sheet (SCR-A-13), when downloads are available.
  final ValueChanged<IssueSummary>? onDownload;

  /// Deletes the kept copy of the issue (RS FR-DL-009).
  final ValueChanged<IssueSummary>? onDeleteDownload;

  /// Goes to sign in (SCR-A-01).
  final VoidCallback onSignIn;

  /// Goes to registration (SCR-A-02).
  final VoidCallback onRegister;

  /// Goes to the step the reader is missing: verification (SCR-A-03) or
  /// the profile (SCR-A-05).
  final VoidCallback onContinueSignUp;

  /// Goes back.
  final VoidCallback? onBack;
}

/// Issue details (SCR-A-12): the cover, title, category, date, size and
/// description of a published issue, with Read and Download for a reader
/// with full access (RS FR-MAG-005). Others see what is missing and how to
/// get it (FR-AUTH-010, FR-PROF-004). The access check here is for the
/// reader's experience only; the backend checks every file request
/// (DEC-009).
class IssueDetailsScreen extends StatefulWidget {
  /// Creates the screen.
  const IssueDetailsScreen({
    required this.issueId,
    required this.catalogue,
    required this.accessState,
    required this.actions,
    this.appBarActions,
    this.keptCopy,
    super.key,
  });

  /// Whether a copy of an issue is kept on the device, as it changes. While
  /// one is, the page shows it in place of Download (RS FR-DL-008).
  final Stream<bool> Function(String issueId)? keptCopy;

  /// The issue shown.
  final String issueId;

  /// MOD-05's catalogue.
  final CatalogueRepository catalogue;

  /// The current access state.
  final ValueListenable<AccessState> accessState;

  /// The shell's actions.
  final IssueDetailsActions actions;

  /// Extra actions in the bar for a loaded issue, such as favourite and
  /// share (MOD-08, MOD-10).
  final List<Widget> Function(IssueSummary issue, AccessState state)?
  appBarActions;

  @override
  State<IssueDetailsScreen> createState() => _IssueDetailsScreenState();
}

class _IssueDetailsScreenState extends State<IssueDetailsScreen>
    with Reloadable<IssueDetailsScreen, IssueContent> {
  @override
  Future<Result<IssueContent>> fetch() =>
      loadIssue(widget.catalogue, widget.issueId);

  /// An issue unpublished since it was opened is shown as gone at once
  /// (RS FR-MAG-008).
  @override
  bool replaceOnFailure(AppFailure failure) =>
      failure.code == FailureCode.notFound;

  @override
  Widget build(BuildContext context) {
    final Result<IssueContent>? current = result;
    final IssueContent? content = switch (current) {
      Ok<IssueContent>(:final IssueContent value) => value,
      _ => null,
    };
    return ValueListenableBuilder<AccessState>(
      valueListenable: widget.accessState,
      builder: (BuildContext context, AccessState state, Widget? _) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: widget.actions.onBack == null
              ? null
              : IconButton(
                  tooltip: CatalogueText.back,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.actions.onBack,
                ),
          title: Text(content?.issue.title ?? ''),
          actions: content == null
              ? null
              : widget.appBarActions?.call(content.issue, state),
        ),
        body: switch (current) {
          null => const LoadingContent(label: CatalogueText.loadingIssue),
          Err<IssueContent>(:final AppFailure failure)
              when failure.code == FailureCode.notFound =>
            _NoLongerAvailable(onBack: widget.actions.onBack),
          Err<IssueContent>(:final AppFailure failure) => RefreshIndicator(
            onRefresh: refresh,
            child: _Failure(failure: failure, onRetry: retry),
          ),
          Ok<IssueContent>(:final IssueContent value) => withOfflineNotice(
            widget.catalogue,
            RefreshIndicator(
              onRefresh: refresh,
              child: _Details(
                content: value,
                state: state,
                actions: widget.actions,
                keptCopy: widget.keptCopy,
              ),
            ),
          ),
        },
      ),
    );
  }
}

/// The issue was unpublished or never existed (RS FR-MAG-008). There is
/// nothing to retry.
class _NoLongerAvailable extends StatelessWidget {
  const _NoLongerAvailable({this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: <Widget>[
        EmptyState(
          icon: Icons.remove_circle_outline,
          heading: CatalogueText.goneHeading,
          text: CatalogueText.goneText,
          action: onBack == null
              ? null
              : OutlinedButton(
                  onPressed: onBack,
                  child: const Text(CatalogueText.back),
                ),
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(MfwSpace.lg),
      children: <Widget>[
        ContentNotice(
          CatalogueText.failure(failure),
          kind: failure.code == FailureCode.network
              ? NoticeKind.offline
              : NoticeKind.error,
          action: failure.retryable
              ? TextButton(
                  onPressed: onRetry,
                  child: const Text(CatalogueText.retry),
                )
              : null,
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.content,
    required this.state,
    required this.actions,
    this.keptCopy,
  });

  final IssueContent content;
  final AccessState state;
  final IssueDetailsActions actions;
  final Stream<bool> Function(String issueId)? keptCopy;

  @override
  Widget build(BuildContext context) {
    final IssueSummary issue = content.issue;
    final List<Widget> text = <Widget>[
      Semantics(header: true, child: Text(issue.title, style: MfwType.h1)),
      const SizedBox(height: MfwSpace.xs),
      Text(
        CatalogueText.detailMeta(
          content.categoryName,
          issue.publicationDate,
          issue.fileSizeBytes,
        ),
        style: MfwType.small,
      ),
      if (issue.description.isNotEmpty) ...<Widget>[
        const SizedBox(height: MfwSpace.lg),
        Text(issue.description, style: MfwType.body),
      ],
      const SizedBox(height: MfwSpace.xl),
      ..._actionsFor(issue),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // A tablet: the cover large on the left, the rest beside it
        // (PROPOSED for M2, 15 November 2026).
        if (fitsTwoPanes(constraints)) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(MfwSpace.xxl),
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CoverImage(
                    url: issue.coverImageUrl,
                    semanticLabel: CatalogueText.coverOf(issue.title),
                    width: constraints.maxWidth >= 1000 ? 360 : 280,
                    showLabel: true,
                  ),
                  const SizedBox(width: MfwSpace.xxl),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: MfwBreakpoints.readable,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: text,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: readablePadding(constraints.maxWidth),
          children: <Widget>[
            Center(
              child: CoverImage(
                url: issue.coverImageUrl,
                semanticLabel: CatalogueText.coverOf(issue.title),
                width: 200,
                showLabel: true,
              ),
            ),
            const SizedBox(height: MfwSpace.xl),
            ...text,
          ],
        );
      },
    );
  }

  List<Widget> _actionsFor(IssueSummary issue) => switch (state) {
    AccessState.fullAccess => <Widget>[
      FilledButton(
        onPressed: () => actions.onRead(issue),
        child: const Text(CatalogueText.read),
      ),
      if (actions.onDownload
          case final ValueChanged<IssueSummary> download) ...<Widget>[
        const SizedBox(height: MfwSpace.sm),
        _DownloadAction(
          issue: issue,
          onDownload: download,
          onDelete: actions.onDeleteDownload,
          keptCopy: keptCopy,
        ),
      ],
    ],
    AccessState.signedOut => <Widget>[
      const ContentNotice(CatalogueText.visitorNotice, kind: NoticeKind.info),
      FilledButton(
        onPressed: actions.onSignIn,
        child: const Text(CatalogueText.signIn),
      ),
      const SizedBox(height: MfwSpace.sm),
      OutlinedButton(
        onPressed: actions.onRegister,
        child: const Text(CatalogueText.register),
      ),
    ],
    AccessState.emailUnverified => <Widget>[
      const ContentNotice(CatalogueText.verifyNotice, kind: NoticeKind.info),
      FilledButton(
        onPressed: actions.onContinueSignUp,
        child: const Text(CatalogueText.verifyAction),
      ),
    ],
    AccessState.profileIncomplete => <Widget>[
      const ContentNotice(CatalogueText.profileNotice, kind: NoticeKind.info),
      FilledButton(
        onPressed: actions.onContinueSignUp,
        child: const Text(CatalogueText.profileAction),
      ),
    ],
  };
}

/// Download for an issue with no kept copy; for a kept one, "Downloaded"
/// with its delete action. Until the device answers, Download shows.
class _DownloadAction extends StatefulWidget {
  const _DownloadAction({
    required this.issue,
    required this.onDownload,
    this.onDelete,
    this.keptCopy,
  });

  final IssueSummary issue;
  final ValueChanged<IssueSummary> onDownload;
  final ValueChanged<IssueSummary>? onDelete;
  final Stream<bool> Function(String issueId)? keptCopy;

  @override
  State<_DownloadAction> createState() => _DownloadActionState();
}

class _DownloadActionState extends State<_DownloadAction> {
  Stream<bool>? _kept;

  @override
  void initState() {
    super.initState();
    _kept = widget.keptCopy?.call(widget.issue.issueId);
  }

  @override
  void didUpdateWidget(_DownloadAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell passes a new function on each build, so only another issue
    // is watched afresh.
    if (oldWidget.issue.issueId != widget.issue.issueId) {
      _kept = widget.keptCopy?.call(widget.issue.issueId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _kept,
      builder: (BuildContext context, AsyncSnapshot<bool> kept) {
        if (kept.data != true) {
          return OutlinedButton(
            onPressed: () => widget.onDownload(widget.issue),
            child: const Text(CatalogueText.download),
          );
        }
        final ValueChanged<IssueSummary>? delete = widget.onDelete;
        return Row(
          children: <Widget>[
            const Icon(Icons.download_done),
            const SizedBox(width: MfwSpace.sm),
            const Expanded(
              child: Text(CatalogueText.downloaded, style: MfwType.body),
            ),
            if (delete != null)
              TextButton.icon(
                onPressed: () => delete(widget.issue),
                icon: const Icon(Icons.delete_outline),
                label: const Text(CatalogueText.deleteDownload),
              ),
          ],
        );
      },
    );
  }
}

/// A published issue with its category's name.
typedef IssueContent = ({IssueSummary issue, String categoryName});

/// Reads [issueId] and the categories from [catalogue] at once. A failed
/// category read still shows the issue, with its category identifier.
Future<Result<IssueContent>> loadIssue(
  CatalogueRepository catalogue,
  String issueId,
) async {
  final (Result<IssueSummary> issue, Result<List<IssueCategory>> categories) =
      await (catalogue.getIssue(issueId), catalogue.listCategories()).wait;
  final List<IssueCategory> names = switch (categories) {
    Ok<List<IssueCategory>>(:final List<IssueCategory> value) => value,
    Err<List<IssueCategory>>() => const <IssueCategory>[],
  };
  return switch (issue) {
    Err<IssueSummary>(:final AppFailure failure) => Err<IssueContent>(failure),
    Ok<IssueSummary>(:final IssueSummary value) => Ok<IssueContent>((
      issue: value,
      categoryName: categoryNameOf(value.categoryId, names),
    )),
  };
}
