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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.75,
      child: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ═══════════════════════════════════════════════════════
            // DRAWER HEADER
            // ═══════════════════════════════════════════════════════
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.deepOrange,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.only(
                top: 48,
                bottom: 20,
                left: 16,
                right: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/logo_guruji.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _username.isNotEmpty ? _username : '---',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.mobile,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // ═══════════════════════════════════════════════════════
            // DRAWER MENU ITEMS
            // ═══════════════════════════════════════════════════════

            // My Profile
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(
                'My Profile',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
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

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // My Game History
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.bar_chart, color: Colors.white),
              ),
              title: Text(
                'My Game History',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ResultsPage(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // My Game History
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.table_chart, color: Colors.white),
              ),
              title: Text(
                'Payment Receipts',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => PaymentReceiptPage()));
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Game Rates
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.attach_money, color: Colors.white),
              ),
              title: Text(
                'Game Rates',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => GameRatesPage()));
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Wallet
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.account_balance_wallet, color: Colors.white),
              ),
              title: Text(
                'Wallet',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddWalletScreen(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Transaction History
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.account_balance_wallet, color: Colors.white),
              ),
              title: Text(
                'Transaction History',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PassbookPage(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Withdraw
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.arrow_downward, color: Colors.white),
              ),
              title: Text(
                'Withdraw',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => WithdrawPointsScreen(mobile: widget.mobile),
                  ),
                );
                widget.onRefresh();
              },
            ),

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // How to Play
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.play_circle_fill, color: Colors.white),
              ),
              title: Text(
                'How to Play',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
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

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Full Chart
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.table_chart, color: Colors.white),
              ),
              title: Text(
                'Full Chart',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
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

            Divider(color: Colors.grey[700], thickness: 0.5, height: 1),

            // Share App
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.share, color: Colors.white),
              ),
              title: Text(
                'Share App',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _shareApp(context);
              },
            ),

            const Divider(),

            // Log Out
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.deepOrange,
                child: Icon(Icons.logout, color: Colors.white),
              ),
              title: Text(
                'Log Out',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', false);
                await Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => LoginPage()),
                );
                widget.onRefresh();
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// LinksListScreen
// ═══════════════════════════════════════════════════════════════════════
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

  // 🎨 Color palette cycling through cards, matching the reference design
  static const List<List<Color>> _cardGradients = [
    [Color(0xFFFF7A00), Color(0xFFFF3D00)], // orange/red
    [Color(0xFF2979FF), Color(0xFF2962FF)], // blue
    [Color(0xFF9C27B0), Color(0xFF7B1FA2)], // purple
    [Color(0xFF66BB6A), Color(0xFF2E7D32)], // green
    [Color(0xFFFF4081), Color(0xFFE91E63)], // pink/red
    [Color(0xFF00BCD4), Color(0xFF0097A7)], // teal
    [Color(0xFFFFA000), Color(0xFFFF6F00)], // amber/orange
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
      backgroundColor: const Color(0xFFFFF8F3),
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                widget.isFullChart ? Icons.bar_chart : Icons.play_circle_fill,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.deepOrange,
        leading: const BackButton(color: Colors.white),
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
          final colors = _cardGradients[i % _cardGradients.length];
          final accent = colors[0];

          // Derive a title/subtitle split similar to the reference design.
          // If the API item already provides a subtitle, use it; otherwise
          // fall back to a generic label based on card type.
          String title = (item['title'] ?? 'No Title').toString();
          // Strip a trailing "FULL CHART" / "PANEL CHART" from the title —
          // the subtitle line already shows that, so keeping it in the
          // title just makes titles longer and inconsistent across cards.
          title = title
              .replaceAll(RegExp(r'\s*FULL CHART\s*$', caseSensitive: false), '')
              .replaceAll(RegExp(r'\s*PANEL CHART\s*$', caseSensitive: false), '')
              .trim();
          final String subtitle =
              (item['subtitle'] ?? (widget.isFullChart ? 'FULL CHART' : ''))
                  .toString();

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => launch(item['link']),
                  child: SizedBox(
                    height: 72,
                    child: Row(
                      children: [
                        // ── Left gradient icon block with dotted pattern ──
                        Container(
                          width: 48,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: colors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.6,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 6,
                                bottom: 6,
                                child: _DotGrid(color: Colors.white.withOpacity(0.6)),
                              ),
                            ],
                          ),
                        ),

                        // ── Title / subtitle ──
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // ── Trailing arrow circle ──
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent,
                            ),
                            child: const Icon(
                              Icons.chevron_right,
                              color: Colors.white,
                              size: 20,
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
        },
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