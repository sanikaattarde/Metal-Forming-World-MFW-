import 'dart:async';

import 'package:flutter/material.dart';

import '../app/theme/mfw_tokens.dart';
import '../contracts/contracts.dart';
import '../core/errors/failure_messages.dart';
import '../core/ui/content_widgets.dart';
import '../features/downloads/downloads.dart';
import '../features/reader/reader.dart';

/// The reader route (`/issues/:id/read`): MOD-06 hands MOD-07 the reader's
/// complete, verified copy through `openLocal`, and the reader opens it
/// with no network (RS FR-DL-007, IC-03, MOD06-P3-T03).
///
/// With no copy on the device, the route offers the download in place and
/// opens the reader when it completes. On the working position of DEC-033
/// Read opens a temporary copy instead; that waits for MFW's written answer
/// to OQ-08 (MOD06-P3-T01), so until then Read means download, then read.
/// A copy that turns out damaged is deleted, and the download is offered
/// again (FR-READ-010).
class ReaderRoute extends StatefulWidget {
  /// Creates the route for [issueId].
  const ReaderRoute({
    required this.issueId,
    required this.downloads,
    required this.renderer,
    required this.titleOf,
    this.initialPage,
    this.onClose,
    this.actions,
    this.preferences,
    this.published,
    super.key,
  });

  /// Whether the issue is still published: true, false, or null when that
  /// cannot be told, as offline. With no copy on the device, an issue that
  /// is no longer published says so instead of offering a download
  /// (FX-NTF-06). A copy already kept still opens (OQ-11 working position).
  final Future<bool?> Function(String issueId)? published;

  /// The reader's choice of page turning (MOD07-P2-T02).
  final ReaderPreferences? preferences;

  /// The issue.
  final String issueId;

  /// MOD-06.
  final DownloadManager downloads;

  /// MOD-07.
  final PdfRenderer renderer;

  /// The issue's title, known offline when it was downloaded.
  final Future<String> Function(String issueId) titleOf;

  /// The page to open at, 1-based.
  final int? initialPage;

  /// Closes the reader.
  final VoidCallback? onClose;

  /// The reader's bar actions, such as the bookmark (MOD08-P2-T01).
  final List<Widget> Function(
    String issueId,
    LocalIssueFile file,
    ReaderController reader,
  )?
  actions;

  @override
  State<ReaderRoute> createState() => _ReaderRouteState();
}

class _ReaderRouteState extends State<ReaderRoute> {
  Result<LocalIssueFile>? _local;
  bool _gone = false;
  String _title = '';
  StreamSubscription<DownloadStatus>? _watching;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_loadTitle());
  }

  @override
  void dispose() {
    unawaited(_watching?.cancel());
    // Read made a temporary copy: it goes when the reader closes
    // (MOD06-P3-T01, OQ-08 working position).
    final DownloadManager downloads = widget.downloads;
    if (downloads is TemporaryCopies &&
        (downloads as TemporaryCopies).isTemporary(widget.issueId)) {
      unawaited(
        (downloads as TemporaryCopies).discardTemporary(widget.issueId),
      );
    }
    super.dispose();
  }

  Future<void> _load() async {
    final Result<LocalIssueFile> local = await widget.downloads.openLocal(
      widget.issueId,
    );
    if (!mounted) {
      return;
    }
    bool gone = false;
    if (local is Err<LocalIssueFile>) {
      gone =
          await widget.published
              ?.call(widget.issueId)
              .catchError((Object _) => null) ==
          false;
      if (!mounted) {
        return;
      }
    }
    setState(() {
      _local = local;
      _gone = gone;
    });
    if (local is Err<LocalIssueFile> && !gone) {
      _waitForCopy();
    }
  }

  /// The title comes on its own: when it is not kept with the copy it is
  /// read from the catalogue, and a slow network must not hold the pages.
  Future<void> _loadTitle() async {
    final String title = await widget
        .titleOf(widget.issueId)
        .catchError((Object _) => '');
    if (mounted) {
      setState(() {
        _title = title;
      });
    }
  }

  /// Opens the reader as soon as a download of the issue completes.
  void _waitForCopy() {
    unawaited(_watching?.cancel());
    _watching = widget.downloads.watch(widget.issueId).listen((
      DownloadStatus status,
    ) {
      if (status is Downloaded) {
        unawaited(_watching?.cancel());
        _watching = null;
        unawaited(_load());
      }
    });
  }

  Future<void> _downloadAgain() async {
    final DownloadManager downloads = widget.downloads;
    final bool temporary =
        downloads is TemporaryCopies &&
        (downloads as TemporaryCopies).isTemporary(widget.issueId);
    if (temporary) {
      await (downloads as TemporaryCopies).discardTemporary(widget.issueId);
    } else {
      await downloads.delete(widget.issueId);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      // A damaged temporary copy is read again with Read now; a damaged
      // kept one is downloaded and kept again.
      _local = temporary
          ? const Err<LocalIssueFile>(AppFailure(FailureCode.notFound))
          : const Err<LocalIssueFile>(
              AppFailure(FailureCode.fileCorrupt, retryable: true),
            );
    });
    _waitForCopy();
  }

  @override
  Widget build(BuildContext context) {
    final Result<LocalIssueFile>? local = _local;
    return switch (local) {
      null => Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false),
        body: const Center(child: CircularProgressIndicator()),
      ),
      Ok<LocalIssueFile>(:final LocalIssueFile value) => ReaderScreen(
        preferences: widget.preferences,
        key: ValueKey<String>(value.path),
        file: value,
        title: _title,
        renderer: widget.renderer,
        initialPage: widget.initialPage,
        onClose: widget.onClose,
        onDownloadAgain: () => unawaited(_downloadAgain()),
        actions: widget.actions == null
            ? null
            : (ReaderController reader) =>
                  widget.actions!(widget.issueId, value, reader),
      ),
      Err<LocalIssueFile>() when _gone => _NoLongerPublished(
        title: _title,
        onClose: widget.onClose,
      ),
      Err<LocalIssueFile>(:final AppFailure failure) => _NeedsDownload(
        issueId: widget.issueId,
        title: _title,
        failure: failure,
        downloads: widget.downloads,
        onClose: widget.onClose,
      ),
    };
  }
}

