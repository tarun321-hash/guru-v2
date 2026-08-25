// lib/Screen/app_drawer.dart

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'package:guru/dashboard/drawer/myaccount.dart';
import 'package:guru/dashboard/home/results.dart';
import 'package:guru/dashboard/drawer/game_rates.dart';
import 'package:guru/dashboard/home/add.dart';
import 'package:guru/dashboard/home/passbook.dart';
import 'package:guru/dashboard/home/withdraw.dart';
import 'package:guru/authentication/presentaion/screens/login.dart';
import 'package:guru/dashboard/drawer/payment_receipt_page.dart';

// ═══════════════════════════════════════════════════════════════════════
// Shared palette for the drawer's dark header + colored icon badges
// ═══════════════════════════════════════════════════════════════════════
class _DrawerColors {
  static const Color headerBg = Color(0xFF141414);
  static const Color ringGold = Color(0xFFF5B301);
  static const Color panelBg = Colors.white;
  static const Color titleText = Color(0xFF1A1A1A);
  static const Color subtleDivider = Color(0xFFEDEDED);
}

class AppDrawer extends StatefulWidget {
  final String mobile;
  final String appName;
  final String appLogoUrl;
  final bool settingsLoaded;
  final VoidCallback onRefresh;

  // 🔌 Native channel to get APK path (must match MainActivity)
  static const MethodChannel _apkChannel = MethodChannel('guru/apk_share');

  const AppDrawer({
    super.key,
    required this.mobile,
    required this.appName,
    required this.appLogoUrl,
    required this.settingsLoaded,
    required this.onRefresh,
  });

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  // ✅ FIX: stores username fetched from API
  String _username = '';
  static const String _usernameKey = 'cached_username';

  @override
  void initState() {
    super.initState();
    _loadCachedUsername();
    _fetchUsername();
  }

