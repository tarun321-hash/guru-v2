// lib/Screen/home.dart

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:guru/dashboard/home/add.dart';
import 'package:guru/dashboard/home/withdraw.dart';
import 'package:guru/dashboard/home/running.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:guru/dashboard/drawer/app_drawer.dart';

class HomeScreen extends StatefulWidget {
  final String mobile;
  const HomeScreen({super.key, required this.mobile});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // ✅ ApiClient.baseUrl already supplies the host — these are just paths now
  static const String gamesEndpoint = 'games_api.php';
  static const String balanceFetchEndpoint = 'get_balance_api.php';
  static const String balanceAddEndpoint = 'add_wallet_api.php';
  static const String gamesSseUrl =
      'https://gurujionline.com/games_sse.php'; // SSE stays raw — not a single request/response
  static const String appSettingsEndpoint = 'app_settings_api.php';

  DateTime? _lastFetchTime;
  static const _cacheDuration = Duration(seconds: 30);
  static const String _cacheKeyGames = 'cached_games_data_v2';
  static const String _cacheKeyBalance = 'cached_balance_data';
  static const String _cacheKeySettings = 'cached_settings_data';
  static const String _cacheKeyDrawerLinks = 'cached_drawer_links';
  static const String _cacheTimestamp = '_timestamp';

  List<Game> _games = [];
  bool _loadingGames = false;
  double _balance = 0.0;
  bool _loadingBalance = false;
  final bool _logoImageLoaded = false;
  bool _initialLoading = true;

  String _appName = '';
  String _appLogoUrl = '';
  String _whatsappNumber = '';
  String _telegramUsername = '';
  bool _settingsLoaded = false;
  String _bannerImageUrl = '';
  String _bannerLinkUrl = '';
  bool _bannerEnabled = true;

  bool _bannerValid = false;
  bool _checkingBanner = true;

  late final ScrollController _scrollController;
  late final HttpClient _sseClient;
  bool _sseActive = true;

