import 'dart:convert';
import 'dart:io';

import 'package:dhyas_ai/config/api_config.dart';
import 'package:dhyas_ai/main.dart';
import 'package:dhyas_ai/services/api_service.dart';
import 'package:dhyas_ai/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Firebase initialization error blocks OTP requests', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final phoneAuthService = _FakePhoneAuthService();

    await tester.pumpWidget(
      DhyasAiApp(
        apiService: ApiService(
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        phoneAuthService: phoneAuthService,
        firebaseInitializationError: 'Firebase initialization failed [invalid-app-options]: Invalid Firebase options.',
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('[invalid-app-options]'), findsOneWidget);
    expect(phoneAuthService.sendOtpCount, 0);
    expect(find.text('OTP sent successfully.'), findsNothing);
  });

  testWidgets('phone auth failure is shown without a success state', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final phoneAuthService = _FakePhoneAuthService(
      sendError: 'Firebase Auth error [quota-exceeded]: SMS quota exceeded.',
    );
    await tester.pumpWidget(
      DhyasAiApp(
        apiService: ApiService(
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        phoneAuthService: phoneAuthService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('[quota-exceeded]'), findsOneWidget);
    expect(find.text('OTP sent successfully.'), findsNothing);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(phoneAuthService.sendOtpCount, 1);
  });

  testWidgets(
    'Firebase OTP login loads backend customer, assets, and profile data',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var assetRequestCount = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/mobile/customer' &&
            request.url.queryParameters['identifier'] == '9876543210') {
          return http.Response(
            jsonEncode(_customerResponse()),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/clients/client-123/assets') {
          assetRequestCount++;
          return http.Response(
            jsonEncode({
              'assets': [_assetResponse()],
            }),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/stories') {
          return http.Response(
            jsonEncode({
              'stories': [
                {
                  'id': 'story-1',
                  'option': 'Questions',
                  'mediaUrl': '',
                  'storyText': 'Which festival template do you want next?',
                  'createdAt': '2026-12-08T04:00:00.000Z',
                },
              ],
            }),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({'error': 'Unexpected request: ${request.url}'}),
          404,
          headers: const {'content-type': 'application/json'},
        );
      });

      final apiService = ApiService(client: mockClient);
      final phoneAuthService = _FakePhoneAuthService();
      await tester.pumpWidget(
        DhyasAiApp(apiService: apiService, phoneAuthService: phoneAuthService),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '9876543210');
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Verify OTP'), findsWidgets);

      await tester.enterText(find.byType(TextField).first, '654321');
      await tester.tap(find.text('Verify OTP').last);
      await tester.pumpAndSettle();

      expect(phoneAuthService.sendOtpCount, 1);
      expect(phoneAuthService.verifyOtpCount, 1);
      expect(find.text('Aarav Patel'), findsAtLeastNWidgets(1));
      expect(assetRequestCount, 1);
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(
        find.text('Your 1 assets for 2026-12-08 are ready to download.'),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.text('Notifications'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Daily Stories'), findsNothing);
      expect(
        find.text('Which festival template do you want next?'),
        findsNothing,
      );

      await tester.tap(
        find.image(const AssetImage('assets/images/tap1open.png')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Business Profile'), findsOneWidget);
      expect(find.text('Business Name'), findsOneWidget);
      expect(find.text('Aarav Jewelcraft Pvt Ltd'), findsOneWidget);
      expect(find.text('Merchant Category Code (MCC)'), findsOneWidget);
      await tester.tap(find.text('Aarav Patel'));
      await tester.pumpAndSettle();
      expect(find.text('+91 98250 11420'), findsOneWidget);
      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.text('2026-12-01'), findsOneWidget);
      expect(find.text('2027-11-30'), findsOneWidget);
      Navigator.of(tester.element(find.text('Aarav Patel'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(
        find.image(const AssetImage('assets/images/tap3open.png')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aarav Jewelcraft Pvt Ltd'), findsOneWidget);
      expect(find.text('black'), findsOneWidget);
      expect(find.text('Whatsapp no.:'), findsOneWidget);
      expect(find.text('+91 98250 11420'), findsOneWidget);
      expect(find.text('01/12/2026'), findsOneWidget);
      expect(find.text('30/11/2027'), findsOneWidget);
      expect(find.text('Contact'), findsOneWidget);
    },
  );

  testWidgets(
    'international Indian number uses Firebase OTP before customer login',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var customerIdentifier = '';
      final apiService = ApiService(
        client: MockClient((request) async {
          if (request.url.path == '/api/mobile/customer') {
            customerIdentifier = request.url.queryParameters['identifier']!;
            return http.Response(
              jsonEncode(_customerResponse()),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/clients/client-123/assets') {
            return http.Response(
              jsonEncode({
                'assets': [_assetResponse()],
              }),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/stories') {
            return http.Response(
              jsonEncode({'stories': []}),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        }),
      );
      final phoneAuthService = _FakePhoneAuthService();

      await tester.pumpWidget(
        DhyasAiApp(apiService: apiService, phoneAuthService: phoneAuthService),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '918888427057');
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Verify OTP'), findsWidgets);
      expect(phoneAuthService.sendOtpCount, 1);
      expect(phoneAuthService.sentMobileNo, '8888427057');
      expect(customerIdentifier, isEmpty);

      await tester.enterText(find.byType(TextField).first, '654321');
      await tester.tap(find.text('Verify OTP').last);
      await tester.pumpAndSettle();

      expect(phoneAuthService.verifyOtpCount, 1);
      expect(customerIdentifier, '8888427057');
      expect(find.text('Aarav Patel'), findsAtLeastNWidgets(1));
      final session = await apiService.loadSession();
      expect(session?.mobileNo, '8888427057');
      expect(session?.customerId, 'client-123');
      expect(session?.companyName, 'Aarav Jewelcraft Pvt Ltd');
    },
  );

  testWidgets(
    'Guest login remains available without calling customer-only endpoints',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var requestCount = 0;
      var customerRequestCount = 0;
      final apiService = ApiService(
        client: MockClient((request) async {
          requestCount++;
          if (request.url.path == '/api/mobile/customer' ||
              request.url.path.startsWith('/api/clients/')) {
            customerRequestCount++;
          }
          if (request.url.path == '/api/stories') {
            return http.Response(
              jsonEncode({'stories': []}),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        }),
      );
      await tester.pumpWidget(
        DhyasAiApp(
          apiService: apiService,
          phoneAuthService: _FakePhoneAuthService(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Guest Mode'), findsOneWidget);
      expect(find.text('No API Assets Available'), findsOneWidget);
      expect(customerRequestCount, 0);
      expect(requestCount, 1);
    },
  );

  testWidgets(
    'retry after backend failure does not re-verify already verified OTP',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      ApiConfig.resetResolvedBaseUrl();
      addTearDown(() {
        ApiConfig.resetResolvedBaseUrl();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var failCustomerRequest = true;
      var customerAttempts = 0;
      final apiService = ApiService(
        client: MockClient((request) async {
          if (request.url.path == '/api/mobile/customer') {
            customerAttempts++;
            if (failCustomerRequest) {
              throw const SocketException('Connection timed out');
            }
            return http.Response(
              jsonEncode(_customerResponse()),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/clients/client-123/assets') {
            return http.Response(
              jsonEncode({
                'assets': [_assetResponse()],
              }),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/stories') {
            return http.Response(
              jsonEncode({'stories': []}),
              200,
              headers: const {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        }),
      );
      final phoneAuthService = _FakePhoneAuthService();

      await tester.pumpWidget(
        DhyasAiApp(apiService: apiService, phoneAuthService: phoneAuthService),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '9999999999');
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '654321');
      await tester.tap(find.text('Verify OTP').last);
      await tester.pumpAndSettle();

      expect(phoneAuthService.verifyOtpCount, 1);
      expect(find.textContaining('timed out reaching'), findsOneWidget);

      failCustomerRequest = false;
      await tester.tap(find.text('Verify OTP').last);
      await tester.pumpAndSettle();

      expect(phoneAuthService.verifyOtpCount, 1);
      expect(customerAttempts, greaterThan(1));
      expect(find.text('Aarav Patel'), findsAtLeastNWidgets(1));
    },
  );
}

Map<String, dynamic> _customerResponse() => {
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
    'assetCount': 1,
  },
  'summary': {
    'batchDate': '2026-12-08',
    'todayCount': 1,
    'totalAssets': 1,
    'hasNewAssets': true,
    'notificationText': 'Your 1 assets for 2026-12-08 are ready to download.',
  },
  'downloadAllZipUrl':
      'http://localhost:3000/api/clients/client-123/assets/download',
  'assets': [_assetResponse()],
  'stories': [],
};

Map<String, dynamic> _assetResponse() => {
  'id': 'asset-1',
  'clientId': 'client-123',
  'jobId': 'job-1',
  'mediaType': 'post',
  'category': 'black',
  'batchDate': '2026-12-08',
  'sourceFilename': 'festival.png',
  'outputFilename': 'output_blk-01.png',
  'assetUrl': '',
  'previewUrl': '',
  'downloadUrl': '',
  'width': 1080,
  'height': 1080,
  'fileSize': 1024,
  'createdAt': '2026-12-08T05:10:00.000Z',
};

class _FakePhoneAuthService implements PhoneAuthService {
  final String? sendError;

  _FakePhoneAuthService({this.sendError});

  int sendOtpCount = 0;
  int verifyOtpCount = 0;
  String? sentMobileNo;

  @override
  Future<void> sendOtp({
    required String mobileNo,
    int? resendToken,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(String verificationId, int? forceResendingToken)
    onCodeSent,
    required void Function(String message) onFailed,
    required void Function(String verificationId) onTimeout,
  }) async {
    sendOtpCount++;
    sentMobileNo = mobileNo;
    if (sendError case final message?) {
      onFailed(message);
      return;
    }
    onCodeSent('test-verification-id', null);
  }

  @override
  Future<void> verifyOtpCode({
    required String verificationId,
    required String smsCode,
  }) async {
    verifyOtpCount++;
    if (smsCode != '654321') throw Exception('Invalid Firebase OTP.');
  }

  @override
  Future<void> signOut() async {}
}
