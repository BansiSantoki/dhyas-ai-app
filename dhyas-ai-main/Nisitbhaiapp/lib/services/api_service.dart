import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/app_models.dart';

class ApiService {
  static const String _sessionKey = 'dhyas_ai_session';
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<ApiResult<AppSessionData>> login({
    required String mobileNo,
  }) async {
    final result = await _loginFromServer(mobileNo);
    if (!result.success && ApiConfig.isPlayStoreTestMobile(mobileNo)) {
      return ApiResult(
        success: true,
        statusCode: result.statusCode ?? 200,
        message: 'Login successful',
        data: _playStoreTestSession(mobileNo),
      );
    }
    return result;
  }

  Future<ApiResult<AppSessionData>> _loginFromServer(String mobileNo) async {
    try {
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.loginUrl));
      request.fields['mobileno'] = mobileNo;
      request.fields['app_id'] = ApiConfig.appId;

      final streamed = await _client.send(request).timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);
      final body = response.body.trim();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            isEmptyBody: true,
            message:
                'Login API returned an empty response (0 bytes). Backend did not return user data.',
          );
        }

        final decoded = _tryDecodeJson(body);
        if (decoded is Map<String, dynamic>) {
          final okFlag = decoded['status'] ?? decoded['success'];
          final isFailed = okFlag == false ||
              okFlag == 0 ||
              okFlag == 'false' ||
              okFlag == 'error';
          if (isFailed) {
            return ApiResult(
              success: false,
              statusCode: response.statusCode,
              message: (decoded['message'] ?? 'Login failed').toString(),
            );
          }

          final session = AppSessionData.fromJson(
            decoded,
            fallback: AppSessionData(mobileNo: mobileNo),
          );
          return ApiResult(
            success: true,
            statusCode: response.statusCode,
            message: (decoded['message'] ?? 'Login successful').toString(),
            data: session,
          );
        }

        return ApiResult(
          success: false,
          statusCode: response.statusCode,
          message: 'Login API did not return valid JSON.',
        );
      }

      return ApiResult(
        success: false,
        statusCode: response.statusCode,
        message: 'Server returned HTTP ${response.statusCode}.',
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Network error: $e',
      );
    }
  }

  Future<ApiResult<AppSessionData>> verifyNumber({
    required String mobileNo,
    required String date,
    required String cname,
    AppSessionData fallback = const AppSessionData(),
  }) async {
    final result = await _verifyNumberFromServer(
      mobileNo: mobileNo,
      date: date,
      cname: cname,
      fallback: fallback,
    );
    if (!result.success && ApiConfig.isPlayStoreTestMobile(mobileNo)) {
      return ApiResult(
        success: true,
        statusCode: result.statusCode ?? 200,
        message: 'Number verified',
        data: fallback.hasAnyProfileData
            ? fallback
            : _playStoreTestSession(mobileNo),
      );
    }
    return result;
  }

  Future<ApiResult<AppSessionData>> _verifyNumberFromServer({
    required String mobileNo,
    required String date,
    required String cname,
    AppSessionData fallback = const AppSessionData(),
  }) async {
    try {
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.verifyNumberUrl));
      request.fields['mobileno'] = mobileNo;
      request.fields['date'] = date;
      request.fields['cname'] = cname;

      final streamed = await _client.send(request).timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);
      final body = response.body.trim();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            isEmptyBody: true,
            message:
                'Verify Number API returned an empty response (0 bytes). Backend did not return verification data.',
          );
        }

        final decoded = _tryDecodeJson(body);
        if (decoded is Map<String, dynamic>) {
          final okFlag = decoded['status'] ?? decoded['success'];
          final isFailed = okFlag == false ||
              okFlag == 0 ||
              okFlag == 'false' ||
              okFlag == 'error';
          if (isFailed) {
            return ApiResult(
              success: false,
              statusCode: response.statusCode,
              message: (decoded['message'] ?? 'Verification failed').toString(),
            );
          }

          return ApiResult(
            success: true,
            statusCode: response.statusCode,
            message: (decoded['message'] ?? 'Number verified').toString(),
            data: AppSessionData.fromJson(decoded, fallback: fallback),
          );
        }

        return ApiResult(
          success: false,
          statusCode: response.statusCode,
          message: 'Verify Number API did not return valid JSON.',
        );
      }

      return ApiResult(
        success: false,
        statusCode: response.statusCode,
        message: 'Verify Number returned HTTP ${response.statusCode}.',
      );
    } catch (e) {
      return ApiResult(success: false, message: 'Network error: $e');
    }
  }

  Future<ApiResult<List<PosterItem>>> fetchPosts({
    required String mobileNo,
  }) async {
    final result = await _fetchPostsFromServer(mobileNo);
    if ((!result.success || (result.data?.isEmpty ?? true)) &&
        ApiConfig.isPlayStoreTestMobile(mobileNo)) {
      final posts = _playStoreTestPosts();
      return ApiResult(
        success: true,
        statusCode: result.statusCode ?? 200,
        message: 'Loaded ${posts.length} post(s) for review account.',
        data: posts,
      );
    }
    return result;
  }

  Future<ApiResult<List<PosterItem>>> _fetchPostsFromServer(
    String mobileNo,
  ) async {
    try {
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.postsUrl));
      request.fields['mobileno'] = mobileNo;
      request.fields['app_id'] = ApiConfig.appId;

      final streamed = await _client.send(request).timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);
      final body = response.body.trim();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) {
          return ApiResult(
            success: false,
            statusCode: response.statusCode,
            isEmptyBody: true,
            message: 'Posts API returned an empty response (0 bytes).',
            data: const [],
          );
        }

        final decoded = _tryDecodeJson(body);
        final List<dynamic>? rawList = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                ? (decoded['posts'] as List? ?? decoded['data'] as List?)
                : null);

        if (rawList != null) {
          final posts = rawList
              .whereType<Map<String, dynamic>>()
              .map(PosterItem.fromJson)
              .toList();
          return ApiResult(
            success: true,
            statusCode: response.statusCode,
            message: posts.isEmpty
                ? 'API returned 0 posts.'
                : 'Loaded ${posts.length} post(s) from API.',
            data: posts,
          );
        }

        return ApiResult(
          success: false,
          statusCode: response.statusCode,
          message:
              'Posts API (${ApiConfig.postsUrl}) did not return JSON data. Please configure the real Posts API URL.',
          data: const [],
        );
      }

      return ApiResult(
        success: false,
        statusCode: response.statusCode,
        message: 'Posts API returned HTTP ${response.statusCode}.',
        data: const [],
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Posts request error: $e',
        data: const [],
      );
    }
  }

  AppSessionData _playStoreTestSession(String mobileNo) {
    return AppSessionData(
      mobileNo: mobileNo,
      companyName: 'DHYAS.Ai Demo',
      businessName: 'DHYAS.Ai Review Business',
      mcc: 'Advertising Services (7311)',
      gstin: '27AABCU9603R1ZM',
      pan: 'AABCU9603R',
      email: 'support@dhyas.ai',
      contact: mobileNo,
      whatsappNumber: mobileNo,
      packageStatus: 'Active',
      startDate: '2026-01-01',
      endDate: '2027-01-01',
      address: 'DHYAS.Ai Digital Studio, Ahmedabad',
      website: 'www.dhyas.ai',
    );
  }

  List<PosterItem> _playStoreTestPosts() {
    return const [
      PosterItem(
        dateLabel: 'Today',
        line1Red: 'CONNECT. DISCOVER.',
        line2Dark: 'EXPERIENCE DIGITAL',
        line3Dark: 'GROWTH WITH',
        line4Red: 'DHYAS.Ai',
        postPath: 'demo',
        filename: 'demo_poster_1.png',
      ),
      PosterItem(
        dateLabel: 'Featured',
        line1Red: 'DAILY CREATIVE',
        line2Dark: 'BUSINESS POSTERS',
        line3Dark: 'READY TO SHARE',
        line4Red: 'INSTANTLY',
        postPath: 'demo',
        filename: 'demo_poster_2.png',
      ),
    ];
  }

  Future<ApiResult<void>> downloadSinglePost({
    required String postPath,
    required String filename,
  }) async {
    final segment = [postPath, filename].where((e) => e.isNotEmpty).join(' ');
    final url =
        '${ApiConfig.singlePostDownloadBaseUrl}${Uri.encodeComponent(segment)}';
    return _triggerPostAction(url, 'Single post download');
  }

  Future<ApiResult<void>> downloadAllPosts({
    required String postPath,
    required String postName,
  }) async {
    final segment = [postPath, postName].where((e) => e.isNotEmpty).join(' ');
    final url =
        '${ApiConfig.downloadAllPostsBaseUrl}${Uri.encodeComponent(segment)}';
    return _triggerPostAction(url, 'Download all posts');
  }

  Future<ApiResult<void>> _triggerPostAction(String url, String label) async {
    try {
      final response =
          await _client.post(Uri.parse(url)).timeout(ApiConfig.timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResult(
          success: true,
          statusCode: response.statusCode,
          message: '$label completed.',
        );
      }
      return ApiResult(
        success: false,
        statusCode: response.statusCode,
        message:
            '$label endpoint returned HTTP ${response.statusCode}. Update the API URL in ApiConfig.',
      );
    } catch (e) {
      return ApiResult(success: false, message: '$label error: $e');
    }
  }

  dynamic _tryDecodeJson(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(AppSessionData session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<AppSessionData?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = _tryDecodeJson(raw);
    if (decoded is Map<String, dynamic>) {
      return AppSessionData.fromJson(decoded);
    }
    return null;
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
