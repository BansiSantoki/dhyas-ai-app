import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/app_models.dart';

class ApiService {
  static const String _sessionKey = 'dhyas_ai_session';
  final http.Client _client;
  final Dio _dio;

  ApiService({http.Client? client, Dio? dio})
    : _client = client ?? http.Client(),
      _dio = dio ?? Dio();

  Future<ApiResult<CustomerDashboardResponse>> fetchCustomerDashboard({
    required String identifier,
  }) async {
    final trimmedIdentifier = identifier.trim();
    if (trimmedIdentifier.isEmpty) {
      return const ApiResult(
        success: false,
        message: 'Enter a valid mobile number or customer ID.',
      );
    }

    return _getJson<CustomerDashboardResponse>(
      serviceName: 'Customer service',
      segments: const ['api', 'mobile', 'customer'],
      queryParameters: {'identifier': trimmedIdentifier},
      notFoundMessage: 'No customer account matches this mobile number.',
      parse: (json, statusCode) {
        try {
          final dashboard = CustomerDashboardResponse.fromJson(json);
          return ApiResult(
            success: true,
            statusCode: statusCode,
            message: 'Customer account loaded.',
            data: dashboard,
          );
        } on FormatException catch (error) {
          return ApiResult(
            success: false,
            statusCode: statusCode,
            message: 'Invalid customer response: ${error.message}',
          );
        }
      },
    );
  }

  Future<ApiResult<List<CustomerAsset>>> fetchAssets({
    required String clientId,
    String? mediaType,
    String? date,
  }) async {
    if (clientId.trim().isEmpty) {
      return const ApiResult(
        success: false,
        message: 'Customer ID is missing; assets cannot be loaded.',
      );
    }
    if (mediaType != null && mediaType != 'post' && mediaType != 'reel') {
      return const ApiResult(
        success: false,
        message: 'Unsupported asset type. Choose posts or reels.',
      );
    }

    final queryParameters = <String, String>{};
    if (mediaType != null) queryParameters['mediaType'] = mediaType;
    if (date != null && date.isNotEmpty) queryParameters['date'] = date;

    return _getJson<List<CustomerAsset>>(
      serviceName: 'Assets service',
      segments: ['api', 'clients', clientId, 'assets'],
      queryParameters: queryParameters,
      parse: (json, statusCode) {
        if (json['assets'] is! List) {
          return ApiResult(
            success: false,
            statusCode: statusCode,
            message: 'Assets service returned an invalid response.',
          );
        }

        final assets = (json['assets'] as List)
            .whereType<Map<String, dynamic>>()
            .map(CustomerAsset.fromJson)
            .toList(growable: false);
        return ApiResult(
          success: true,
          statusCode: statusCode,
          message: assets.isEmpty
              ? 'No assets are available.'
              : 'Assets loaded.',
          data: assets,
        );
      },
    );
  }

  Future<ApiResult<List<StoryItem>>> fetchStories({
    String option = 'All',
  }) async {
    const validOptions = {
      'All',
      'Last 7 Days',
      'Questions',
      'BirthDay',
      'Poll',
    };
    if (!validOptions.contains(option)) {
      return const ApiResult(
        success: false,
        message: 'Unsupported story filter.',
      );
    }

    return _getJson<List<StoryItem>>(
      serviceName: 'Stories service',
      segments: const ['api', 'stories'],
      queryParameters: option == 'All' ? null : {'option': option},
      parse: (json, statusCode) {
        if (json['stories'] is! List) {
          return ApiResult(
            success: false,
            statusCode: statusCode,
            message: 'Stories service returned an invalid response.',
          );
        }

        final stories = (json['stories'] as List)
            .whereType<Map<String, dynamic>>()
            .map(StoryItem.fromJson)
            .toList(growable: false);
        return ApiResult(
          success: true,
          statusCode: statusCode,
          message: stories.isEmpty
              ? 'No stories are available.'
              : 'Stories loaded.',
          data: stories,
        );
      },
    );
  }

