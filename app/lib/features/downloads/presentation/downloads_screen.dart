import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/core/ui/adaptive.dart';
import 'package:mfw_app/features/downloads/presentation/downloads_text.dart';

/// The Downloads screen (SCR-A-15): the signed-in reader's kept copies, each
/// with its size and a delete action (RS FR-DL-008, FR-DL-009). Partial
/// downloads are never listed (FR-STATE-004). Tapping a copy opens it in the
/// reader, which needs no network for a kept copy (FR-DL-007).
class DownloadsScreen extends StatefulWidget {
  /// Creates the screen. [titleOf] gives an issue's title; MOD-05 provides
  /// it, and the issue ID is shown until then.
  const DownloadsScreen({
    required this.downloads,
    this.titleOf,
    this.onOpen,
    super.key,
  });

  /// MOD-06.
  final DownloadManager downloads;

  /// Title lookup for an issue ID.
  final String Function(String issueId)? titleOf;

  /// Opens the reader on the kept copy of an issue. Navigation stays in the
  /// shell (DEC-013).
  final ValueChanged<String>? onOpen;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late Future<List<DownloadedIssue>> _copies = widget.downloads
      .listDownloaded();

  /// Whether the screen was in view at the last check.
  bool _inView = true;

  /// The screen stays alive out of view as a tab, so the list is read again
  /// each time it comes back into view: a copy finished meanwhile shows.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool inView = TickerMode.valuesOf(context).enabled;
    if (inView && !_inView) {
      _copies = widget.downloads.listDownloaded();
    }
    _inView = inView;
  }

  Future<void> _delete(String issueId) async {
    final Result<void> result = await widget.downloads.delete(issueId);
    if (!mounted) {
      return;
    }
    if (result case Err<void>(:final AppFailure failure)) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(DownloadsText.failure(failure))));
    }
    _reload();
  }

  void _reload() {
    setState(() {
      _copies = widget.downloads.listDownloaded();
    });
  }

  /// Pull to refresh: the list is read when the screen opens, so a copy
  /// finished elsewhere shows after a refresh. A live list needs a change
  /// stream on `DownloadManager`, which the contract does not have.
  Future<void> _refresh() async {
    _reload();
    await _copies.then((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(DownloadsText.title)),
      body: ReadableWidth(
        maxWidth: 720,
        child: FutureBuilder<List<DownloadedIssue>>(
          future: _copies,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<DownloadedIssue>> snapshot,
              ) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(DownloadsText.listFailed),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _reload,
                          child: const Text(DownloadsText.retry),
                        ),
                      ],
                    ),
                  );
                }
                final List<DownloadedIssue>? copies = snapshot.data;
                if (copies == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (copies.isEmpty) {
                  // Pull to refresh works here too.
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: LayoutBuilder(
                      builder:
                          (BuildContext context, BoxConstraints constraints) =>
                              ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: <Widget>[
                                  SizedBox(
                                    height: constraints.maxHeight,
                                    child: const Center(
                                      child: Text(DownloadsText.empty),
                                    ),
                                  ),
                                ],
                              ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    children: <Widget>[
                      for (final DownloadedIssue copy in copies)
                        ListTile(
                          key: ValueKey<String>(copy.issueId),
                          title: Text(
                            widget.titleOf?.call(copy.issueId) ?? copy.issueId,
                          ),
                          subtitle: Text(
                            DownloadsText.sizeLabel(copy.sizeBytes),
                          ),
                          onTap: widget.onOpen == null
                              ? null
                              : () => widget.onOpen!(copy.issueId),
                          trailing: IconButton(
                            tooltip: DownloadsText.deleteDownload,
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(48),
                            ),
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => unawaited(_delete(copy.issueId)),
                          ),
                        ),
                    ],
                  ),
                );
              },
        ),
      ),
    );
  }
}
