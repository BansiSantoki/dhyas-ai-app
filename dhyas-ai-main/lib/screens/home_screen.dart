import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../config/api_config.dart';
import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../widgets/app_header.dart';

class HomeScreen extends StatefulWidget {
  final AppSessionData session;
  final List<CustomerAsset> assets;
  final AssetSummary? summary;
  final List<StoryItem> stories;
  final bool isLoadingStories;
  final String? storiesErrorMessage;
  final String storyOptionFilter;
  final bool isLoading;
  final String? errorMessage;
  final ApiService apiService;
  final VoidCallback onLogout;
  final Future<void> Function() onRefreshPosts;
  final Future<void> Function(String? mediaType, String? date) onFilterAssets;
  final Future<void> Function(String option) onFilterStories;

  const HomeScreen({
    super.key,
    required this.session,
    required this.assets,
    required this.summary,
    required this.stories,
    required this.isLoadingStories,
    required this.storiesErrorMessage,
    required this.storyOptionFilter,
    required this.isLoading,
    required this.errorMessage,
    required this.apiService,
    required this.onLogout,
    required this.onRefreshPosts,
    required this.onFilterAssets,
    required this.onFilterStories,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final PageController _pageController;
  int _currentAsset = 0;
  bool _isBusy = false;
  double? _downloadProgress;
  String? _mediaTypeFilter;
  String? _dateFilter;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentAsset >= widget.assets.length && widget.assets.isNotEmpty) {
      _currentAsset = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  CustomerAsset? get _activeAsset {
    if (widget.assets.isEmpty) return null;
    return widget.assets[_currentAsset.clamp(0, widget.assets.length - 1)];
  }

  Future<void> _downloadSingleAsset() async {
    final asset = _activeAsset;
    if (asset == null) {
      _showSnack('No asset is available to download.');
      return;
    }
    setState(() {
      _isBusy = true;
      _downloadProgress = null;
    });
    final result = await widget.apiService.downloadAsset(
      clientId: widget.session.customerId,
      asset: asset,
      onProgress: (received, total) {
        if (mounted && total > 0) {
          setState(() => _downloadProgress = received / total);
        }
      },
    );
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _downloadProgress = null;
    });
    if (!result.success || result.data == null) {
      _showSnack(result.message);
      return;
    }
    _showSnack(
      result.message,
      action: SnackBarAction(
        label: 'Open',
        onPressed: () => OpenFilex.open(result.data!.path),
      ),
    );
  }