  Future<ApiResult<T>> _getJson<T>({
    required String serviceName,
    required List<String> segments,
    Map<String, String>? queryParameters,
    String? notFoundMessage,
    required ApiResult<T> Function(Map<String, dynamic> json, int statusCode)
    parse,
  }) async {
    final candidates = ApiConfig.candidateBaseUrls;
    final perAttemptTimeout = candidates.length > 1
        ? ApiConfig.fallbackProbeTimeout
        : ApiConfig.timeout;
    Object? lastNetworkError;

    for (final candidateBaseUrl in candidates) {
      try {
        final response = await _client
            .get(
              _uri(
                segments,
                queryParameters: queryParameters,
                baseUrlOverride: candidateBaseUrl,
              ),
              headers: const {'Accept': 'application/json'},
            )
            .timeout(perAttemptTimeout);
        ApiConfig.rememberResolvedBaseUrl(candidateBaseUrl);

        final trimmedBody = response.body.trim();
        final decoded = _decodeJson(trimmedBody);

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            isEmptyBody: trimmedBody.isEmpty,
            message: _errorMessage(
              decoded,
              fallback: response.statusCode == 404 && notFoundMessage != null
                  ? notFoundMessage
                  : '$serviceName returned HTTP ${response.statusCode}.',
            ),
          );
        }

        if (trimmedBody.isEmpty) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            isEmptyBody: true,
            message:
                '$serviceName returned an empty response (HTTP ${response.statusCode}).',
          );
        }

        final json = _mapFromJson(decoded);
        if (json == null) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            message: '$serviceName returned an invalid response.',
          );
        }

        return parse(json, response.statusCode);
      } on TimeoutException catch (error) {
        lastNetworkError = error;
      } on http.ClientException catch (error) {
        lastNetworkError = error;
      } on SocketException catch (error) {
        lastNetworkError = error;
      } on FormatException catch (error) {
        return ApiResult(
          success: false,
          message: '$serviceName returned invalid JSON: ${error.message}',
        );
      }
    }

    return ApiResult(
      success: false,
      message: _networkFailureResultMessage(
        serviceName,
        lastNetworkError,
        candidates,
      ),
    );
  }

  Future<ApiResult<File>> downloadAsset({
    required String clientId,
    required CustomerAsset asset,
    void Function(int received, int total)? onProgress,
  }) async {
    if (clientId.isEmpty || asset.id.isEmpty) {
      return const ApiResult(
        success: false,
        message: 'Customer or asset ID is missing.',
      );
    }

    try {
      final fileName = _safeFileName(asset.outputFilename, fallback: asset.id);
      final savePath = _joinPath(
        (await getApplicationDocumentsDirectory()).path,
        fileName,
      );
      final uri = _uri([
        'api',
        'clients',
        clientId,
        'assets',
        asset.id,
        'download',
      ]);
      await _dio.download(
        uri.toString(),
        savePath,
        onReceiveProgress: onProgress,
        options: Options(
          connectTimeout: ApiConfig.timeout,
          receiveTimeout: ApiConfig.timeout,
          sendTimeout: ApiConfig.timeout,
        ),
      );
      return ApiResult(
        success: true,
        statusCode: 200,
        message: 'Saved $fileName.',
        data: File(savePath),
      );
    } on DioException catch (error) {
      return ApiResult(
        success: false,
        statusCode: error.response?.statusCode,
        message: _dioErrorMessage(error, 'Asset download failed.'),
      );
    } on FileSystemException catch (error) {
      return ApiResult(
        success: false,
        message: 'Unable to save the downloaded asset: ${error.message}',
      );
    } on PlatformException catch (error) {
      return ApiResult(
        success: false,
        message: 'Unable to access app storage: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      return ApiResult(
        success: false,
        message: 'App storage is unavailable: ${error.message}',
      );
    }
  }

  Future<ApiResult<File>> downloadAllAssets({
    required String clientId,
    required String separateId,
    String? mediaType,
    void Function(int received, int total)? onProgress,
  }) async {
    if (clientId.isEmpty) {
      return const ApiResult(
        success: false,
        message: 'Customer ID is missing; assets cannot be downloaded.',
      );
    }
    if (mediaType != null && mediaType != 'post' && mediaType != 'reel') {
      return const ApiResult(
        success: false,
        message: 'Unsupported asset type. Choose posts or reels.',
      );
    }

    try {
      final queryParameters = mediaType == null
          ? null
          : <String, String>{'mediaType': mediaType};
      final safeId = _safeFileName(separateId, fallback: clientId);
      final savePath = _joinPath(
        (await getApplicationDocumentsDirectory()).path,
        '${safeId.toLowerCase()}-assets.zip',
      );
      final uri = _uri([
        'api',
        'clients',
        clientId,
        'assets',
        'download',
      ], queryParameters: queryParameters);
      await _dio.download(
        uri.toString(),
        savePath,
        onReceiveProgress: onProgress,
        options: Options(
          connectTimeout: ApiConfig.timeout,
          receiveTimeout: ApiConfig.timeout,
          sendTimeout: ApiConfig.timeout,
        ),
      );
      return ApiResult(
        success: true,
        statusCode: 200,
        message: 'Assets ZIP downloaded.',
        data: File(savePath),
      );
    } on DioException catch (error) {
      return ApiResult(
        success: false,
        statusCode: error.response?.statusCode,
        message: _dioErrorMessage(error, 'ZIP download failed.'),
      );
    } on FileSystemException catch (error) {
      return ApiResult(
        success: false,
        message: 'Unable to save the ZIP file: ${error.message}',
      );
    } on PlatformException catch (error) {
      return ApiResult(
        success: false,
        message: 'Unable to access app storage: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      return ApiResult(
        success: false,
        message: 'App storage is unavailable: ${error.message}',
      );
    }
  }

  Uri _uri(
    List<String> segments, {
    Map<String, String>? queryParameters,
    String? baseUrlOverride,
  }) {
    final base = Uri.parse(baseUrlOverride ?? ApiConfig.baseUrl);
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        ...segments,
      ],
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters,
    );
  }

  dynamic _decodeJson(String body) {
    if (body.trim().isEmpty) return null;
    return jsonDecode(body);
  }

  Map<String, dynamic>? _mapFromJson(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    return null;
  }

  String _networkFailureResultMessage(
    String serviceName,
    Object? error,
    List<String> attemptedUrls,
  ) {
    if (error is TimeoutException) {
      return _timeoutMessage(serviceName, attemptedUrls: attemptedUrls);
    }
    final detail = switch (error) {
      http.ClientException e => e.message,
      SocketException e => e.message,
      _ => error?.toString() ?? 'Unknown network error',
    };
    return _networkErrorMessage(
      serviceName,
      detail,
      attemptedUrls: attemptedUrls,
    );
  }

  String _networkErrorMessage(
    String serviceName,
    String detail, {
    List<String>? attemptedUrls,
  }) {
    final normalized = detail.toLowerCase();
    if (normalized.contains('timed out') || normalized.contains('timeout')) {
      return _timeoutMessage(serviceName, attemptedUrls: attemptedUrls);
    }
    return 'Unable to reach $serviceName at ${ApiConfig.baseUrl}: $detail';
  }

  String _timeoutMessage(
    String serviceName, {
    List<String>? attemptedUrls,
  }) {
    final baseUrl = ApiConfig.baseUrl;
    if (ApiConfig.usesAndroidEmulatorLoopback) {
      return '$serviceName timed out reaching $baseUrl. '
          '10.0.2.2 only works on an Android emulator; on a physical phone, '
          'pass --dart-define=API_BASE_URL=<backend-url>.';
    }
    if (attemptedUrls != null && attemptedUrls.length > 1) {
      return '$serviceName timed out reaching ${attemptedUrls.join(', ')}. '
          'Connect the phone to the same Wi-Fi network as the backend or run '
          'adb reverse tcp:3000 tcp:3000 over USB.';
    }
    return '$serviceName timed out reaching $baseUrl. '
        'Check that the backend is running and reachable on the same network, '
        'or pass --dart-define=API_BASE_URL=<backend-url>.';
  }

  String _errorMessage(dynamic body, {required String fallback}) {
    final json = _mapFromJson(body);
    final message = json?['error'] ?? json?['message'];
    if (message == null || message.toString().trim().isEmpty) return fallback;
    return message.toString();
  }

  String _dioErrorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['error'] ?? data['message'];
      if (message != null && message.toString().trim().isEmpty == false) {
        return message.toString();
      }
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'The download timed out. Check your connection and try again.';
    }
    return fallback;
  }

  String _safeFileName(String name, {required String fallback}) {
    final candidate = name.trim().replaceAll(
      RegExp(r'[<>:"/\\|?*\x00-\x1F]'),
      '_',
    );
    return candidate.isEmpty || candidate == '.' || candidate == '..'
        ? fallback
        : candidate;
  }

  String _joinPath(String directory, String fileName) {
    return '$directory${Platform.pathSeparator}$fileName';
  }

  Future<void> saveSession(AppSessionData session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<AppSessionData?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSessionData.fromJson(decoded);
      }
    } on FormatException {
      await prefs.remove(_sessionKey);
    }
    return null;
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
