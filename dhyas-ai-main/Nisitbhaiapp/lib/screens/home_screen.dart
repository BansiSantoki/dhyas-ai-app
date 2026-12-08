import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../widgets/app_header.dart';

class HomeScreen extends StatefulWidget {
  final AppSessionData session;
  final List<PosterItem> slides;
  final bool isLoading;
  final String? errorMessage;
  final ApiService apiService;
  final VoidCallback onLogout;
  final Future<void> Function() onRefreshPosts;

  const HomeScreen({
    super.key,
    required this.session,
    required this.slides,
    required this.isLoading,
    required this.errorMessage,
    required this.apiService,
    required this.onLogout,
    required this.onRefreshPosts,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final PageController _pageController;
  int _currentSlide = 0;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentSlide >= widget.slides.length && widget.slides.isNotEmpty) {
      _currentSlide = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  PosterItem? get _activeSlide {
    if (widget.slides.isEmpty) return null;
    final safeIndex = _currentSlide.clamp(0, widget.slides.length - 1);
    return widget.slides[safeIndex];
  }

  Future<void> _downloadSingleSlide() async {
    final slide = _activeSlide;
    if (slide == null) {
      _showSnack('No post available from API to download.');
      return;
    }
    setState(() => _isBusy = true);
    final res = await widget.apiService.downloadSinglePost(
      postPath: slide.postPath,
      filename: slide.filename,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _showSnack(res.message);
  }

  Future<void> _downloadAllSlides() async {
    final slide = _activeSlide;
    if (slide == null) {
      _showSnack('No posts available from API to download.');
      return;
    }
    setState(() => _isBusy = true);
    final res = await widget.apiService.downloadAllPosts(
      postPath: slide.postPath,
      postName: slide.filename,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _showSnack(res.message);
  }

  Future<void> _shareCurrentSlide() async {
    final slide = _activeSlide;
    if (slide == null) {
      _showSnack('No post available from API to share.');
      return;
    }
    final parts = [
      slide.line1Red,
      slide.line2Dark,
      slide.line3Dark,
      slide.line4Red,
      if (widget.session.contact.isNotEmpty) 'Contact: ${widget.session.contact}',
      if (widget.session.website.isNotEmpty) widget.session.website,
    ].where((e) => e.isNotEmpty).join('\n');

    await Clipboard.setData(
      ClipboardData(text: parts.isEmpty ? (slide.imageUrl ?? slide.filename) : parts),
    );
    if (!mounted) return;
    _showSnack('Post details copied for sharing.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final slides = widget.slides;
    final active = _activeSlide;
    final headerTitle = widget.session.companyName.isNotEmpty
        ? widget.session.companyName
        : (widget.session.mobileNo.isNotEmpty
            ? widget.session.mobileNo
            : (widget.session.isGuest ? 'Guest Mode' : '-'));

    return Column(
      children: [
        const AppTopHeader(),
        AppSubHeader(
          subtitle: 'Welcome to',
          title: headerTitle,
          onLogout: widget.onLogout,
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: widget.onRefreshPosts,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 25),
              child: Column(
                children: [
                  // ================= DATE & ACTION HEADER =================
                  Row(
                    children: [
                      const SizedBox(width: 10),
                      const Text('🗓', style: TextStyle(fontSize: 17)),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          (active != null && active.dateLabel.isNotEmpty)
                              ? active.dateLabel
                              : '-',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Material(
                        color: slides.isEmpty
                            ? AppColors.dotInactive
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _isBusy ? null : _downloadAllSlides,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Download All',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.white,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Image.asset(
                                  'assets/images/downloadall.png',
                                  width: 15,
                                  height: 15,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _shareCurrentSlide,
                          child: Container(
                            width: 38,
                            height: 38,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Image.asset(
                              'assets/images/share.png',
                              width: 21,
                              height: 21,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ================= POSTER CARD =================
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.09),
                          offset: const Offset(0, 3),
                          blurRadius: 13,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            height: 420,
                            child: widget.isLoading
                                ? Container(
                                    color: AppColors.subHeaderBg,
                                    alignment: Alignment.center,
                                    child: const CircularProgressIndicator(
                                      color: AppColors.primary,
                                    ),
                                  )
                                : (slides.isEmpty
                                    ? _EmptyPostsView(
                                        message: widget.errorMessage ??
                                            'No posts received from API.',
                                        onRetry: widget.onRefreshPosts,
                                      )
                                    : PageView.builder(
                                        controller: _pageController,
                                        itemCount: slides.length,
                                        onPageChanged: (idx) {
                                          setState(() => _currentSlide = idx);
                                        },
                                        itemBuilder: (context, index) {
                                          return _PosterCanvas(
                                            slide: slides[index],
                                            session: widget.session,
                                          );
                                        },
                                      )),
                          ),
                        ),
                        if (widget.session.address.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.all(3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('📍', style: TextStyle(fontSize: 15)),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    widget.session.address,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w400,
                                      color: AppColors.textMedium,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ================= DOWNLOAD THIS SLIDE =================
                  Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(25),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(25),
                      onTap: _isBusy ? null : _downloadSingleSlide,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: AppColors.borderSoft),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Download This Slide',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Image.asset(
                              'assets/images/downloads.png',
                              width: 20,
                              height: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (slides.length > 1) ...[
                    const SizedBox(height: 25),

                    // ================= CAROUSEL INDICATORS =================
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(slides.length, (index) {
                        final isActive = index == _currentSlide;
                        return GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeInOut,
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3.5),
                            width: isActive ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primary
                                  : AppColors.dotInactive,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyPostsView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _EmptyPostsView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.subHeaderBg,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 46,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          const Text(
            'No API Posts Available',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMedium,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Retry API'),
          ),
        ],
      ),
    );
  }
}

class _PosterCanvas extends StatelessWidget {
  final PosterItem slide;
  final AppSessionData session;

  const _PosterCanvas({
    required this.slide,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final hasContact = session.contact.isNotEmpty;
    final hasEmailOrWeb =
        session.email.isNotEmpty || session.website.isNotEmpty;

    return Container(
      color: AppColors.posterBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (slide.imageUrl != null && slide.imageUrl!.isNotEmpty)
            Image.network(
              slide.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          Column(
            children: [
              // ================= POSTER TOP =================
              if (session.companyName.isNotEmpty ||
                  session.businessName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 15, 12, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        session.businessName.isNotEmpty
                            ? session.businessName
                            : session.companyName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.posterDark,
                        ),
                      ),
                    ],
                  ),
                ),

              // ================= POSTER QUOTE =================
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (slide.line1Red.isNotEmpty) ...[
                        const Text(
                          '❝',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: AppColors.posterQuoteMark,
                            height: 0.9,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          slide.line1Red,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.posterHighlight,
                          ),
                        ),
                      ],
                      if (slide.line2Dark.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          slide.line2Dark,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.posterDark,
                          ),
                        ),
                      ],
                      if (slide.line3Dark.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          slide.line3Dark,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.posterDark,
                          ),
                        ),
                      ],
                      if (slide.line4Red.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          slide.line4Red,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.posterHighlight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ================= POSTER BOTTOM CONTACT =================
              if (hasContact || hasEmailOrWeb)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Row(
                    children: [
                      if (hasContact)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.posterContactBg,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'CONTACT US',
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '📞 ${session.contact}',
                                  style: const TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (hasContact && hasEmailOrWeb)
                        const SizedBox(width: 6),
                      if (hasEmailOrWeb)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.posterContactBg,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Column(
                              children: [
                                if (session.email.isNotEmpty)
                                  Text(
                                    '✉ ${session.email}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 7,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.white,
                                    ),
                                  ),
                                if (session.website.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '🌐 ${session.website}',
                                    style: const TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.white,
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
            ],
          ),
        ],
      ),
    );
  }
}
