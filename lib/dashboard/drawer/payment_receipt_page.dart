// lib/Screen/payment_receipt_page.dart
import 'dart:async';
import 'package:flutter/material.dart';

import 'package:guru/services/api_client_service.dart';

class ReceiptImage {
  final int id;
  final String imageUrl;
  ReceiptImage({required this.id, required this.imageUrl});

  factory ReceiptImage.fromJson(Map<String, dynamic> j) => ReceiptImage(
    id: int.parse(j['id'].toString()),
    imageUrl: j['image_url'] as String,
  );
}

class PaymentReceiptPage extends StatefulWidget {
  const PaymentReceiptPage({super.key});

  @override
  State<PaymentReceiptPage> createState() => _PaymentReceiptPageState();
}

class _PaymentReceiptPageState extends State<PaymentReceiptPage> {
  List<ReceiptImage> _images = [];
  bool _loading = true;
  ApiException? _loadError;

  final PageController _pageController = PageController();
  int _currentIndex = 0;
  Timer? _autoplayTimer;

  static const String _apiEndpoint = 'payment_receipt.php?api';
  static const Duration _autoplayDuration = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _fetchImages();
  }

  @override
  void dispose() {
    _autoplayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchImages() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final body = await ApiClient.get(_apiEndpoint);
      if (body['status'] == 'success') {
        final List data = body['data'] as List;
        if (mounted) {
          setState(() {
            _images = data.map((e) => ReceiptImage.fromJson(e)).toList();
            _loading = false;
            _currentIndex = 0;
          });
          _startAutoplay();
        }
        return;
      }
      throw const ApiException(
        ApiErrorType.serverError,
        'Failed to load receipts. Please try again later.',
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = e;
        });
      }
    }
  }

  void _startAutoplay() {
    _autoplayTimer?.cancel();
    if (_images.length <= 1) return;
    _autoplayTimer = Timer.periodic(_autoplayDuration, (_) {
      if (!mounted) return;
      final next = (_currentIndex + 1) % _images.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _goTo(int index) {
    _autoplayTimer?.cancel();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
    _startAutoplay();
  }

  void _prev() {
    if (_images.isEmpty) return;
    _goTo((_currentIndex - 1 + _images.length) % _images.length);
  }

  void _next() {
    if (_images.isEmpty) return;
    _goTo((_currentIndex + 1) % _images.length);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        backgroundColor: Colors.deepOrange,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Payment Receipts',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchImages,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.deepOrange),
      );
    }

    if (_loadError != null) {
      final error = _loadError!;

      // Connectivity issues get the compact, friendly treatment.
      if (error.type == ApiErrorType.noInternet) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 88),
            Icon(
              ApiClient.errorIcon(error.type),
              size: 46,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                error.message,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: ElevatedButton.icon(
                onPressed: _fetchImages,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        );
      }

      // Timeouts, server errors, and anything else get the fuller card.
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ApiClient.errorIcon(error.type),
                color: Colors.redAccent,
                size: 60,
              ),
              const SizedBox(height: 16),
              Text(
                ApiClient.errorTitle(error.type),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error.message,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _fetchImages,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_images.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long, color: Colors.black26, size: 80),
            SizedBox(height: 16),
            Text(
              'No payment receipts available.',
              style: TextStyle(color: Colors.black45, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // ── Slide counter ──────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            '${_currentIndex + 1} / ${_images.length}',
            style: const TextStyle(
              color: Color.fromARGB(179, 0, 0, 0),
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),

        // ── Main slider ────────────────────────────────────────────────
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _images.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (context, i) {
                  return _PhoneFrame(imageUrl: _images[i].imageUrl);
                },
              ),
              Positioned(
                left: 8,
                child: _NavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: _prev,
                ),
              ),
              Positioned(
                right: 8,
                child: _NavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: _next,
                ),
              ),
            ],
          ),
        ),

        // ── Dot indicators ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_images.length, (i) {
              final active = i == _currentIndex;
              return GestureDetector(
                onTap: () => _goTo(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color:
                        active
                            ? Colors.deepOrange
                            : const Color.fromARGB(188, 0, 0, 0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ),

        // ── Autoplay progress bar ──────────────────────────────────────
        _AutoplayBar(
          key: ValueKey(_currentIndex),
          duration: _autoplayDuration,
          enabled: _images.length > 1,
        ),

        const SizedBox(height: 12),
      ],
    );
  }
}

// ── Phone frame widget ─────────────────────────────────────────────────
class _PhoneFrame extends StatelessWidget {
  final String imageUrl;
  const _PhoneFrame({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
        child: AspectRatio(
          aspectRatio: 9 / 21,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF111111),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
              border: Border.all(color: const Color(0xFF333333), width: 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(29),
              child: Column(
                children: [
                  // Notch
                  Container(
                    height: 22,
                    color: const Color(0xFF111111),
                    alignment: Alignment.center,
                    child: Container(
                      width: 60,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFF222222),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  // Screen
                  Expanded(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: const Color(0xFF1A1A2E),
                          child: Center(
                            child: CircularProgressIndicator(
                              value:
                                  progress.expectedTotalBytes != null
                                      ? progress.cumulativeBytesLoaded /
                                          progress.expectedTotalBytes!
                                      : null,
                              color: Colors.deepOrange,
                              strokeWidth: 2,
                            ),
                          ),
                        );
                      },
                      errorBuilder:
                          (_, __, ___) => Container(
                            color: const Color(0xFF1A1A2E),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  color: Colors.white30,
                                  size: 48,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Image failed',
                                  style: TextStyle(
                                    color: Colors.white30,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ),
                  ),
                  // Home bar
                  Container(
                    height: 18,
                    color: const Color(0xFF111111),
                    alignment: Alignment.center,
                    child: Container(
                      width: 50,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF444444),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Navigation button ──────────────────────────────────────────────────
class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}

// ── Autoplay progress bar ──────────────────────────────────────────────
class _AutoplayBar extends StatefulWidget {
  final Duration duration;
  final bool enabled;
  const _AutoplayBar({
    super.key,
    required this.duration,
    required this.enabled,
  });

  @override
  State<_AutoplayBar> createState() => _AutoplayBarState();
}

class _AutoplayBarState extends State<_AutoplayBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    if (widget.enabled) _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder:
            (_, __) => ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _ctrl.value,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Colors.deepOrange,
                ),
                minHeight: 3,
              ),
            ),
      ),
    );
  }
}
