import 'package:vee/core/config/app_config.dart';

/// The optional self-hosted server. When [isConfigured] is false, request
/// relay, cloud sync and remote ad removal are unavailable and callers fall
/// back to on-device behaviour.
abstract final class VeeBackend {
  static final String _base = _trimSlash(AppConfig.backendUrl.trim());

  static bool get isConfigured => _base.isNotEmpty;

  /// Absolute URL for an API [path] such as `/api/proxy`.
  static String endpoint(String path) => '$_base$path';

  /// Query parameters that authenticate a request.
  static Map<String, String> get auth => {'apikey': AppConfig.backendApiKey};

  /// Whether [uri] points at the backend itself (never relay to it).
  static bool isBackendHost(Uri uri) {
    if (!isConfigured) return false;
    final server = Uri.tryParse(_base);
    return server != null && server.host == uri.host;
  }

  static String _trimSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
