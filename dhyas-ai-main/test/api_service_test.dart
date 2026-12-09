import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dhyas_ai/config/api_config.dart';
import 'package:dhyas_ai/services/api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'customer dashboard safely maps optional and numeric backend fields',
    () async {
      final service = ApiService(
        client: MockClient((request) async {
          expect(request.method, 'GET');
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

  test('assets and stories use the real backend filters', () async {
    final service = ApiService(
      client: MockClient((request) async {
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

  test('customer not-found response stays an explicit API error', () async {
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

  test('customer timeout reports base URL and emulator loopback hint', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ApiConfig.debugBaseUrlOverride = 'http://10.0.2.2:3000';
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      ApiConfig.debugBaseUrlOverride = null;
    });

    final service = ApiService(
      client: MockClient((_) async => throw TimeoutException('timed out')),
    );

    final result = await service.fetchCustomerDashboard(
      identifier: '9876543210',
    );

    expect(result.success, isFalse);
    expect(result.message, contains(ApiConfig.baseUrl));
    expect(
      result.message,
      contains('10.0.2.2 only works on an Android emulator'),
    );
  });

  test(
    'Android tries USB loopback then LAN IP and remembers working URL',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      ApiConfig.resetResolvedBaseUrl();
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        ApiConfig.resetResolvedBaseUrl();
      });

      final requestedHosts = <String>[];
      final service = ApiService(
        client: MockClient((request) async {
          requestedHosts.add(request.url.host);
          if (request.url.host == '127.0.0.1') {
            throw const SocketException('Connection refused');
          }
          return http.Response(
            jsonEncode({
              'customer': {
                'id': 'client-999',
                'companyName': 'Dhyas AI Test Business',
                'whatsappNo': '+91 99999 99999',
              },
              'assets': [],
              'stories': [],
            }),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }),
      );

      final result = await service.fetchCustomerDashboard(
        identifier: '9999999999',
      );

      expect(result.success, isTrue);
      expect(requestedHosts, ['127.0.0.1', '192.168.1.11']);
      expect(ApiConfig.baseUrl, ApiConfig.defaultAndroidBaseUrl);
    },
  );

  test(
    'Android defaults to LAN IP and reports SocketException timeout clearly',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      ApiConfig.resetResolvedBaseUrl();
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        ApiConfig.resetResolvedBaseUrl();
      });

      expect(ApiConfig.baseUrl, ApiConfig.defaultAndroidBaseUrl);
      expect(ApiConfig.usesAndroidEmulatorLoopback, isFalse);

      final service = ApiService(
        client: MockClient(
          (_) async => throw const SocketException('Connection timed out'),
        ),
      );

      final result = await service.fetchCustomerDashboard(
        identifier: '9999999999',
      );

      expect(result.success, isFalse);
      expect(result.message, contains(ApiConfig.defaultAndroidUsbBaseUrl));
      expect(result.message, contains(ApiConfig.defaultAndroidBaseUrl));
      expect(result.message, contains('adb reverse tcp:3000 tcp:3000'));
    },
  );

  test('empty HTTP 200 response sets isEmptyBody without crashing', () async {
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
}