  Future<void> _downloadAllAssets() async {
    final assets = List<CustomerAsset>.of(widget.assets);
    if (assets.isEmpty) {
      _showSnack('No assets are available to download.');
      return;
    }
    setState(() {
      _isBusy = true;
      _downloadProgress = 0;
    });

    var downloadedCount = 0;
    final failedAssets = <String>[];
    for (var index = 0; index < assets.length; index++) {
      final asset = assets[index];
      final result = await widget.apiService.downloadAsset(
        clientId: widget.session.customerId,
        asset: asset,
        onProgress: (received, total) {
          if (mounted && total > 0) {
            setState(
              () => _downloadProgress =
                  (index + received / total) / assets.length,
            );
          }
        },
      );
      if (!mounted) return;
      if (result.success && result.data != null) {
        downloadedCount++;
      } else {
        failedAssets.add('${asset.outputFilename}: ${result.message}');
      }
      setState(() => _downloadProgress = (index + 1) / assets.length);
    }

    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _downloadProgress = null;
    });
    if (failedAssets.isEmpty) {
      _showSnack('Downloaded $downloadedCount images separately.');
      return;
    }
    final failureDetails = failedAssets.take(2).join('; ');
    final moreFailures = failedAssets.length > 2
        ? '; and ${failedAssets.length - 2} more'
        : '';
    _showSnack(
      'Downloaded $downloadedCount of ${assets.length} images. '
      'Failed: $failureDetails$moreFailures.',
    );
  }

  Future<void> _selectDate() async {
    final today = DateTime.now();
    final current = DateTime.tryParse(_dateFilter ?? '');
    final selected = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 1),
    );
    if (selected == null || !mounted) return;
    final date =
        '${selected.year.toString().padLeft(4, '0')}-'
        '${selected.month.toString().padLeft(2, '0')}-'
        '${selected.day.toString().padLeft(2, '0')}';
    setState(() => _dateFilter = date);
    await widget.onFilterAssets(_mediaTypeFilter, date);
  }

  Future<void> _setMediaType(String? mediaType) async {
    setState(() => _mediaTypeFilter = mediaType);
    await widget.onFilterAssets(mediaType, _dateFilter);
  }

  Future<void> _shareCurrentAsset() async {
    final asset = _activeAsset;
    if (asset == null) {
      _showSnack('No asset is available to share.');
      return;
    }
    setState(() {
      _isBusy = true;
      _downloadProgress = null;
    });
    final download = await widget.apiService.downloadAsset(
      clientId: widget.session.customerId,
      asset: asset,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (!download.success || download.data == null) {
      _showSnack(download.message);
      return;
    }
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(download.data!.path)]),
      );
    } on PlatformException catch (error) {
      if (mounted) _showSnack(error.message ?? 'Unable to share this slide.');
    } on MissingPluginException catch (error) {
      if (mounted) _showSnack('Sharing is unavailable: ${error.message}');
    }
  }

  void _showNotifications() {
    final summary = widget.summary;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              if (summary == null || summary.notificationText.trim().isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'You’re all caught up.',
                      style: TextStyle(color: AppColors.textMedium),
                    ),
                  ),
                )
              else
                _DailyUpdateBanner(summary: summary),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value.isEmpty ? '-' : value;
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.year}';
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeAsset;
    final title =
        [
          widget.session.personName,
          widget.session.companyName,
          widget.session.businessName,
          widget.session.mobileNo,
        ].firstWhere(
          (value) => value.trim().isNotEmpty,
          orElse: () => widget.session.isGuest ? 'Guest Mode' : '-',
        );
    final date = active?.batchDate.isNotEmpty == true
        ? active!.batchDate
        : (widget.summary?.batchDate ?? '');
    final imageHeight = (MediaQuery.sizeOf(context).height * 0.47)
        .clamp(280.0, 480.0)
        .toDouble();

    return Column(
      children: [
        AppTopHeader(
          centeredLogo: true,
          trailing: _NotificationButton(
            hasNotification:
                widget.summary?.hasNewAssets == true ||
                (widget.summary?.notificationText.isNotEmpty ?? false),
            onPressed: _showNotifications,
          ),
        ),
        AppSubHeader(
          subtitle: 'Welcome',
          title: title,
          onLogout: widget.onLogout,
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: widget.onRefreshPosts,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 22),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF32245F).withValues(alpha: 0.08),
                        offset: const Offset(0, 5),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _dateFilter == null
                                  ? _selectDate
                                  : () async {
                                      setState(() => _dateFilter = null);
                                      await widget.onFilterAssets(
                                        _mediaTypeFilter,
                                        null,
                                      );
                                    },
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 16,
                                      color: AppColors.textMedium,
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        _formatDate(_dateFilter ?? date),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Filter posts',
                            icon: const Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: AppColors.textMedium,
                            ),
                            onSelected: (value) {
                              if (value == 'date') {
                                _selectDate();
                              } else if (value == 'clearDate') {
                                setState(() => _dateFilter = null);
                                widget.onFilterAssets(_mediaTypeFilter, null);
                              } else {
                                _setMediaType(value == 'all' ? null : value);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'all',
                                child: Text('All media'),
                              ),
                              const PopupMenuItem(
                                value: 'post',
                                child: Text('Posts'),
                              ),
                              const PopupMenuItem(
                                value: 'reel',
                                child: Text('Reels'),
                              ),
                              const PopupMenuDivider(),
                              const PopupMenuItem(
                                value: 'date',
                                child: Text('Filter by date'),
                              ),
                              if (_dateFilter != null)
                                const PopupMenuItem(
                                  value: 'clearDate',
                                  child: Text('Clear date filter'),
                                ),
                            ],
                          ),
                          const SizedBox(width: 4),
                          _DownloadAllButton(
                            label: _isBusy && _downloadProgress != null
                                ? '${(100 * _downloadProgress!).round()}%'
                                : 'Download All',
                            enabled: widget.assets.isNotEmpty && !_isBusy,
                            onPressed: _downloadAllAssets,
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: const Color(0xFFF8F7FC),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _isBusy ? null : _shareCurrentAsset,
                              child: const SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  Icons.ios_share_rounded,
                                  size: 18,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: imageHeight,
                          child: widget.isLoading
                              ? const ColoredBox(
                                  color: AppColors.subHeaderBg,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                )
                              : (widget.assets.isEmpty
                                    ? _EmptyPostsView(
                                        message:
                                            widget.errorMessage ??
                                            (widget.session.isGuest
                                                ? 'Sign in with your customer mobile number to view assigned assets.'
                                                : 'No assets are available for this filter.'),
                                        onRetry: widget.onRefreshPosts,
                                      )
                                    : PageView.builder(
                                        controller: _pageController,
                                        itemCount: widget.assets.length,
                                        onPageChanged: (index) {
                                          setState(() => _currentAsset = index);
                                        },
                                        itemBuilder: (context, index) {
                                          final asset = widget.assets[index];
                                          return _AssetPreview(
                                            key: ValueKey(asset.id),
                                            asset: asset,
                                          );
                                        },
                                      )),
                        ),
                      ),
                      if (widget.assets.length > 1) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(widget.assets.length, (
                            index,
                          ) {
                            final isActive = index == _currentAsset;
                            return GestureDetector(
                              onTap: () => _pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3.5,
                                ),
                                width: isActive ? 22 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? const Color(0xFF888795)
                                      : AppColors.dotInactive,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(25),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(25),
                      onTap: _isBusy ? null : _downloadSingleAsset,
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
                            const Icon(
                              Icons.download_rounded,
                              size: 18,
                              color: AppColors.textMedium,
                            ),
                            const SizedBox(width: 9),
                            Text(
                              _isBusy && _downloadProgress != null
                                  ? 'Saving ${(100 * _downloadProgress!).round()}%'
                                  : 'Download This Slide',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final bool hasNotification;
  final VoidCallback onPressed;

  const _NotificationButton({
    required this.hasNotification,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: onPressed,
      icon: SizedBox(
        width: 28,
        height: 28,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Align(
              alignment: Alignment.center,
              child: Icon(
                Icons.notifications_none_rounded,
                size: 25,
                color: AppColors.textDark,
              ),
            ),
            if (hasNotification)
              Positioned(
                top: 1,
                right: 1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE44855),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DownloadAllButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  const _DownloadAllButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: enabled
              ? const [AppColors.primary, AppColors.primaryGradientEnd]
              : const [AppColors.dotInactive, AppColors.dotInactive],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(
                  Icons.download_rounded,
                  size: 15,
                  color: AppColors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyUpdateBanner extends StatelessWidget {
  final AssetSummary summary;

  const _DailyUpdateBanner({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: summary.hasNewAssets ? const Color(0xFFECFDF5) : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: summary.hasNewAssets
              ? const Color(0xFFA7F3D0)
              : AppColors.borderSoft,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.notifications_active_outlined,
            color: summary.hasNewAssets
                ? const Color(0xFF059669)
                : AppColors.textMedium,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.notificationText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'Date: ${summary.batchDate} · Total today: ${summary.todayCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPostsView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _EmptyPostsView({required this.message, required this.onRetry});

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
            'No API Assets Available',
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
            style: const TextStyle(fontSize: 12, color: AppColors.textMedium),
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

class _AssetPreview extends StatefulWidget {
  final CustomerAsset asset;

  const _AssetPreview({super.key, required this.asset});

  @override
  State<_AssetPreview> createState() => _AssetPreviewState();
}

class _AssetPreviewState extends State<_AssetPreview> {
  VideoPlayerController? _controller;
  Object? _videoError;

  @override
  void initState() {
    super.initState();
    if (widget.asset.mediaType == 'reel') _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    final mediaUrl = widget.asset.previewUrl.isNotEmpty
        ? widget.asset.previewUrl
        : widget.asset.assetUrl;
    if (mediaUrl.isEmpty) return;
    VideoPlayerController? controller;
    try {
      final uri = Uri.tryParse(ApiConfig.resolveMediaUrl(mediaUrl));
      if (uri == null ||
          !uri.hasScheme ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          uri.host.isEmpty) {
        throw const FormatException('The reel URL is invalid.');
      }

      controller = VideoPlayerController.networkUrl(uri);
      _controller = controller;
      await controller.initialize().timeout(const Duration(seconds: 30));
      await controller.setLooping(true);
      if (mounted) setState(() {});
    } catch (error) {
      if (controller != null) {
        if (identical(_controller, controller)) _controller = null;
        await controller.dispose();
      }
      _videoError = error;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaUrl = widget.asset.previewUrl.isNotEmpty
        ? widget.asset.previewUrl
        : widget.asset.assetUrl;
    if (mediaUrl.isEmpty) {
      return const Center(child: Text('Media preview is unavailable.'));
    }
    if (widget.asset.mediaType == 'reel') {
      final controller = _controller;
      if (_videoError != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Unable to load reel preview.\n$_videoError',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMedium),
            ),
          ),
        );
      }
      if (controller == null || !controller.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }
      return Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) => IconButton.filled(
              onPressed: () {
                value.isPlaying ? controller.pause() : controller.play();
              },
              icon: Icon(
                value.isPlaying ? Icons.pause : Icons.play_arrow,
                size: 34,
              ),
            ),
          ),
        ],
      );
    }

    return Image.network(
      ApiConfig.resolveMediaUrl(mediaUrl),
      width: double.infinity,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (_, _, _) =>
          const Center(child: Text('Unable to load image preview.')),
    );
  }
}
