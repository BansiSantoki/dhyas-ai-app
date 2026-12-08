import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import 'details_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class MainNavScreen extends StatefulWidget {
  final AppSessionData initialSession;
  final ApiService? apiService;

  const MainNavScreen({
    super.key,
    required this.initialSession,
    this.apiService,
  });

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final FirebaseService _firebaseService = FirebaseService();
  late AppSessionData _session;
  List<PosterItem> _slides = const [];
  bool _isLoadingPosts = true;
  String? _postsError;
  int _selectedIndex = 1; // 0 = Details, 1 = Home (default), 2 = Profile

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _loadAllFromApi();
  }

  Future<void> _loadAllFromApi() async {
    setState(() {
      _isLoadingPosts = true;
      _postsError = null;
    });

    AppSessionData nextSession = _session;
    if (nextSession.mobileNo.isNotEmpty) {
      final loginRes = await _apiService.login(mobileNo: nextSession.mobileNo);
      if (loginRes.success && loginRes.data != null) {
        nextSession = loginRes.data!;
        await _apiService.saveSession(nextSession);
      }
    }

    final postsRes = await _apiService.fetchPosts(mobileNo: nextSession.mobileNo);
    if (!mounted) return;
    setState(() {
      _session = nextSession;
      _isLoadingPosts = false;
      if (postsRes.success && postsRes.data != null) {
        _slides = postsRes.data!;
        _postsError = null;
      } else {
        _slides = const [];
        _postsError = postsRes.message;
      }
    });
  }

  Future<void> _refreshPosts() async {
    final res = await _apiService.fetchPosts(mobileNo: _session.mobileNo);
    if (!mounted) return;
    setState(() {
      if (res.success && res.data != null) {
        _slides = res.data!;
        _postsError = null;
      } else {
        _slides = const [];
        _postsError = res.message;
      }
    });
    _showSnack(res.message);
  }

  Future<void> _verifyNumber() async {
    final res = await _apiService.verifyNumber(
      mobileNo: _session.whatsappNumber.isNotEmpty
          ? _session.whatsappNumber
          : _session.mobileNo,
      date: _session.startDate,
      cname: _session.companyName,
      fallback: _session,
    );
    if (!mounted) return;
    if (res.success && res.data != null) {
      setState(() => _session = res.data!);
      await _apiService.saveSession(_session);
    }
    _showSnack(res.message);
  }

  Future<void> _logout() async {
    await _firebaseService.signOut();
    await _apiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginScreen(apiService: _apiService),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            DetailsScreen(
              session: _session,
              onLogout: _logout,
              onVerifyNumber: _verifyNumber,
            ),
            HomeScreen(
              session: _session,
              slides: _slides,
              isLoading: _isLoadingPosts,
              errorMessage: _postsError,
              apiService: _apiService,
              onLogout: _logout,
              onRefreshPosts: _refreshPosts,
            ),
            ProfileScreen(
              session: _session,
              onLogout: _logout,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              offset: const Offset(0, -3),
              blurRadius: 12,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                // DETAILS TAB (Index 0)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          _selectedIndex == 0
                              ? 'assets/images/tap1close.png'
                              : 'assets/images/tap1open.png',
                          width: 28,
                          height: 28,
                        ),
                        if (_selectedIndex == 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: 45,
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // HOME TAB (Index 1)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = 1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Image.asset(
                        'assets/images/mainlogo.png',
                        width: 103,
                        height: 33,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                // PROFILE TAB (Index 2)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          _selectedIndex == 2
                              ? 'assets/images/tap3close.png'
                              : 'assets/images/tap3open.png',
                          width: 28,
                          height: 28,
                        ),
                        if (_selectedIndex == 2) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: 32,
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