  Future<void> _loadCachedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_usernameKey) ?? '';
    if (cached.isNotEmpty && mounted) {
      setState(() => _username = cached);
    }
  }

  Future<void> _fetchUsername() async {
    try {
      final body = await ApiClient.post('get_profile_api.php', {
        'mobile': widget.mobile,
      });
      if (body['status'] == 'success') {
        if (mounted) {
          final name = body['data']['username'] ?? '';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_usernameKey, name);
          setState(() => _username = name);
        }
      }
    } on ApiException catch (_) {
      // Silent fail — the cached username (if any) stays shown.
    }
  }

  // 🔄 Share installed APK
  Future<void> _shareApp(BuildContext context) async {
    if (!Platform.isAndroid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('APK sharing is available only on Android.'),
        ),
      );
      return;
    }

    try {
      final String? apkPath = await AppDrawer._apkChannel.invokeMethod(
        'getApkPath',
      );
      if (apkPath == null || apkPath.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not find app file to share.')),
        );
        return;
      }

      await Share.shareXFiles([
        XFile(apkPath),
      ], text: 'Install Guru Game App using this APK.');
    } on PlatformException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing app: ${e.message}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unexpected error while sharing app.')),
      );
    }
  }

  // ─── Reusable drawer row builder (keeps onTap logic untouched below) ───
  Widget _drawerItem({
    required IconData icon,
    required Color badgeColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        color: _DrawerColors.titleText,
                        fontSize: 16.5.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey[400], size: 22),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 72),
          child: Divider(
            color: _DrawerColors.subtleDivider,
            thickness: 1,
            height: 1,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.8,
      child: Drawer(
        backgroundColor: _DrawerColors.panelBg,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ═══════════════════════════════════════════════════════
            // DRAWER HEADER
            // ═══════════════════════════════════════════════════════
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _DrawerColors.headerBg,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.only(
                top: 56,
                bottom: 24,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: _DrawerColors.ringGold,
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/logo_guruji.png',
                          width: 126,
                          height: 116,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    (_username.isNotEmpty ? _username : '---').toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2ECC71),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Icon(
                          Icons.call,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.mobile,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ═══════════════════════════════════════════════════════
            // DRAWER MENU ITEMS
            // ═══════════════════════════════════════════════════════

            // My Profile
            _drawerItem(
              icon: Icons.person,
              badgeColor: const Color(0xFF2979FF),
              title: 'My Profile',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MyAccountPage(mobile: widget.mobile),
                  ),
                );
                // Refresh username in case user changed it
                _fetchUsername();
                widget.onRefresh();
              },
            ),

            // My Game History
            _drawerItem(
              icon: Icons.bar_chart,
              badgeColor: const Color(0xFFE53935),
              title: 'My Game History',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ResultsPage(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            // Payment Receipts
            _drawerItem(
              icon: Icons.table_chart,
              badgeColor: const Color(0xFF00BCD4),
              title: 'Payment Receipts',
              onTap: () async {
                await Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => PaymentReceiptPage()));
                widget.onRefresh();
              },
            ),

            // Game Rates
            _drawerItem(
              icon: Icons.attach_money,
              badgeColor: const Color(0xFFFFA000),
              title: 'Game Rates',
              onTap: () async {
                await Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => GameRatesPage()));
                widget.onRefresh();
              },
            ),

            // Wallet
            _drawerItem(
              icon: Icons.account_balance_wallet,
              badgeColor: const Color(0xFF8E24AA),
              title: 'Wallet',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddWalletScreen(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            // Transaction History
            _drawerItem(
              icon: Icons.swap_horiz,
              badgeColor: const Color(0xFF00ACC1),
              title: 'Transaction History',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PassbookPage(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            // Withdraw
            _drawerItem(
              icon: Icons.arrow_downward,
              badgeColor: const Color(0xFFE53935),
              title: 'Withdraw',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => WithdrawPointsScreen(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            // How to Play
            _drawerItem(
              icon: Icons.play_arrow_rounded,
              badgeColor: const Color(0xFF7CB342),
              title: 'How to Play',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => const LinksListScreen(
                          title: 'How to Play',
                          apiUrl: 'get_how_to_play.php',
                          isFullChart: false,
                        ),
                  ),
                );
              },
            ),

            // Full Chart
            _drawerItem(
              icon: Icons.table_chart,
              badgeColor: const Color(0xFFEC407A),
              title: 'Full Chart',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => const LinksListScreen(
                          title: 'Full Charts',
                          apiUrl: 'get_full_charts.php',
                          isFullChart: true,
                        ),
                  ),
                );
              },
            ),

            // Share App
            _drawerItem(
              icon: Icons.share,
              badgeColor: const Color(0xFF3949AB),
              title: 'Share App',
              onTap: () {
                Navigator.pop(context);
                _shareApp(context);
              },
            ),

            // Log Out
            _drawerItem(
              icon: Icons.logout,
              badgeColor: const Color(0xFFFF7043),
              title: 'Log Out',
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', false);
                await Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => LoginPage()),
                );
                widget.onRefresh();
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class LinksListScreen extends StatefulWidget {
  final String title;
  // Relative endpoint (e.g. 'get_how_to_play.php') — resolved against
  // ApiClient.baseUrl, not a full URL.
  final String apiUrl;
  final bool isFullChart;

  const LinksListScreen({
    super.key,
    required this.title,
    required this.apiUrl,
    this.isFullChart = false,
  });

  @override
  LinksListScreenState createState() => LinksListScreenState();
}

class LinksListScreenState extends State<LinksListScreen> {
  List items = [];
  bool loading = true;
  ApiException? _loadError;

  String get _cacheKey => 'links_cache_${widget.apiUrl.hashCode}';