  Future<void> _verifyBannerImage() async {
    if (!_bannerEnabled || _bannerImageUrl.isEmpty) {
      if (mounted) {
        setState(() {
          _bannerValid = false;
          _checkingBanner = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _bannerValid = true;
        _checkingBanner = false;
      });
    }

    // Background HEAD check only — this stays outside ApiClient since it's
    // a lightweight existence check on an external image URL, not our API.
    try {
      final response = await HttpClient()
          .headUrl(Uri.parse(_bannerImageUrl.replaceAll(RegExp(r'\?t=.*'), '')))
          .then((req) => req.close())
          .timeout(const Duration(seconds: 6));
      debugPrint('Banner HEAD check: ${response.statusCode}');
    } catch (e) {
      debugPrint('Banner check failed (expected): $e');
    }
  }

  Future<void> _launchURL(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open link')));
      }
    } catch (e) {
      debugPrint('Launch URL error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Error opening link')));
    }
  }

  // ✅ Sequential instead of Future.wait — avoids firing 3 simultaneous
  // connections to the same shared-hosting server.
  Future<void> _refreshAll() async {
    await _fetchAppSettings();
    await Future.delayed(const Duration(milliseconds: 200));
    await _fetchBalance();
    await Future.delayed(const Duration(milliseconds: 200));
    await _fetchGames();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController = ScrollController();
    _sseClient = HttpClient();

    _loadInitialData();

    Future.delayed(const Duration(milliseconds: 10), () {
      if (mounted) _listenForSse();
    });
  }

  Future _loadInitialData() async {
    await _loadAllFromCache();

    if (mounted) {
      setState(() {
        _initialLoading = false;
      });
    }

    // ✅ Sequential in background too
    await _fetchAppSettings();
    await Future.delayed(const Duration(milliseconds: 200));
    await _fetchBalance();
    await Future.delayed(const Duration(milliseconds: 200));
    await _fetchGames();
  }

  Future _loadAllFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cachedGames = prefs.getString(_cacheKeyGames);
      if (cachedGames != null) {
        final List decoded = jsonDecode(cachedGames);
        _games =
            decoded
                .map((j) => Game.fromJson(j as Map<String, dynamic>))
                .toList();
      }

      final cachedBalance = prefs.getDouble(_cacheKeyBalance);
      if (cachedBalance != null) {
        _balance = cachedBalance;
      }

      final cachedSettings = prefs.getString(_cacheKeySettings);
      if (cachedSettings != null) {
        final Map<String, dynamic> settings = jsonDecode(cachedSettings);

        _appName = settings['app_name'] ?? 'GURUJI ONLINE';
        _whatsappNumber = settings['whatsapp_number'] ?? '9823347055';
        _telegramUsername = settings['telegram_username'] ?? '9309778318';

        final baseLogo = settings['app_logo_url'] ?? '';
        _appLogoUrl =
            baseLogo.isNotEmpty
                ? '$baseLogo?t=${DateTime.now().millisecondsSinceEpoch}'
                : '';

        String baseBanner = settings['banner_image_url'] ?? '';
        _bannerImageUrl =
            baseBanner.isNotEmpty
                ? '$baseBanner?t=${DateTime.now().millisecondsSinceEpoch}'
                : '';

        _bannerLinkUrl = settings['banner_link_url'] ?? '';
        _bannerEnabled =
            (settings['banner_enabled'] == '1' ||
                settings['banner_enabled'] == true);

        _settingsLoaded = true;

        if (_bannerEnabled && _bannerImageUrl.isNotEmpty) {
          _bannerValid = true;
          _checkingBanner = false;
          _preloadBanner();
        } else {
          _bannerValid = false;
          _checkingBanner = false;
        }
      }

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Cache load error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sseActive = false;
    _sseClient.close(force: true);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future _fetchAppSettings() async {
    try {
      final data = await ApiClient.get(
        appSettingsEndpoint,
        queryParams: {'t': DateTime.now().millisecondsSinceEpoch.toString()},
      );

      if (data['success'] == true && mounted) {
        final settings = data['data'] as Map<String, dynamic>;

        String baseBanner = settings['banner_image_url'] ?? '';

        setState(() {
          _appName = settings['app_name'] ?? 'GURUJI ONLINE';
          _appLogoUrl =
              (settings['app_logo_url'] ?? '').isNotEmpty
                  ? '${settings['app_logo_url']}?t=${DateTime.now().millisecondsSinceEpoch}'
                  : '';

          _bannerImageUrl =
              baseBanner.isNotEmpty
                  ? '$baseBanner?t=${DateTime.now().millisecondsSinceEpoch}'
                  : '';

          _bannerLinkUrl = settings['banner_link_url'] ?? '';
          _bannerEnabled = (settings['banner_enabled'] ?? '1') == '1';
          _whatsappNumber = settings['whatsapp_number'] ?? '9823347055';
          _telegramUsername = settings['telegram_username'] ?? '9309778318';
          _settingsLoaded = true;
          _bannerValid = _bannerEnabled && _bannerImageUrl.isNotEmpty;
          _checkingBanner = false;
        });

        if (_bannerValid) {
          _preloadBanner();
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKeySettings, jsonEncode(settings));
      }
    } catch (e) {
      debugPrint('Settings fetch error: $e');
      if (mounted) {
        setState(() => _settingsLoaded = true);
      }
    }
  }

  void _showGameTimeDialog(Game g) {
  final weekday = DateFormat('EEEE').format(DateTime.now());
  final bool isOpen = !g.disabled;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 4.h),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(5.w, 3.h, 5.w, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ---- Header: icon + game name + close ----
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFF1A1A4A), Color(0xFF2D1B69)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(Icons.nightlight_round,
                            color: Colors.white70, size: 26),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 0.8.h),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              g.gameName.toUpperCase(),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 21.sp,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF14142B),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey.shade100,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.close,
                              color: Colors.black54, size: 18),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 1.4.h),
                  // ---- Weekday chip ----
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 0.9.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4338CA).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today,
                              color: Color(0xFF4338CA), size: 15),
                          SizedBox(width: 1.5.w),
                          Text(
                            weekday,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF4338CA),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 2.2.h),
                  // ---- Status banner ----
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 1.6.h, horizontal: 3.w),
                    decoration: BoxDecoration(
                      color: isOpen
                          ? const Color(0xFFE3F5E9)
                          : const Color(0xFFFCE4E4),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isOpen ? Icons.check_circle : Icons.cancel,
                          color: isOpen
                              ? const Color(0xFF1E8E3E)
                              : const Color(0xFFD32F2F),
                          size: 22,
                        ),
                        SizedBox(width: 2.w),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              g.statusText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w800,
                                color: isOpen
                                    ? const Color(0xFF1E8E3E)
                                    : const Color(0xFFD32F2F),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 2.2.h),
                  // ---- Open / Close panels ----
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTimePanel(
                        title: 'OPEN',
                        icon: Icons.lock_open_rounded,
                        headerColors: const [Color(0xFF2E9E4F), Color(0xFF1B7A38)],
                        bodyColor: const Color(0xFFEFF8F1),
                        accentColor: const Color(0xFF1E8E3E),
                        resultLabel: 'OPEN RESULT TIME',
                        resultValue: g.open,
                        bidLabel: 'OPEN BID LAST TIME',
                        bidValue: g.openBidLast,
                      ),
                      SizedBox(width: 3.w),
                      _buildTimePanel(
                        title: 'CLOSE',
                        icon: Icons.lock_rounded,
                        headerColors: const [Color(0xFFE65100), Color(0xFFEF6C00)],
                        bodyColor: const Color(0xFFFFF3EC),
                        accentColor: const Color(0xFFE65100),
                        resultLabel: 'CLOSE RESULT TIME',
                        resultValue: g.close,
                        bidLabel: 'CLOSE BID LAST TIME',
                        bidValue: g.closeBidLast,
                      ),
                    ],
                  ),
                  SizedBox(height: 2.4.h),
                ],
              ),
            ),
            // ---- OK button (gradient, sparkle dots) ----
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 1.8.h),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4338CA), Color(0xFF6D28D9)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 22.w,
                      top: 0.3.h,
                      child: Icon(Icons.circle,
                          size: 5, color: Colors.pinkAccent.withOpacity(0.8)),
                    ),
                    Positioned(
                      left: 30.w,
                      bottom: 0.4.h,
                      child: Icon(Icons.star,
                          size: 8, color: Colors.white.withOpacity(0.6)),
                    ),
                    Positioned(
                      right: 22.w,
                      top: 0.4.h,
                      child: Icon(Icons.circle,
                          size: 6, color: Colors.purpleAccent.withOpacity(0.7)),
                    ),
                    Positioned(
                      right: 30.w,
                      bottom: 0.3.h,
                      child: Icon(Icons.circle,
                          size: 5, color: Colors.greenAccent.withOpacity(0.8)),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_user,
                            color: Colors.white, size: 20),
                        SizedBox(width: 2.w),
                        Text(
                          'OK',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildTimePanel({
    required String title,
    required IconData icon,
    required List<Color> headerColors,
    required Color bodyColor,
    required Color accentColor,
    required String resultLabel,
    required String resultValue,
    required String bidLabel,
    required String bidValue,
  }) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 2.5.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: headerColors),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(icon, color: headerColors.last, size: 13),
                  ),
                  SizedBox(width: 1.5.w),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(vertical: 1.6.h, horizontal: 2.5.w),
              color: bodyColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTimeRow(
                    icon: Icons.access_time_rounded,
                    accent: accentColor,
                    iconBg: accentColor.withOpacity(0.12),
                    label: resultLabel,
                    value: resultValue,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 1.h),
                    child: Container(height: 1, color: accentColor.withOpacity(0.2)),
                  ),
                  _buildTimeRow(
                    icon: Icons.access_time_rounded,
                    accent: accentColor,
                    iconBg: accentColor.withOpacity(0.12),
                    label: bidLabel,
                    value: bidValue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow({
    required IconData icon,
    required Color accent,
    required Color iconBg,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: accent, size: 15),
        ),
        SizedBox(width: 2.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                softWrap: true,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                  letterSpacing: 0.2,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 0.3.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  
  Future _fetchBalance() async {
    if (mounted && _balance == 0.0 && !_initialLoading) {
      setState(() => _loadingBalance = true);
    }

    try {
      final data = await ApiClient.get(
        balanceFetchEndpoint,
        queryParams: {
          'mobile': widget.mobile,
          't': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      if (data['success'] == true && mounted) {
        final double newBalance = (data['data']['balance'] as num).toDouble();

        if (_initialLoading) {
          _balance = newBalance;
        } else {
          setState(() {
            _balance = newBalance;
            _loadingBalance = false;
          });
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble(_cacheKeyBalance, newBalance);
        return;
      }
    } catch (e) {
      debugPrint('Error fetching balance: $e');
    }

    if (mounted && !_initialLoading) {
      setState(() => _loadingBalance = false);
    }
  }

  Future _fetchGames() async {
    if (_games.isEmpty && mounted && !_initialLoading) {
      setState(() => _loadingGames = true);
    }

    try {
      final data = await ApiClient.post(gamesEndpoint, {
        'mobile': widget.mobile,
      });

      if (data['success'] == true && mounted) {
        final newGames =
            (data['data'] as List)
                .map((j) => Game.fromJson(j as Map<String, dynamic>))
                .toList();

        if (_initialLoading) {
          _games = newGames;
        } else {
          setState(() {
            _games = newGames;
            _loadingGames = false;
          });
        }

        final prefs = await SharedPreferences.getInstance();
        final gamesJson =
            newGames
                .map(
                  (g) => {
                    'game_id': g.gameId,
                    'game_name': g.gameName,
                    'game_number': g.gameNumber,
                    'full_result': g.fullResult,
                    'open': g.open,
                    'close': g.close,
                    'open_bid_last': g.openBidLast,
                    'close_bid_last': g.closeBidLast,
                    'status_text': g.statusText,
                    'disabled': g.disabled,
                  },
                )
                .toList();
        await prefs.setString(_cacheKeyGames, jsonEncode(gamesJson));
        return;
      }
    } catch (e) {
      debugPrint('Error fetching games: $e');
    }

    if (mounted && !_initialLoading) {
      setState(() => _loadingGames = false);
    }
  }

  Widget _buildBannerWidget() {
    if (!_bannerEnabled || _bannerImageUrl.isEmpty || !_bannerValid) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap:
          _bannerLinkUrl.isNotEmpty ? () => _launchURL(_bannerLinkUrl) : null,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: _bannerImageUrl,
            width: double.infinity,
            height: 180,
            fit: BoxFit.cover,
            cacheKey: _bannerImageUrl.replaceAll(RegExp(r'\?t=\d+'), ''),
            memCacheWidth: 1200,
            memCacheHeight: 500,
            maxWidthDiskCache: 1200,
            maxHeightDiskCache: 500,
            fadeInDuration: Duration.zero,
            fadeOutDuration: Duration.zero,
            placeholderFadeInDuration: Duration.zero,
            placeholder: (context, url) => const SizedBox(height: 180),
            errorWidget:
                (context, url, error) => Container(
                  height: 180,
                  color: Colors.grey[200],
                  child: const Icon(
                    Icons.broken_image,
                    size: 50,
                    color: Colors.grey,
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Future<void> _preloadBanner() async {
    if (_bannerImageUrl.isNotEmpty && mounted) {
      try {
        await precacheImage(
          NetworkImage(_bannerImageUrl),
          context,
          size: const Size(1200, 500),
        );
      } catch (_) {}
    }
  }

  // ⚠️ SSE (Server-Sent Events) is a persistent streaming connection, not a
  // single request/response — ApiClient can't wrap this. Left as raw
  // HttpClient intentionally.
  Future<void> _listenForSse() async {
    while (_sseActive) {
      try {
        final req = await _sseClient.getUrl(Uri.parse(gamesSseUrl));
        req.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
        final resp = await req.close();

        String? lastEvent;
        await for (var line in resp
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
          if (!_sseActive) break;

          if (line.startsWith('event: ')) {
            lastEvent = line.substring(7).trim();
          } else if (line.startsWith('data: ') && lastEvent == 'games') {
            final payload = line.substring(6);
            final updated =
                (jsonDecode(payload) as List)
                    .cast<Map<String, dynamic>>()
                    .map((j) => Game.fromJson(j))
                    .toList();

            if (mounted) {
              setState(() {
                _games = updated;
                _loadingGames = false;
              });
            }
          }
          if (line.isEmpty) lastEvent = null;
        }
      } catch (_) {
        await Future.delayed(const Duration(seconds: 5));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawerEnableOpenDragGesture: true,
      drawer: AppDrawer(
        mobile: widget.mobile,
        appName: _appName,
        appLogoUrl: _appLogoUrl,
        settingsLoaded: _settingsLoaded,
        onRefresh: _refreshAll,
      ),
      appBar: AppBar(
        backgroundColor: Colors.deepOrange,
        leading: Builder(
          builder: (ctx) {
            return IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            );
          },
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _settingsLoaded && _appName.isNotEmpty ? _appName : 'SAI ONLINE',
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child:
                _loadingBalance
                    ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _balance.toStringAsFixed(2),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        color: const Color(0xFFE80800),
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 2.w),
          children: [
            _buildTopSection(),
            SizedBox(height: 2.h),
            ContactRow(
              whatsappNumber: _whatsappNumber,
              telegramUsername: _telegramUsername,
            ),
            SizedBox(height: 2.h),
            if (_bannerEnabled && _bannerImageUrl.isNotEmpty)
              _buildBannerWidget(),
            SizedBox(height: 3.h),
            if (!_loadingGames && _games.isEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4.h),
                child: Center(
                  child: Text(
                    'No games available',
                    style: TextStyle(fontSize: 16.sp, color: Colors.black54),
                  ),
                ),
              ),
            if (!_loadingGames && _games.isNotEmpty)
              ..._games.map((g) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 2.h),
                  child: _buildGameCard(
                    title: g.gameName,
                    result: g.fullResult,
                    status: g.statusText,
                    statusColor: g.disabled ? Colors.red : Colors.green,
                    disabled: g.disabled,
                    onPlayGame: () async {
                      if (g.disabled) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Game is closed')),
                        );
                      } else {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => GameSelectionPage(
                                  gameId: g.gameId,
                                  gameNumber: g.gameNumber,
                                  mobile: widget.mobile,
                                ),
                          ),
                        );
                        _refreshAll();
                      }
                    },
                    onChart: () => _showGameTimeDialog(g),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSection() => Padding(
    padding: const EdgeInsets.all(8),
    child: Row(
      children: [
        Expanded(
          child: _buildTopButton(
            icon: Icons.add,
            label: 'Add Points',
            onTap: () async {
              final double? addedAmount = await Navigator.push<double?>(
                context,
                MaterialPageRoute(
                  builder: (_) => AddWalletScreen(mobile: widget.mobile),
                ),
              );

              if (addedAmount != null && addedAmount > 0) {
                try {
                  await ApiClient.post(balanceAddEndpoint, {
                    'mobile': widget.mobile,
                    'amount': addedAmount,
                  });
                } catch (e) {
                  debugPrint('Error adding wallet amount: $e');
                }
              }

              _refreshAll();
            },
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _buildTopButton(
            icon: Icons.arrow_downward,
            label: 'Withdraw',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WithdrawPointsScreen(mobile: widget.mobile),
                ),
              );
              _refreshAll();
            },
          ),
        ),
      ],
    ),
  );

  Widget _buildTopButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.deepOrange,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 3.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8.w,
              height: 8.w,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(icon, color: Colors.deepOrange, size: 22.sp),
              ),
            ),
            SizedBox(width: 1.w),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17.sp,
                fontWeight: FontWeight.bold,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildGameCard({
    required String title,
    required String result,
    required String status,
    required Color statusColor,
    required bool disabled,
    required VoidCallback onPlayGame,
    required VoidCallback onChart,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.sp),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 0.5.h),
                Text(
                  result.isEmpty || result == '---' ? 'Result Awaited' : result,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color:
                        result.isEmpty || result == '---'
                            ? Colors.grey
                            : const Color(0xFF5B0502),
                  ),
                ),
                SizedBox(height: 1.h),
                Chip(
                  label: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                    ),
                  ),
                  backgroundColor: statusColor.withValues(alpha: 0.1),
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
              ],
            ),
          ),
          SizedBox(width: 2.w),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  iconSize: 30.sp,
                  icon: Icon(
                    Icons.access_time,
                    color: disabled ? Colors.grey : Colors.deepOrange,
                  ),
                  onPressed: onChart,
                ),
                Text(
                  'Game Time',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: disabled ? Colors.grey : Colors.deepOrange,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  iconSize: 30.sp,
                  icon: Icon(
                    Icons.play_circle_fill,
                    color: disabled ? Colors.grey : Colors.deepOrange,
                  ),
                  onPressed: onPlayGame,
                ),
                Text(
                  'Play Game',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: disabled ? Colors.grey : Colors.deepOrange,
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

class ContactRow extends StatelessWidget {
  final String whatsappNumber;
  final String telegramUsername;

  const ContactRow({
    super.key,
    required this.whatsappNumber,
    required this.telegramUsername,
  });

  Future<void> _openWhatsApp(BuildContext context) async {
    final whatsappAppUri = Uri.parse('whatsapp://send?phone=91$whatsappNumber');
    final whatsappBizUri = Uri.parse('wb://send?phone=91$whatsappNumber');
    final whatsappWebUri = Uri.parse('https://wa.me/91$whatsappNumber');

    try {
      if (await canLaunchUrl(whatsappAppUri)) {
        await launchUrl(whatsappAppUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      if (await canLaunchUrl(whatsappBizUri)) {
        await launchUrl(whatsappBizUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      if (await canLaunchUrl(whatsappWebUri)) {
        await launchUrl(whatsappWebUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp.')));
  }

  Future<void> _openTelegram(BuildContext context) async {
    final telegramAppUri = Uri.parse('tg://resolve?domain=$telegramUsername');
    final telegramWebUri = Uri.parse('https://t.me/$telegramUsername');

    try {
      if (await canLaunchUrl(telegramAppUri)) {
        await launchUrl(telegramAppUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      if (await canLaunchUrl(telegramWebUri)) {
        await launchUrl(telegramWebUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open Telegram.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => _openWhatsApp(context),
            child: Row(
              children: [
                Icon(Icons.chat, color: Colors.green, size: 22.sp),
                const SizedBox(width: 4),
                const Text(
                  'WhatsApp',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          SizedBox(width: 20.w),
          GestureDetector(
            onTap: () => _openTelegram(context),
            child: Row(
              children: [
                Icon(Icons.telegram, color: Colors.blue, size: 22.sp),
                const SizedBox(width: 4),
                const Text(
                  'Telegram',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Game model unchanged
class Game {
  final int gameId;
  final String gameName;
  final String gameNumber;
  final String fullResult;
  final String open;
  final String close;
  final String openBidLast;
  final String closeBidLast;
  final String statusText;
  final bool disabled;

  Game({
    required this.gameId,
    required this.gameName,
    required this.gameNumber,
    required this.fullResult,
    required this.open,
    required this.close,
    required this.openBidLast,
    required this.closeBidLast,
    required this.statusText,
    required this.disabled,
  });

  factory Game.fromJson(Map<String, dynamic> j) => Game(
    gameId: j['game_id'] as int,
    gameName: j['game_name'] as String,
    gameNumber: j['game_number'].toString(),
    fullResult: (j['full_result'] ?? j['fullresult'] ?? '---').toString(),
    open: j['open'] as String,
    close: j['close'] as String,
    openBidLast: j['open_bid_last'] as String,
    closeBidLast: j['close_bid_last'] as String,
    statusText: j['status_text'] as String,
    disabled: j['disabled'] as bool,
  );
}
