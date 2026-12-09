import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String defaultAndroidUsbBaseUrl = 'http://127.0.0.1:3000';
  static const String defaultAndroidBaseUrl = 'http://192.168.1.11:3000';
  static const String defaultAndroidEmulatorBaseUrl = 'http://10.0.2.2:3000';
  static const String defaultLocalhostBaseUrl = 'http://localhost:3000';

  static const String _baseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  @visibleForTesting
  static String? debugBaseUrlOverride;

  static String? _resolvedAndroidBaseUrl;

  @visibleForTesting
  static void resetResolvedBaseUrl() {
    _resolvedAndroidBaseUrl = null;
  }

  static void rememberResolvedBaseUrl(String url) {
    if (_hasExplicitOverride ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _resolvedAndroidBaseUrl = url;
  }

  static bool get _hasExplicitOverride =>
      (debugBaseUrlOverride ?? _baseUrlOverride).trim().isNotEmpty;

  static String get baseUrl {
    final override = (debugBaseUrlOverride ?? _baseUrlOverride).trim();
    final configuredUrl = override.isNotEmpty
        ? override.replaceFirst(RegExp(r'/+$'), '')
        : defaultTargetPlatform == TargetPlatform.android
        ? (_resolvedAndroidBaseUrl ?? defaultAndroidBaseUrl)
        : defaultLocalhostBaseUrl;
    return _validateBaseUrl(configuredUrl);
  }

  static List<String> get candidateBaseUrls {
    if (_hasExplicitOverride ||
        defaultTargetPlatform != TargetPlatform.android) {
      return [baseUrl];
    }

    final candidates = <String>[
      ?_resolvedAndroidBaseUrl,
      defaultAndroidUsbBaseUrl,
      defaultAndroidBaseUrl,
      defaultAndroidEmulatorBaseUrl,
    ];
    final unique = <String>[];
    for (final candidate in candidates) {
      final validated = _validateBaseUrl(candidate);
      if (!unique.contains(validated)) {
        unique.add(validated);
      }
    }
    return unique;
  }

  static String _validateBaseUrl(String configuredUrl) {
    final uri = Uri.tryParse(configuredUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException(
        'API_BASE_URL must be an absolute HTTP or HTTPS URL.',
      );
    }
    return configuredUrl;
  }

  static String resolveMediaUrl(String pathOrUrl) {
    final parsed = Uri.tryParse(pathOrUrl);
    if (parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return parsed.toString();
    }
    return Uri.parse('$baseUrl/').resolve(pathOrUrl).toString();
  }

  static bool get usesAndroidEmulatorLoopback {
    final uri = Uri.tryParse(baseUrl);
    return defaultTargetPlatform == TargetPlatform.android &&
        uri?.host == '10.0.2.2';
  }

  static const Duration timeout = Duration(seconds: 25);
  static const Duration fallbackProbeTimeout = Duration(seconds: 8);
}
