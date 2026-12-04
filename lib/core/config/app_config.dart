/// Build-time configuration, injected with
/// `--dart-define-from-file=config/vee.json` (see `config/vee.example.json`).
///
/// Every value is optional. Features backed by an empty value stay off.
abstract final class AppConfig {
  /// Self-hosted Vee server: request relay, cloud sync, remote ad removal.
  static const String backendUrl = String.fromEnvironment('VEE_BACKEND_URL');

  /// API key sent to [backendUrl] as the `apikey` query parameter.
  static const String backendApiKey = String.fromEnvironment(
    'VEE_BACKEND_API_KEY',
  );

  /// Default danmu_api root (`http://host:port/TOKEN`); users can override it
  /// in settings.
  static const String danmakuApiUrl = String.fromEnvironment(
    'VEE_DANMAKU_API_URL',
  );

  /// JSON with the latest release, see `AppUpdate`.
  static const String appUpdateUrl = String.fromEnvironment(
    'VEE_APP_UPDATE_URL',
  );

  /// JSON with the remote notice, see `Notice`.
  static const String noticeUrl = String.fromEnvironment('VEE_NOTICE_URL');

  /// Douban frodo API key used by the built-in Douban hot lists.
  static const String doubanApiKey = String.fromEnvironment(
    'VEE_DOUBAN_API_KEY',
  );

  /// Optional. Fills Metacritic, and IMDb / 番茄 when WMDB has neither.
  static const String omdbApiKey = String.fromEnvironment('VEE_OMDB_API_KEY');

  /// Optional. Fills the TMDB score (the /10 mark beside 豆瓣 and IMDb).
  static const String tmdbApiKey = String.fromEnvironment('VEE_TMDB_API_KEY');

  /// Setup / resource-line guide page opened from the first-launch gate.
  /// Empty hides the guide button.
  static const String guideUrl = String.fromEnvironment('VEE_GUIDE_URL');
}
