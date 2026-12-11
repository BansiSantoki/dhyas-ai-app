import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // Production Backend URL
  static const String productionBaseUrl = 'https://backend.nishitkansagara.com';

  static const String _baseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  @visibleForTesting
  static String? debugBaseUrlOverride;

  // static bool get _hasExplicitOverride =>
  //     (debugBaseUrlOverride ?? _baseUrlOverride).trim().isNotEmpty;

  static String get baseUrl {
    final override = (debugBaseUrlOverride ?? _baseUrlOverride).trim();

    final url = override.isNotEmpty
        ? override.replaceFirst(RegExp(r'/+$'), '')
        : productionBaseUrl;

    return _validateBaseUrl(url);
  }

  static List<String> get candidateBaseUrls => [baseUrl];

  static String _validateBaseUrl(String url) {
    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasAuthority || uri.scheme != 'https') {
      throw const FormatException(
        'A valid HTTPS Production API URL is required.',
      );
    }

    return url;
  }

  static String resolveMediaUrl(String pathOrUrl) {
    return resolveMediaUri(pathOrUrl).toString();
  }

  static Uri resolveMediaUri(String pathOrUrl) {
    final value = pathOrUrl.trim();
    if (value.isEmpty) {
      throw const FormatException('Media URL is empty.');
    }

    final parsed = Uri.tryParse(value);
    if (parsed == null) {
      throw const FormatException('Media URL is invalid.');
    }

    final baseUri = Uri.parse('$baseUrl/');
    final hasHttpScheme = parsed.scheme == 'http' || parsed.scheme == 'https';
    final hasHttpAuthority = parsed.hasAuthority && parsed.host.isNotEmpty;
    if (hasHttpScheme && !hasHttpAuthority) {
      throw const FormatException('Media URL has no hostname.');
    }

    if (hasHttpAuthority && _isLocalHost(parsed.host)) {
      if (!parsed.path.startsWith('/api/storage/')) {
        throw FormatException(
          'Media URL points to a local host: ${parsed.host}.',
        );
      }
      final pathAndQuery = parsed.toString().replaceFirst(
        RegExp(r'^(?:https?:)?//[^/]+', caseSensitive: false),
        '',
      );
      return baseUri.resolve(pathAndQuery);
    }

    if (hasHttpScheme) {
      if (parsed.scheme != 'https') {
        throw const FormatException('Insecure media URLs are not supported.');
      }
      return parsed;
    }
    if (parsed.scheme.isNotEmpty && !parsed.hasAuthority) {
      throw FormatException('Unsupported media URL scheme: ${parsed.scheme}.');
    }

    return baseUri.resolveUri(parsed);
  }

  static bool _isLocalHost(String host) {
    final normalizedHost = host.toLowerCase();
    return normalizedHost == 'localhost' ||
        normalizedHost == '127.0.0.1' ||
        normalizedHost == '::1' ||
        normalizedHost == '10.0.2.2';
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
