import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../providers/theme_provider.dart';

Widget buildImageFromUri(String uri, {BoxFit fit = BoxFit.cover}) {
  if (uri.startsWith('http') || uri.startsWith('https')) {
    return Image.network(
      uri,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Container(
        color: Colors.grey[300],
        alignment: Alignment.center,
        child: const Icon(LucideIcons.image_off, color: Colors.grey),
      ),
    );
  } else if (uri.startsWith('assets/')) {
    return Image.asset(
      uri,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Container(
        color: Colors.grey[300],
        alignment: Alignment.center,
        child: const Icon(LucideIcons.image_off, color: Colors.grey),
      ),
    );
  } else {
    final cleanPath = uri.replaceAll('file://', '');
    return Image.file(
      File(cleanPath),
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Container(
        color: Colors.grey[300],
        alignment: Alignment.center,
        child: const Icon(LucideIcons.image_off, color: Colors.grey),
      ),
    );
  }
}

class ImageCarousel extends StatefulWidget {
  final List<String> images;
  final double height;
  final bool allowExpand;

  const ImageCarousel({
    Key? key,
    required this.images,
    this.height = 220,
    this.allowExpand = false,
  }) : super(key: key);

  @override
  State<ImageCarousel> createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<ImageCarousel> {
  int _activeIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    if (widget.images.isEmpty) {
      return Container(
        height: widget.height,
        color: colors.surfaceMuted,
        alignment: Alignment.center,
        child: Icon(LucideIcons.image, color: colors.textMuted, size: 40),
      );
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() {
                _activeIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final uri = widget.images[index];
              final imageWidget = buildImageFromUri(uri);
              if (widget.allowExpand) {
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        opaque: false,
                        barrierColor: Colors.black,
                        pageBuilder: (context, _, __) => FullScreenImageViewer(
                          images: widget.images,
                          initialIndex: index,
                        ),
                      ),
                    );
                  },
                  child: Hero(
                    tag: 'carousel_image_${uri}_$index',
                    child: imageWidget,
                  ),
                );
              }
              return imageWidget;
            },
          ),
          if (widget.images.length > 1) ...[
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.48),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.image, color: Colors.white, size: 13),
                    const SizedBox(width: 6),
                    Text(
                      '${_activeIndex + 1}/${widget.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.images.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _activeIndex == index ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _activeIndex == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class FullScreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const FullScreenImageViewer({
    Key? key,
    required this.images,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;
  final List<TransformationController> _transformationControllers = [];
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    for (int i = 0; i < widget.images.length; i++) {
      _transformationControllers.add(TransformationController());
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var controller in _transformationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _resetZoom(int index) {
    if (index >= 0 && index < _transformationControllers.length) {
      _transformationControllers[index].value = Matrix4.identity();
    }
  }

  void _handleDoubleTap(int index, TapDownDetails details) {
    final controller = _transformationControllers[index];
    if (controller.value.getMaxScaleOnAxis() > 1.0) {
      setState(() {
        controller.value = Matrix4.identity();
      });
    } else {
      final position = details.localPosition;
      const double scale = 3.0;
      final x = -position.dx * (scale - 1.0);
      final y = -position.dy * (scale - 1.0);
      setState(() {
        controller.value = Matrix4.identity()
          ..translate(x, y)
          ..scale(scale);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
              if (index - 1 >= 0) _resetZoom(index - 1);
              if (index + 1 < widget.images.length) _resetZoom(index + 1);
            },
            itemBuilder: (context, index) {
              final uri = widget.images[index];
              return GestureDetector(
                onDoubleTapDown: (details) {
                  _doubleTapDetails = details;
                },
                onDoubleTap: () {
                  if (_doubleTapDetails != null) {
                    _handleDoubleTap(index, _doubleTapDetails!);
                  }
                },
                child: InteractiveViewer(
                  transformationController: _transformationControllers[index],
                  minScale: 1.0,
                  maxScale: 4.0,
                  clipBehavior: Clip.none,
                  child: Center(
                    child: Hero(
                      tag: 'carousel_image_${uri}_$index',
                      child: buildImageFromUri(uri, fit: BoxFit.contain),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.15)),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(LucideIcons.x, color: Colors.white, size: 20),
                      ),
                    ),
                    if (widget.images.length > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.48),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '${_currentIndex + 1} / ${widget.images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 44),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
