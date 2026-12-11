import 'dart:async';
import 'dart:convert';

import 'package:dhyas_ai/config/api_config.dart';
import 'package:dhyas_ai/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String productionUrl = 'https://backend.nishitkansagara.com';

void main() {
  setUp(() {
    ApiConfig.debugBaseUrlOverride = productionUrl;
  });

  tearDown(() {
    ApiConfig.debugBaseUrlOverride = null;
  });

  test('Production API URL is configured correctly', () {
    expect(ApiConfig.baseUrl, productionUrl);
    expect(ApiConfig.candidateBaseUrls, [productionUrl]);
    expect(ApiConfig.usesAndroidEmulatorLoopback, isFalse);
  });

  test(
    'customer dashboard safely maps optional and numeric backend fields',
    () async {
      final service = ApiService(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.host, 'backend.nishitkansagara.com');
          expect(request.url.path, '/api/mobile/customer');
          expect(request.url.queryParameters['identifier'], '+91 98250 11420');

          return http.Response(
            jsonEncode({
              'customer': {
                'id': 'client-123',
                'globalId': 'FF-001',
                'separateId': 'BLK-01',
                'category': 'black',
                'companyName': 'Aarav Jewelcraft Pvt Ltd',
                'personName': 'Aarav Patel',
                'whatsappNo': '+91 98250 11420',
                'startDate': '2026-12-01',
                'endDate': '2027-11-30',
              },
              'summary': {
                'batchDate': '2026-12-08',
                'todayCount': '2',
                'totalAssets': 2.0,
                'hasNewAssets': true,
                'notificationText': 'Two assets are ready.',
              },
              'assets': [
                {
                  'id': 'asset-1',
                  'clientId': 'client-123',
                  'mediaType': 'post',
                  'batchDate': '2026-12-08',
                  'outputFilename': 'post.png',
                  'assetUrl': '/api/storage/assets/post.png',
                  'width': '1080',
                  'height': 1080,
                },
              ],
              'stories': [
                {
                  'id': 'story-1',
                  'option': 'Questions',
                  'mediaUrl': '/api/storage/stories/question.png',
                  'storyText': 'What would you like to see next?',
                  'createdAt': '2026-12-08T05:10:00.000Z',
                },
              ],
            }),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }),
      );

      final result = await service.fetchCustomerDashboard(
        identifier: '+91 98250 11420',
      );

      expect(result.success, isTrue);

      final dashboard = result.data!;

      expect(dashboard.customer.id, 'client-123');
      expect(dashboard.summary.todayCount, 2);
      expect(dashboard.summary.totalAssets, 2);
      expect(dashboard.assets.single.width, 1080);
      expect(dashboard.assets.single.outputFilename, 'post.png');

      expect(
        dashboard.assets.single.previewUrl,
        '/api/storage/assets/post.png',
      );

      expect(
        dashboard.stories.single.storyText,
        'What would you like to see next?',
      );
    },
  );

  test('assets and stories use backend filters', () async {
    final service = ApiService(
      client: MockClient((request) async {
        expect(request.url.host, 'backend.nishitkansagara.com');

        if (request.url.path == '/api/clients/client-123/assets') {
          expect(request.url.queryParameters, {
            'mediaType': 'reel',
            'date': '2026-12-08',
          });

          return http.Response(
            jsonEncode({
              'assets': [
                {
                  'id': 'reel-1',
                  'clientId': 'client-123',
                  'mediaType': 'reel',
                  'outputFilename': 'reel.mp4',
                  'previewUrl': '/api/storage/assets/reel.mp4',
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/stories') {
          expect(request.url.queryParameters, {'option': 'Questions'});

          return http.Response(
            jsonEncode({
              'stories': [
                {
                  'id': 'story-1',
                  'option': 'Questions',
                  'storyText': 'Pick a design.',
                  'mediaUrl': '',
                },
              ],
            }),
            200,
          );
        }

        return http.Response('', 404);
      }),
    );

    final assets = await service.fetchAssets(
      clientId: 'client-123',
      mediaType: 'reel',
      date: '2026-12-08',
    );

    final stories = await service.fetchStories(option: 'Questions');

    expect(assets.success, isTrue);
    expect(assets.data!.single.mediaType, 'reel');

    expect(stories.success, isTrue);
    expect(stories.data!.single.option, 'Questions');
  });

  test('customer not found returns explicit API error', () async {
    final service = ApiService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Customer not found.'}),
          404,
          headers: const {'content-type': 'application/json'},
        ),
      ),
    );

    final result = await service.fetchCustomerDashboard(
      identifier: '0000000000',
    );

    expect(result.success, isFalse);
    expect(result.statusCode, 404);
    expect(result.message, 'Customer not found.');
  });

  test('Production API timeout is handled safely', () async {
    final service = ApiService(
      client: MockClient(
        (_) async => throw TimeoutException('Request timed out'),
      ),
    );

    final result = await service.fetchCustomerDashboard(
      identifier: '9999999999',
    );

    expect(result.success, isFalse);
    expect(result.message, isNotEmpty);
  });

  test('empty HTTP 200 response does not crash the application', () async {
    final service = ApiService(
      client: MockClient((_) async => http.Response('', 200)),
    );

    final result = await service.fetchCustomerDashboard(
      identifier: '9999999999',
    );

    expect(result.success, isFalse);
    expect(result.statusCode, 200);
    expect(result.isEmptyBody, isTrue);
    expect(result.message, contains('empty response'));
  });

  test('production media URLs are resolved correctly', () {
    expect(
      ApiConfig.resolveMediaUrl('/api/storage/assets/post.png'),
      '$productionUrl/api/storage/assets/post.png',
    );

    expect(
      ApiConfig.resolveMediaUrl('https://cdn.example.com/post.png'),
      'https://cdn.example.com/post.png',
    );
  });

  test('media URLs preserve encoding and signed query parameters', () {
    expect(
      ApiConfig.resolveMediaUrl(
        '/api/storage/assets/reel file.mp4?signature=a%2Fb',
      ),
      '$productionUrl/api/storage/assets/reel%20file.mp4?signature=a%2Fb',
    );
    expect(
      ApiConfig.resolveMediaUrl(
        'https://cdn.example.com/reel%20file.mp4?signature=a%2Fb',
      ),
      'https://cdn.example.com/reel%20file.mp4?signature=a%2Fb',
    );
  });

  test('local storage URLs resolve through the configured backend', () {
    expect(
      ApiConfig.resolveMediaUrl(
        'http://localhost:3000/api/storage/assets/reel.mp4?signature=abc',
      ),
      '$productionUrl/api/storage/assets/reel.mp4?signature=abc',
    );
    expect(
      ApiConfig.resolveMediaUrl('//127.0.0.1/api/storage/assets/reel.mp4'),
      '$productionUrl/api/storage/assets/reel.mp4',
    );
    expect(
      () => ApiConfig.resolveMediaUrl('http://localhost:3000/reel.mp4'),
      throwsFormatException,
    );
    expect(
      () => ApiConfig.resolveMediaUrl('http://cdn.example.com/reel.mp4'),
      throwsFormatException,
    );
    expect(() => ApiConfig.resolveMediaUrl('   '), throwsFormatException);
  });
}
