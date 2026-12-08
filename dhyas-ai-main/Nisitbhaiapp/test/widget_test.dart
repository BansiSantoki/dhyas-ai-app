import 'dart:convert';

import 'package:dhyas_ai/config/api_config.dart';
import 'package:dhyas_ai/main.dart';
import 'package:dhyas_ai/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Renders only dynamic API data across Login, Home, Details, and Profile',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockClient = MockClient((request) async {
      final url = request.url.toString();
      if (url == ApiConfig.loginUrl) {
        return http.Response(
          jsonEncode({
            'status': true,
            'data': {
              'mobileno': '9876543210',
              'cname': 'Acme Media',
              'business_name': 'Acme Solutions',
              'mcc': 'Advertising (7311)',
              'gstin': '27ACME1234K1Z9',
              'pan': 'ACME1234K',
              'email': 'hello@acme.test',
              'contact': '9988776655',
              'whatsapp': '9123456789',
              'package_status': 'Active',
              'start_date': '2026-01-01',
              'end_date': '2027-01-01',
              'address': '101 API Street',
              'website': 'www.acme.test',
            },
          }),
          200,
        );
      }
      if (url == ApiConfig.postsUrl) {
        return http.Response(
          jsonEncode({
            'posts': [
              {
                'date': '04 Dec 2026',
                'line1': 'LIVE API QUOTE',
                'line2': 'FETCHED FROM SERVER',
                'postpath': 'posts',
                'filename': 'post1.png',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('', 200);
    });

    final apiService = ApiService(client: mockClient);

    await tester.pumpWidget(DhyasAiApp(apiService: apiService));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.ensureVisible(find.text('Send OTP'));
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Auto-fill'));
    await tester.tap(find.text('Auto-fill'));
    await tester.pump();

    await tester.ensureVisible(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.tap(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.pumpAndSettle();

    // Home renders dynamic API values (not hardcoded trial values)
    expect(find.text('Acme Media'), findsAtLeastNWidgets(1));
    expect(find.text('04 Dec 2026'), findsOneWidget);
    expect(find.text('LIVE API QUOTE'), findsOneWidget);
    expect(find.text('dhyas trial'), findsNothing);

    // Switch to Details tab
    await tester.tap(find.image(const AssetImage('assets/images/tap1open.png')));
    await tester.pumpAndSettle();
    expect(find.text('9123456789'), findsOneWidget);
    expect(find.text('2026-01-01'), findsOneWidget);
    expect(find.text('2027-01-01'), findsOneWidget);

    // Switch to Profile tab
    await tester.tap(find.image(const AssetImage('assets/images/tap3open.png')));
    await tester.pumpAndSettle();
    expect(find.text('Acme Solutions'), findsOneWidget);
    expect(find.text('27ACME1234K1Z9'), findsOneWidget);
    expect(find.text('ACME1234K'), findsOneWidget);
    expect(find.text('hello@acme.test'), findsOneWidget);
  });

  testWidgets(
      'Shows empty API state and never shows hardcoded fallback data when API is empty',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final emptyClient = MockClient((request) async => http.Response('', 200));
    final apiService = ApiService(client: emptyClient);

    await tester.pumpWidget(DhyasAiApp(apiService: apiService));
    await tester.pumpAndSettle();

    // Skip to Home when API returns empty responses
    await tester.ensureVisible(find.text('Skip'));
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('No API Posts Available'), findsOneWidget);
    expect(find.text('Retry API'), findsOneWidget);
    expect(find.text('dhyas trial'), findsNothing);
    expect(find.text('27BSTPR3317K1Z2'), findsNothing);
  });

  testWidgets(
      'Play Store test number uses static OTP and completes review login flow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final emptyClient = MockClient((request) async => http.Response('', 200));
    final apiService = ApiService(client: emptyClient);

    await tester.pumpWidget(DhyasAiApp(apiService: apiService));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      ApiConfig.playStoreTestMobile,
    );
    await tester.ensureVisible(find.text('Send OTP'));
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    expect(
      find.text('Test Mode OTP: ${ApiConfig.playStoreTestOtp}'),
      findsAtLeastNWidgets(1),
    );

    // Wrong OTP should be rejected.
    await tester.enterText(find.byType(TextField), '000000');
    await tester.ensureVisible(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.tap(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid OTP. Please check and try again.'), findsOneWidget);

    // Static Play Store OTP should succeed and populate reviewer demo screens.
    await tester.enterText(
      find.byType(TextField),
      ApiConfig.playStoreTestOtp,
    );
    await tester.ensureVisible(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.tap(find.widgetWithText(InkWell, 'Verify OTP'));
    await tester.pumpAndSettle();

    expect(find.text('DHYAS.Ai Demo'), findsAtLeastNWidgets(1));
    expect(find.text('CONNECT. DISCOVER.'), findsOneWidget);

    await tester.tap(find.image(const AssetImage('assets/images/tap1open.png')));
    await tester.pumpAndSettle();
    expect(find.text(ApiConfig.playStoreTestMobile), findsAtLeastNWidgets(1));

    await tester.tap(find.image(const AssetImage('assets/images/tap3open.png')));
    await tester.pumpAndSettle();
    expect(find.text('DHYAS.Ai Review Business'), findsAtLeastNWidgets(1));
  });
}
