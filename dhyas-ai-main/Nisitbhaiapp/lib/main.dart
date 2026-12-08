import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_colors.dart';
import 'firebase_options.dart';
import 'models/app_models.dart';
import 'screens/login_screen.dart';
import 'screens/main_nav_screen.dart';
import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Allow app startup even if Firebase fails on unsupported desktop test hosts.
  }
  runApp(const DhyasAiApp());
}

class DhyasAiApp extends StatelessWidget {
  final ApiService? apiService;

  const DhyasAiApp({super.key, this.apiService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DHYAS.Ai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: AppColors.scaffoldBg,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        useMaterial3: true,
      ),
      home: _StartupGate(apiService: apiService),
    );
  }
}

class _StartupGate extends StatefulWidget {
  final ApiService? apiService;

  const _StartupGate({this.apiService});

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  late final Future<AppSessionData?> _sessionFuture = _apiService.loadSession();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppSessionData?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        final session = snapshot.data;
        if (session != null) {
          return MainNavScreen(
            initialSession: session,
            apiService: _apiService,
          );
        }
        return LoginScreen(apiService: _apiService);
      },
    );
  }
}
