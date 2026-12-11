import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

import '../config/api_config.dart';
import '../config/app_colors.dart';
import '../models/app_models.dart';

class MediaLoader extends StatefulWidget {
  final CustomerAsset asset;
  final bool isActive;

  const MediaLoader({super.key, required this.asset, required this.isActive});

  @override
  State<MediaLoader> createState() => _MediaLoaderState();
}

class _MediaLoaderState extends State<MediaLoader> {
  VideoPlayerController? _controller;
  VoidCallback? _controllerListener;
  String? _videoError;
  bool _isVideoLoading = false;
  bool _imageUrlLogged = false;
  bool _imageProbeStarted = false;
  int _initializationGeneration = 0;
  int _imageAttempt = 0;

  bool get _isReel => widget.asset.mediaType.trim().toLowerCase() == 'reel';

  String get _mediaUrl => widget.asset.previewUrl.trim().isNotEmpty
      ? widget.asset.previewUrl.trim()
      : widget.asset.assetUrl.trim();

  @override
  void initState() {
    super.initState();
    if (widget.isActive && _isReel) {
      _isVideoLoading = true;
      unawaited(_initializeVideo());
    }
  }

  @override
  void didUpdateWidget(covariant MediaLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldMediaUrl = oldWidget.asset.previewUrl.trim().isNotEmpty
        ? oldWidget.asset.previewUrl.trim()
        : oldWidget.asset.assetUrl.trim();
    final mediaChanged =
        oldMediaUrl != _mediaUrl ||
        oldWidget.asset.mediaType != widget.asset.mediaType;
    final activeChanged = oldWidget.isActive != widget.isActive;
    if (!mediaChanged && !activeChanged) return;

    _initializationGeneration++;
    final previousController = _takeController();
    _videoError = null;
    _imageUrlLogged = false;
    _imageProbeStarted = false;
    _isVideoLoading = widget.isActive && _isReel;
    if (_isVideoLoading) {
      if (previousController == null) {
        unawaited(_initializeVideo());
      } else {
        unawaited(
          _disposeAndInitialize(previousController, _initializationGeneration),
        );
      }
    } else if (previousController != null) {
      unawaited(previousController.dispose());
    }
  }