class _NoLongerPublished extends StatelessWidget {
  const _NoLongerPublished({required this.title, this.onClose});

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: onClose == null
            ? null
            : IconButton(
                tooltip: ReaderText.close,
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(MfwSpace.lg),
        children: const <Widget>[
          EmptyState(
            icon: Icons.block_outlined,
            heading: ReaderRouteText.goneHeading,
            text: ReaderRouteText.goneText,
          ),
        ],
      ),
    );
  }
}

class _NeedsDownload extends StatelessWidget {
  const _NeedsDownload({
    required this.issueId,
    required this.title,
    required this.failure,
    required this.downloads,
    this.onClose,
  });

  final String issueId;
  final String title;
  final AppFailure failure;
  final DownloadManager downloads;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final bool damaged = failure.code == FailureCode.fileCorrupt;
    final bool missing = damaged || failure.code == FailureCode.notFound;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: onClose == null
            ? null
            : IconButton(
                tooltip: ReaderText.close,
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(MfwSpace.lg),
        children: <Widget>[
          if (damaged)
            const ContentNotice(ReaderRouteText.damaged)
          else if (!missing)
            ContentNotice(messageFor(failure)),
          if (missing) ...<Widget>[
            const EmptyState(
              icon: Icons.download_outlined,
              heading: ReaderRouteText.downloadFirstHeading,
              text: ReaderRouteText.downloadFirstText,
            ),
            // A kept copy that was damaged is kept again; otherwise Read
            // fetches a copy for this reading only.
            DownloadPanel(
              downloads: downloads,
              issueId: issueId,
              temporary: !damaged,
            ),
          ],
        ],
      ),
    );
  }
}

/// User-facing text of the reader route. PROPOSED for M2: the editorial wording of
/// 15 November 2026, which MFW approves with the screens (MOD16-P2-T01).
abstract final class ReaderRouteText {
  /// Heading when the issue is not on the device.
  static const String downloadFirstHeading = 'Read this edition';

  /// Line when the issue is not on the device: Read fetches a copy for this
  /// reading only (MOD06-P3-T01).
  static const String downloadFirstText =
      'Read now fetches a copy for this reading only. To read with no '
      'connection, use Download on the edition page.';

  /// Heading for an issue no longer published, with no copy here.
  static const String goneHeading = 'This edition is no longer available';

  /// Line under [goneHeading].
  static const String goneText =
      'Metal Forming World has withdrawn it from the archive, so it cannot '
      'be downloaded.';

  /// Notice when the copy was damaged and removed.
  static const String damaged =
      'The copy on this device was damaged and has been removed.';
}