  // Accent color cycling through cards — used for the icon gradient, divider,
  // subtitle, trailing chevron button, and the bottom-right swoosh accent.
  static const List<Color> _accentColors = [
    Color(0xFFFF5722), // orange
    Color(0xFF2962FF), // blue
    Color(0xFF7B1FA2), // purple
    Color(0xFF2E7D32), // green
    Color(0xFFE91E63), // pink
    Color(0xFF00ACC1), // teal
    Color(0xFFFF5722), // orange (repeat cycle)
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadFromCache();
    await fetchItems();
  }

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(_cacheKey);
      if (cachedData != null && mounted) {
        final List decoded = jsonDecode(cachedData);
        setState(() {
          items = decoded;
          loading = false;
        });
      }
    } catch (e) {
      // Cache load failed, continue
    }
  }

  Future<void> fetchItems() async {
    if (mounted) setState(() => _loadError = null);

    try {
      final json = await ApiClient.get(widget.apiUrl);
      if (json['success'] == true) {
        final List newItems = json['data'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(newItems));
        if (mounted) {
          setState(() {
            items = newItems;
            loading = false;
            _loadError = null;
          });
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          // Only surface the error state if we have nothing cached to show.
          _loadError = items.isEmpty ? e : null;
        });
      }
    }
  }

  Future<void> launch(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open link')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        titleSpacing: 0,
        leadingWidth: 68,
        // ✅ UI ONLY: warm gradient header instead of a flat color, matching
        // the reference design.
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF6A00), Color(0xFFFF3D00)],
            ),
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.6),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (loading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.deepOrange,
          strokeWidth: 3,
        ),
      );
    }

    if (_loadError != null && items.isEmpty) {
      final error = _loadError!;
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
              ApiClient.errorTitle(error.type),
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              error.message,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: ElevatedButton.icon(
              onPressed: fetchItems,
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

    if (!loading && items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.isFullChart ? Icons.table_chart : Icons.play_arrow,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No items available',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchItems,
      color: Colors.deepOrange,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: items.length,
        itemBuilder: (ctx, i) {
          final item = items[i];
          final accent = _accentColors[i % _accentColors.length];

          // Derive a title/subtitle split similar to the reference design.
          String title = (item['title'] ?? 'No Title').toString();
          title =
              title
                  .replaceAll(
                    RegExp(r'\s*FULL CHART\s*$', caseSensitive: false),
                    '',
                  )
                  .replaceAll(
                    RegExp(r'\s*PANEL CHART\s*$', caseSensitive: false),
                    '',
                  )
                  .trim();
          final String subtitle =
              (item['subtitle'] ?? (widget.isFullChart ? 'FULL CHART' : ''))
                  .toString();

          return _buildLinkCard(
            title: title,
            subtitle: subtitle,
            accent: accent,
            onTap: () => launch(item['link']),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Card — rounded-square gradient icon with a white play button, colored
  // divider, title/subtitle, tinted trailing chevron button, and a
  // decorative color swoosh in the bottom-right corner — matches the
  // reference design.
  // ---------------------------------------------------------------------
  Widget _buildLinkCard({
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      // ── Rounded-square gradient icon with white play button ──
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            colors: [
                              Color.lerp(accent, Colors.white, 0.18)!,
                              accent,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: accent,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // ── Colored divider line ──
                      Container(width: 2.4, height: 34, color: accent),
                      const SizedBox(width: 14),

                      // ── Title / subtitle ──
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.black87,
                                letterSpacing: 0.2,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                subtitle.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // ── Trailing tinted chevron button ──
                      // Container(
                      //   width: 38,
                      //   height: 38,
                      //   decoration: BoxDecoration(
                      //     shape: BoxShape.circle,
                      //     color: accent.withOpacity(0.12),
                      //   ),
                      //   child: Icon(
                      //     Icons.chevron_right,
                      //     color: accent,
                      //     size: 24,
                      //   ),
                      // ),
                    ],
                  ),
                ),

                // ── Decorative bottom-right color swoosh ──
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 64,
                    height: 16,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(32),
                      ),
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

// ═══════════════════════════════════════════════════════════════════════
// Small dotted-pattern decoration used on the card's left color block
// ═══════════════════════════════════════════════════════════════════════
class _DotGrid extends StatelessWidget {
  final Color color;
  const _DotGrid({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 14,
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        children: List.generate(9, (_) {
          return Container(
            width: 3,
            height: 3,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          );
        }),
      ),
    );
  }
}