  Future<void> _disposeAndInitialize(
    VideoPlayerController controller,
    int generation,
  ) async {
    await controller.dispose();
    if (_isCurrent(generation)) await _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    final generation = ++_initializationGeneration;
    VideoPlayerController? controller;
    Uri? mediaUri;

    try {
      if (_mediaUrl.isEmpty) {
        throw const FormatException('The reel URL is empty.');
      }

      mediaUri = ApiConfig.resolveMediaUri(_mediaUrl);
      _debugLog(
        'Loading ${widget.asset.mediaType} ${_safeUri(mediaUri)} '
        'asset=${widget.asset.id}',
      );

      controller = VideoPlayerController.networkUrl(mediaUri);
      _controller = controller;
      final currentController = controller;
      _controllerListener = () =>
          _handleControllerValue(currentController, generation);
      controller.addListener(_controllerListener!);

      await controller.initialize().timeout(const Duration(seconds: 30));
      if (!_isCurrent(generation)) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);
      if (!_isCurrent(generation)) {
        await controller.dispose();
        return;
      }

      _debugLog(
        'Initialized reel ${widget.asset.id}: '
        '${controller.value.size.width}x${controller.value.size.height}',
      );
      setState(() => _isVideoLoading = false);
    } catch (error) {
      if (!_isCurrent(generation)) return;
      if (controller != null) {
        controller.removeListener(_controllerListener!);
        _controllerListener = null;
        if (identical(_controller, controller)) _controller = null;
        await controller.dispose();
      }

      final message = _sanitizeError(error);
      _debugLog('Video initialization failed for ${widget.asset.id}: $message');
      setState(() {
        _videoError = message;
        _isVideoLoading = false;
      });

      if (kDebugMode && mediaUri != null) {
        unawaited(_probeMediaResponse(mediaUri, generation));
      }
    }
  }

  bool _isCurrent(int generation) =>
      mounted && widget.isActive && generation == _initializationGeneration;

  void _handleControllerValue(
    VideoPlayerController controller,
    int generation,
  ) {
    if (!_isCurrent(generation)) return;
    final description = controller.value.errorDescription;
    if (description == null || _videoError != null) return;
    final message = _sanitizeError(description);
    _debugLog('Video playback failed for ${widget.asset.id}: $message');
    setState(() {
      _videoError = message;
      _isVideoLoading = false;
    });
  }

  Future<void> _probeMediaResponse(Uri uri, int generation) async {
    final client = http.Client();
    late final String diagnostic;
    try {
      final request = http.Request('GET', uri)..headers['Range'] = 'bytes=0-0';
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 10));
      diagnostic =
          'Media response: HTTP ${response.statusCode}, '
          'Content-Type: ${response.headers['content-type'] ?? 'unknown'}.';
      await response.stream.listen((_) {}).cancel();
    } catch (error) {
      diagnostic = 'Media response check failed: ${_sanitizeError(error)}';
    } finally {
      client.close();
    }

    _debugLog('${widget.asset.id}: $diagnostic');
    if (!_isCurrent(generation)) return;
    setState(() {
      _videoError = '${_videoError ?? 'Video playback failed.'}\n$diagnostic';
    });
  }

  Future<void> _retryVideo() async {
    if (!widget.isActive || !_isReel) return;
    final generation = ++_initializationGeneration;
    final previousController = _takeController();
    setState(() {
      _videoError = null;
      _isVideoLoading = true;
    });
    if (previousController != null) await previousController.dispose();
    if (!_isCurrent(generation)) return;
    await _initializeVideo();
  }

  Future<void> _togglePlayback(VideoPlayerController controller) async {
    try {
      if (controller.value.isPlaying) {
        await controller.pause();
      } else {
        await controller.play();
      }
    } catch (error) {
      final message = _sanitizeError(error);
      _debugLog('Video playback failed for ${widget.asset.id}: $message');
      if (mounted) {
        setState(() {
          _videoError = message;
          _isVideoLoading = false;
        });
      }
    }
  }

  VideoPlayerController? _takeController() {
    final controller = _controller;
    final listener = _controllerListener;
    _controller = null;
    _controllerListener = null;
    if (controller == null) return null;
    if (listener != null) controller.removeListener(listener);
    return controller;
  }

  void _releaseController() {
    final controller = _takeController();
    if (controller != null) unawaited(controller.dispose());
  }

  String _safeUri(Uri uri) {
    final authority = uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
    return '${uri.scheme}://$authority${uri.path}';
  }

  String _sanitizeError(Object error) {
    return error.toString().replaceAllMapped(RegExp(r'https?://[^\s)>,]+'), (
      match,
    ) {
      final uri = Uri.tryParse(match.group(0)!);
      return uri == null ? '<media URL>' : _safeUri(uri);
    });
  }

  void _debugLog(String message) {
    if (kDebugMode) debugPrint('[MediaLoader] $message');
  }

  @override
  void dispose() {
    _initializationGeneration++;
    _releaseController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_mediaUrl.isEmpty) {
      return const Center(child: Text('Media preview is unavailable.'));
    }
    if (_isReel) return _buildVideo();
    return _buildImage();
  }

  Widget _buildVideo() {
    final error = _videoError;
    if (error != null) return _buildError(error, onRetry: _retryVideo);

    final controller = _controller;
    if (!widget.isActive) {
      return const ColoredBox(
        color: AppColors.subHeaderBg,
        child: Center(child: Icon(Icons.play_arrow_rounded)),
      );
    }
    if (_isVideoLoading ||
        controller == null ||
        !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.hasError) {
          return _buildError(
            _sanitizeError(value.errorDescription ?? 'Video playback failed.'),
            onRetry: _retryVideo,
          );
        }
        return Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
            if (value.isBuffering)
              const CircularProgressIndicator(color: AppColors.primary),
            IconButton.filled(
              onPressed: () => _togglePlayback(controller),
              icon: Icon(
                value.isPlaying ? Icons.pause : Icons.play_arrow,
                size: 34,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildImage() {
    try {
      final uri = ApiConfig.resolveMediaUri(_mediaUrl);
      if (!_imageUrlLogged) {
        _debugLog(
          'Loading ${widget.asset.mediaType} ${_safeUri(uri)} '
          'asset=${widget.asset.id}',
        );
        _imageUrlLogged = true;
      }
      return Image.network(
        uri.toString(),
        key: ValueKey(_imageAttempt),
        width: double.infinity,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          final message = _sanitizeError(error);
          _debugLog('Image loading failed for ${widget.asset.id}: $message');
          if (kDebugMode && !_imageProbeStarted) {
            _imageProbeStarted = true;
            unawaited(_probeMediaResponse(uri, _initializationGeneration));
          }
          return _buildError(
            'Unable to load image preview.\n$message',
            onRetry: () => setState(() {
              _imageAttempt++;
              _imageUrlLogged = false;
              _imageProbeStarted = false;
            }),
          );
        },
      );
    } catch (error) {
      return _buildError(
        'Unable to load image preview.\n${_sanitizeError(error)}',
        onRetry: () => setState(() {
          _imageAttempt++;
          _imageUrlLogged = false;
          _imageProbeStarted = false;
        }),
      );
    }
  }

  Widget _buildError(String message, {required VoidCallback onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMedium),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
