/// User-facing text of SCR-A-18 and SCR-A-19, in the editorial voice chosen
/// on 15 November 2026. PROPOSED for M2: MFW approves the wording with the
/// screens (MOD16-P2-T01).
abstract final class NewsText {
  /// The title of both screens.
  static const String title = 'Industry news';

  /// The filter that shows every selected category.
  static const String all = 'All topics';

  /// What a screen reader says while the list loads.
  static const String loading = 'Loading industry news';

  /// What a screen reader says while an article loads.
  static const String loadingArticle = 'Loading the article';

  /// The site cannot be reached and nothing is shown (FR-STATE-005).
  static const String unreachable =
      'Industry news cannot be reached at the moment. Please try again later.';

  /// The site cannot be reached and earlier articles are shown.
  static const String unreachableKept =
      'Industry news cannot be reached at the moment. These are the articles loaded earlier.';

  /// Retry.
  static const String retry = 'Retry';

  /// Loads the next page.
  static const String more = 'More articles';

  /// An empty category.
  static const String emptyHeading = 'No articles on this topic yet';

  /// The line under [emptyHeading].
  static const String emptyText = 'Choose another topic, or check back soon.';

  /// No posts at all.
  static const String noneHeading = 'No articles yet';

  /// The line under [noneHeading].
  static const String noneText =
      'Check back soon for the latest from the metal forming industry.';

  /// The label above a breaking post's title (OQ-17, PROVISIONAL).
  static const String breaking = 'Breaking';

  /// An article that is gone or not in the selected categories.
  static const String goneHeading = 'This article is not available';

  /// The line under [goneHeading].
  static const String goneText =
      'It may have been withdrawn. Return to industry news for the latest articles.';

  /// The link that stands for an embedded player (OQ-16 media handling).
  static const String openMedia = 'Open the video or audio outside the app';

  /// What a screen reader says for a post's picture.
  static String pictureOf(String title) => 'Picture for $title';

  /// What a screen reader says for a link in an article.
  static const String openLink = 'Opens outside the app';

  /// When a link could not be opened.
  static const String linkFailed = 'The link could not be opened.';

  /// Back.
  static const String back = 'Back';

  /// The empty article pane on a tablet.
  static const String choose = 'Choose an article to read it here.';

  /// The tooltip of a category filter.
  static String filterTooltip(String name, {required bool selected}) =>
      selected ? '$name, shown' : 'Show $name';

  /// An article read from the device (FR-NEWS-005).
  static const String offlineArticle =
      'You are offline. This is the copy of the article loaded earlier.';

  /// The Save button, when the article is not saved.
  static const String save = 'Save to read offline';

  /// The Save button, when the article is saved.
  static const String unsave = 'Remove from saved';

  /// After Save.
  static const String saved = 'Saved to read offline.';

  /// After removing.
  static const String removed = 'Removed from saved articles.';

  /// When Save could not be written.
  static const String saveFailed = 'The article could not be saved.';

  /// The filter that shows the saved articles.
  static const String savedFilter = 'Saved';

  /// No saved articles.
  static const String savedEmptyHeading = 'No saved articles';

  /// The line under [savedEmptyHeading].
  static const String savedEmptyText =
      'Save an article to read it later without a connection.';
}
