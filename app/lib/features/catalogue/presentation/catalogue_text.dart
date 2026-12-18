import 'package:mfw_app/contracts/contracts.dart';

import '../../../core/errors/failure_messages.dart';
import '../../../core/format/display_format.dart';
import '../../downloads/presentation/downloads_text.dart';

/// User-facing text of the catalogue screens, kept together
/// (`CODING_STANDARDS.md` section 9).
/// PROPOSED for M2: the editorial wording of
/// 15 November 2026, which MFW approves with the screens (MOD16-P2-T01). The
/// edition filter is called "Cover date", because the magazines are
/// called editions.
abstract final class CatalogueText {
  /// Title of SCR-A-11.
  static const String title = 'All editions';

  /// Spoken while the catalogue loads.
  static const String loading = 'Loading the editions';

  /// Spoken while an issue loads.
  static const String loadingIssue = 'Loading the edition';

  /// The back action.
  static const String back = 'Back';

  /// The retry action.
  static const String retry = 'Retry';

  /// Heading when nothing is published.
  static const String emptyHeading = 'No editions published yet';

  /// Line when nothing is published.
  static const String emptyText =
      'Published editions of Metal Forming World will appear here.';

  /// The search field's hint.
  static const String searchHint = 'Search editions';

  /// Clears the search text.
  static const String clearSearch = 'Clear the search';

  /// Clears the search and every filter.
  static const String clearFilters = 'Clear the filters';

  /// Heading when nothing matches.
  static const String noMatchHeading = 'No editions match your search';

  /// Line when nothing matches.
  static const String noMatchText =
      'Try different words, or clear the filters.';

  /// The category filter (FR-SRCH-002).
  static const String filterCategory = 'Category';

  /// The industry segment filter (FR-SRCH-003; meaning: OQ-13).
  static const String filterSegment = 'Industry segment';

  /// The year filter (FR-SRCH-004).
  static const String filterYear = 'Year';

  /// The edition filter (FR-SRCH-005; meaning: OQ-13).
  static const String filterEdition = 'Cover date';

  /// The category filter's "no filter" choice.
  static const String anyCategory = 'Any category';

  /// The segment filter's "no filter" choice.
  static const String anySegment = 'Any industry segment';

  /// The year filter's "no filter" choice.
  static const String anyYear = 'Any year';

  /// The edition filter's "no filter" choice.
  static const String anyEdition = 'Any cover date';

  /// What a filter chip says it does, with its value when one is set.
  static String filterTooltip(String filter, String? value) =>
      value == null ? 'Filter by $filter' : '$filter: $value';

  /// Heading for an issue that is no longer published (FR-MAG-008).
  static const String goneHeading = 'This edition is no longer available';

  /// Line for an issue that is no longer published.
  static const String goneText =
      'It has been withdrawn from the archive. Other editions remain available.';

  /// Reads a full issue (SCR-A-14).
  static const String read = 'Read';

  /// Downloads a full issue (SCR-A-13).
  static const String download = DownloadsText.download;

  /// Shown in place of Download when a copy is kept on the device.
  static const String downloaded = DownloadsText.downloaded;

  /// Deletes the kept copy, as on the Downloads screen (FR-DL-009).
  static const String deleteDownload = DownloadsText.deleteDownload;

  /// Shown to a visitor on SCR-A-12.
  static const String visitorNotice =
      'Sign in to read and download full editions.';

  /// Sign in.
  static const String signIn = 'Sign in';

  /// Register.
  static const String register = 'Create an account';

  /// Shown on SCR-A-12 to a reader whose email is not verified.
  static const String verifyNotice =
      'Verify your email address to read and download full editions.';

  /// Goes to SCR-A-03.
  static const String verifyAction = 'Verify email';

  /// Shown on SCR-A-12 to a reader whose profile is incomplete.
  static const String profileNotice =
      'Complete your profile to read and download full editions.';

  /// Goes to SCR-A-05.
  static const String profileAction = 'Complete profile';

  /// How many issues are listed.
  static String issueCount(int count) =>
      count == 1 ? '1 edition' : '$count editions';

  /// The spoken name of an issue's cover.
  static String coverOf(String title) => 'Cover of $title';

  /// The line under an issue's title in a list: its category and date.
  static String listMeta(String category, DateTime date) =>
      '$category · ${DisplayFormat.date(date)}';

  /// The line under the title on SCR-A-12: category, date and, when the
  /// working position of OQ-13 shows it, the file size.
  static String detailMeta(String category, DateTime date, int? sizeBytes) =>
      sizeBytes == null
      ? listMeta(category, date)
      : '${listMeta(category, date)} · ${DownloadsText.sizeLabel(sizeBytes)}';

  /// The text for [failure].
  static String failure(AppFailure failure) => messageFor(failure);

  /// Shown over the catalogue read from the device (MOD05-P2-T05).
  static const String offlineCopy =
      'You are offline. These are the editions from your last visit.';
}
