import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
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
    if (widget.assets.isEmpty) {
      _showSnack('No assets are available to download.');
      return;
    }
    if (_dateFilter != null) {
      _showSnack(
        'The backend ZIP download does not support date filters. Download assets individually.',
      );
      return;
    }
    setState(() {
      _isBusy = true;
      _downloadProgress = null;
    });
    final result = await widget.apiService.downloadAllAssets(
      clientId: widget.session.customerId,
      separateId: widget.session.separateId,
      mediaType: _mediaTypeFilter,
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
    final text = [
      if (widget.session.companyName.isNotEmpty) widget.session.companyName,
      asset.outputFilename,
      asset.batchDate,
      if (widget.session.contact.isNotEmpty)
        'Contact: ${widget.session.contact}',
      if (widget.session.website.isNotEmpty) widget.session.website,
    ].where((value) => value.isNotEmpty).join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showSnack('Asset details copied for sharing.');
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeAsset;
    final title = widget.session.companyName.isNotEmpty
        ? widget.session.companyName
        : (widget.session.mobileNo.isNotEmpty
              ? widget.session.mobileNo
              : (widget.session.isGuest ? 'Guest Mode' : '-'));

    return Column(
      children: [
        const AppTopHeader(),
        AppSubHeader(
          subtitle: 'Welcome to',
          title: title,
          onLogout: widget.onLogout,
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: widget.onRefreshPosts,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 25),
              children: [
                if (widget.summary?.notificationText.isNotEmpty == true)
                  _DailyUpdateBanner(summary: widget.summary!),
                Row(
                  children: [
                    const SizedBox(width: 10),
                    const Text('🗓', style: TextStyle(fontSize: 17)),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        active?.batchDate.isNotEmpty == true
                            ? active!.batchDate
                            : (widget.summary?.batchDate ?? '-'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _dateFilter == null
                          ? 'Filter by date'
                          : 'Clear date filter',
                      onPressed: _dateFilter == null
                          ? _selectDate
                          : () async {
                              setState(() => _dateFilter = null);
                              await widget.onFilterAssets(
                                _mediaTypeFilter,
                                null,
                              );
                            },
                      icon: Icon(
                        _dateFilter == null
                            ? Icons.calendar_month_outlined
                            : Icons.event_available,
                        color: AppColors.primary,
                      ),
                    ),
                    Material(
                      color: widget.assets.isEmpty
                          ? AppColors.dotInactive
                          : AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: _isBusy ? null : _downloadAllAssets,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isBusy && _downloadProgress != null
                                    ? 'Downloading ${(100 * _downloadProgress!).round()}%'
                                    : 'Download All',
                                style: const TextStyle(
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
                        onTap: _shareCurrentAsset,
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
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('All (${widget.assets.length})'),
                        selected: _mediaTypeFilter == null,
                        onSelected: (_) => _setMediaType(null),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Posts'),
                        selected: _mediaTypeFilter == 'post',
                        onSelected: (_) => _setMediaType('post'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Reels'),
                        selected: _mediaTypeFilter == 'reel',
                        onSelected: (_) => _setMediaType('reel'),
                      ),
                      if (_dateFilter != null) ...[
                        const SizedBox(width: 8),
                        Chip(label: Text(_dateFilter!)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
                  child: ClipRRect(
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
                ),
                if (active != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${active.outputFilename} · ${active.width}x${active.height} · '
                    '${active.mediaType.toUpperCase()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMedium,
                    ),
                  ),
                ],
                if (widget.session.address.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    '📍 ${widget.session.address}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMedium,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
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
                            Text(
                              _isBusy && _downloadProgress != null
                                  ? 'Saving ${(100 * _downloadProgress!).round()}%'
                                  : 'Download This Asset',
                              style: const TextStyle(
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
                ),
                if (widget.assets.length > 1) ...[
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(widget.assets.length, (index) {
                      final isActive = index == _currentAsset;
                      return GestureDetector(
                        onTap: () => _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        ),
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
                const SizedBox(height: 24),
                _StoriesSection(
                  stories: widget.stories,
                  isLoading: widget.isLoadingStories,
                  errorMessage: widget.storiesErrorMessage,
                  selectedOption: widget.storyOptionFilter,
                  onFilter: widget.onFilterStories,
                ),
              ],
            ),
          ),
        ),
      ],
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
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(ApiConfig.resolveMediaUrl(mediaUrl)),
    );
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (mounted) setState(() {});
    } catch (error) {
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
        return const Center(child: Text('Unable to load reel preview.'));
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

class _StoryCard extends StatelessWidget {
  final StoryItem story;

  const _StoryCard({super.key, required this.story});

  @override
  Widget build(BuildContext context) {
    final mediaUrl = story.mediaUrl;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mediaUrl.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              child: _StoryMedia(mediaUrl: mediaUrl),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.option,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                if (story.storyText.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(story.storyText),
                ],
                if (story.createdAt.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    story.createdAt,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoriesSection extends StatelessWidget {
  static const _options = [
    'All',
    'Last 7 Days',
    'Questions',
    'BirthDay',
    'Poll',
  ];

  final List<StoryItem> stories;
  final bool isLoading;
  final String? errorMessage;
  final String selectedOption;
  final Future<void> Function(String option) onFilter;

  const _StoriesSection({
    required this.stories,
    required this.isLoading,
    required this.errorMessage,
    required this.selectedOption,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Stories',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _options
                .map(
                  (option) => Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(option),
                      selected: option == selectedOption,
                      onSelected: (_) => onFilter(option),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.all(18),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (stories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text(
                errorMessage ?? 'No stories are available.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMedium),
              ),
            ),
          )
        else ...[
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                errorMessage!,
                style: const TextStyle(color: AppColors.textMedium),
              ),
            ),
          ...stories.map(
            (story) => _StoryCard(key: ValueKey(story.id), story: story),
          ),
        ],
      ],
    );
  }
}

class _StoryMedia extends StatelessWidget {
  final String mediaUrl;

  const _StoryMedia({required this.mediaUrl});

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConfig.resolveMediaUrl(mediaUrl);
    final path = Uri.tryParse(resolvedUrl)?.path.toLowerCase() ?? '';
    if (path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.webm')) {
      return _StoryVideo(url: resolvedUrl);
    }
    return Image.network(
      resolvedUrl,
      height: 220,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        );
      },
      errorBuilder: (_, _, _) => const SizedBox(
        height: 100,
        child: Center(child: Text('Unable to load story media.')),
      ),
    );
  }
}

class _StoryVideo extends StatefulWidget {
  final String url;

  const _StoryVideo({required this.url});

  @override
  State<_StoryVideo> createState() => _StoryVideoState();
}

class _StoryVideoState extends State<_StoryVideo> {
  late final VideoPlayerController _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller
        .initialize()
        .then((_) {
          if (mounted) setState(() {});
        })
        .catchError((Object _) {
          _failed = true;
          if (mounted) setState(() {});
        });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const SizedBox(
        height: 100,
        child: Center(child: Text('Unable to load story video.')),
      );
    }
    if (!_controller.value.isInitialized) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        AspectRatio(
          aspectRatio: _controller.value.aspectRatio,
          child: VideoPlayer(_controller),
        ),
        ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: _controller,
          builder: (context, value, _) => IconButton.filled(
            onPressed: () {
              value.isPlaying ? _controller.pause() : _controller.play();
            },
            icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
          ),
        ),
      ],
    );
  }
}
