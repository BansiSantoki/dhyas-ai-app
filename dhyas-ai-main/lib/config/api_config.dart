
import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // Production Backend URL
  static const String productionBaseUrl =
      'https://nishitbhaifestiviyaapp.vercel.app';

  static const String _baseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  @visibleForTesting
  static String? debugBaseUrlOverride;

  // static bool get _hasExplicitOverride =>
  //     (debugBaseUrlOverride ?? _baseUrlOverride).trim().isNotEmpty;

  static String get baseUrl {
    final override =
        (debugBaseUrlOverride ?? _baseUrlOverride).trim();

    final url = override.isNotEmpty
        ? override.replaceFirst(RegExp(r'/+$'), '')
        : productionBaseUrl;

    return _validateBaseUrl(url);
  }

  static List<String> get candidateBaseUrls => [baseUrl];

  static String _validateBaseUrl(String url) {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.scheme != 'https') {
      throw const FormatException(
        'A valid HTTPS Production API URL is required.',
      );
    }

    return url;
  }

  static String resolveMediaUrl(String pathOrUrl) {
    final parsed = Uri.tryParse(pathOrUrl);

    if (parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return parsed.toString();
    }

    return Uri.parse('$baseUrl/').resolve(pathOrUrl).toString();
  }

  static bool get usesAndroidEmulatorLoopback => false;

  static void rememberResolvedBaseUrl(String url) {}

  @visibleForTesting
  static void resetResolvedBaseUrl() {
    debugBaseUrlOverride = null;
  }

  static const Duration timeout = Duration(seconds: 25);
  static const Duration fallbackProbeTimeout = Duration(seconds: 8);
}
