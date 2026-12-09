import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import 'chat_screen.dart';
import 'details_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class MainNavScreen extends StatefulWidget {
  final AppSessionData initialSession;
  final CustomerDashboardResponse? initialDashboard;
  final ApiService? apiService;

  const MainNavScreen({
    super.key,
    required this.initialSession,
    this.initialDashboard,
    this.apiService,
  });

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final FirebaseService _firebaseService = FirebaseService();
  late AppSessionData _session;
  CustomerDashboardResponse? _dashboard;
  List<CustomerAsset> _assets = const [];
  List<StoryItem> _stories = const [];
  bool _isLoadingPosts = true;
  bool _isLoadingStories = true;
  String? _postsError;
  String? _storiesError;
  String? _mediaTypeFilter;
  String? _dateFilter;
  String _storyOptionFilter = 'All';
  int _selectedIndex = 1; // 0 = Chat, 1 = Home (default), 2 = Profile

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _dashboard = widget.initialDashboard;
    _stories = widget.initialDashboard?.stories ?? const [];
    if (_dashboard != null) {
      _session = _dashboard!.customer.toSessionData(
        identifier: _session.mobileNo,
        fallback: _session,
      );
      _assets = _dashboard!.assets;
      _isLoadingPosts = false;
      _loadAssets();
    } else {
      _loadDashboard();
    }
    _loadStories();
  }

  Future<void> _loadDashboard() async {
    if (_session.isGuest) {
      setState(() {
        _isLoadingPosts = false;
        _postsError = null;
        _assets = const [];
        _dashboard = null;
      });
      return;
    }
    final identifier = _session.mobileNo.isNotEmpty
        ? _session.mobileNo
        : _session.customerId;
    if (identifier.isEmpty) {
      setState(() {
        _isLoadingPosts = false;
        _postsError = 'Customer information is missing. Please sign in again.';
      });
      return;
    }

    setState(() {
      _isLoadingPosts = true;
      _postsError = null;
    });

    final result = await _apiService.fetchCustomerDashboard(
      identifier: identifier,
    );
    if (!mounted) return;
    if (!result.success || result.data == null) {
      setState(() {
        _isLoadingPosts = false;
        _assets = const [];
        _postsError = result.message;
      });
      return;
    }

    final dashboard = result.data!;
    final nextSession = dashboard.customer.toSessionData(
      identifier: _session.mobileNo,
      fallback: _session,
    );
    await _apiService.saveSession(nextSession);
    if (!mounted) return;
    setState(() {
      _session = nextSession;
      _dashboard = dashboard;
      _assets = dashboard.assets;
      if (_stories.isEmpty) _stories = dashboard.stories;
      _postsError = null;
      _isLoadingPosts = false;
    });
    await _loadAssets();
  }

  Future<void> _loadAssets({bool showLoading = true}) async {
    final clientId = _session.customerId;
    if (_session.isGuest || clientId.isEmpty) return;
    if (showLoading && mounted) {
      setState(() {
        _isLoadingPosts = true;
        _postsError = null;
      });
    }
    final result = await _apiService.fetchAssets(
      clientId: clientId,
      mediaType: _mediaTypeFilter,
      date: _dateFilter,
    );
    if (!mounted) return;
    setState(() {
      _isLoadingPosts = false;
      if (result.success && result.data != null) {
        _assets = result.data!;
        _postsError = null;
      } else {
        if (_mediaTypeFilter != null || _dateFilter != null) {
          _assets = const [];
        }
        _postsError = result.message;
      }
    });
    if (!result.success) _showSnack(result.message);
  }

  Future<void> _loadStories() async {
    if (mounted) {
      setState(() {
        _isLoadingStories = true;
        _storiesError = null;
      });
    }
    final result = await _apiService.fetchStories(option: _storyOptionFilter);
    if (!mounted) return;
    setState(() {
      _isLoadingStories = false;
      if (result.success && result.data != null) {
        _stories = result.data!;
        _storiesError = null;
      } else {
        _storiesError = result.message;
      }
    });
  }

  Future<void> _refreshPosts() async {
    if (!_session.isGuest && _session.customerId.isEmpty) {
      await Future.wait([_loadDashboard(), _loadStories()]);
      return;
    }
    await Future.wait([_loadAssets(), _loadStories()]);
  }

  Future<void> _filterAssets(String? mediaType, String? date) async {
    setState(() {
      _mediaTypeFilter = mediaType;
      _dateFilter = date;
    });
    await _loadAssets();
  }

  Future<void> _filterStories(String option) async {
    setState(() => _storyOptionFilter = option);
    await _loadStories();
  }

  Future<void> _verifyNumber() async {
    await _loadDashboard();
    if (!mounted) return;
    _showSnack(_postsError ?? 'Customer information refreshed.');
  }

  Future<void> _logout() async {
    await _firebaseService.signOut();
    await _apiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginScreen(apiService: _apiService)),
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
            ChatScreen(
              session: _session,
              summary: _dashboard?.summary,
              onLogout: _logout,
              onOpenDetails: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      backgroundColor: AppColors.scaffoldBg,
                      body: SafeArea(
                        child: DetailsScreen(
                          session: _session,
                          onLogout: _logout,
                          onVerifyNumber: _verifyNumber,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            HomeScreen(
              session: _session,
              assets: _assets,
              summary: _dashboard?.summary,
              stories: _stories,
              isLoadingStories: _isLoadingStories,
              storiesErrorMessage: _storiesError,
              storyOptionFilter: _storyOptionFilter,
              isLoading: _isLoadingPosts,
              errorMessage: _postsError,
              apiService: _apiService,
              onLogout: _logout,
              onRefreshPosts: _refreshPosts,
              onFilterAssets: _filterAssets,
              onFilterStories: _filterStories,
            ),
            ProfileScreen(session: _session, onLogout: _logout),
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
                // CHAT TAB (Index 0)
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
