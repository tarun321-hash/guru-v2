import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:guru/dashboard/drawer/single_digit_page.dart'
    show SingleDigitPage;
import 'package:guru/dashboard/drawer/single_panna_page.dart'
    show SinglePannaPage;
import 'package:guru/dashboard/drawer/double_panna_page.dart'
    show DoublePannaPage;
import 'package:guru/dashboard/drawer/triple_panna_page.dart'
    show TriplePannaPage;
import 'package:guru/dashboard/drawer/jodi_digit_page.dart' show JodiDigitPage;
import 'package:guru/dashboard/drawer/half_sangam_page.dart'
    show HalfSangamPage;
import 'package:guru/dashboard/drawer/full_sangam_page.dart'
    show FullSangamPage;
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';
import 'package:guru/dashboard/drawer/jodi_panel_page.dart' show JodiPanelPage;
import 'package:guru/dashboard/drawer/panel_family_page.dart'
    show PanelFamilyPage;
import 'package:guru/dashboard/drawer/sp_dp_tp_page.dart' show SpDpTpPage;
import 'package:shared_preferences/shared_preferences.dart';

class GameSelectionPage extends StatefulWidget {
  final int gameId; // DB primary key
  final String gameNumber;
  final String mobile; // user's mobile

  const GameSelectionPage({
    super.key,
    required this.gameId,
    required this.gameNumber,
    required this.mobile,
  });

  @override
  _GameSelectionPageState createState() => _GameSelectionPageState();
}

class _GameSelectionPageState extends State<GameSelectionPage> {
  bool _loading = true;
  String? _error;
  String _gameName = '';
  List<SubGame> _options = [];
  bool _noInternet = false;

  String get _cacheKey => 'game_options_${widget.gameId}';

  // ✅ UI ONLY: color palette cycled per card (order matches the reference design)
  static const List<Color> _cardColors = [
    Color(0xFFFF5722), // orange - Single Digit
    Color(0xFF009688), // teal - Jodi Digit
    Color(0xFF7B1FA2), // purple - Jodi Family
    Color(0xFFFF9800), // amber - Panel Family
    Color(0xFF1E88E5), // blue - SP DP TP
    Color(0xFF43A047), // green - Single Panna
    Color(0xFFE91E63), // pink - Double Panna
    Color(0xFF03A9F4), // light blue - Half Sangam / others
  ];

  Color _colorForIndex(int i) => _cardColors[i % _cardColors.length];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadFromCache();
    await _fetchOptions();
  }

  // ✅ Load from SharedPreferences cache
  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(_cacheKey);

      if (cachedData != null && mounted) {
        final Map<String, dynamic> decoded = jsonDecode(cachedData);

        setState(() {
          _gameName = decoded['gameName'] as String;
          _options =
              (decoded['options'] as List)
                  .map((e) => SubGame.fromJson(e as Map<String, dynamic>))
                  .toList();
          _loading = false; // ✅ Hide loader if cache exists
        });
      }
    } catch (e) {
      // Cache load failed, continue with API fetch
    }
  }

  // ✅ Fetch fresh data via ApiClient and save to cache
  Future<void> _fetchOptions() async {
    if (_options.isEmpty && mounted) {
      setState(() => _loading = true);
    }

    try {
      final j = await ApiClient.post('play_games_api.php', {
        'game_id': widget.gameId,
        'game_number': widget.gameNumber,
      });

      if (j['success'] != true) {
        throw ApiException(
          ApiErrorType.serverError,
          j['message'] ?? 'API error',
        );
      }

      final String gameName = j['game_name'] as String;
      final List<SubGame> options =
          (j['options'] as List)
              .map((e) => SubGame.fromJson(e as Map<String, dynamic>))
              .toList();

      // ✅ Save to SharedPreferences cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'gameName': gameName,
          'options':
              options
                  .map(
                    (o) => {
                      'label': o.label,
                      'imagePath': o.imagePath,
                      'enabled': o.enabled,
                    },
                  )
                  .toList(),
        }),
      );

      if (mounted) {
        setState(() {
          _gameName = gameName;
          _options = options;
          _loading = false;
          _error = null;
          _noInternet = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        if (e.type == ApiErrorType.noInternet) {
          setState(() {
            _loading = false;
            _noInternet = true; // show offline UI
          });
        } else {
          setState(() {
            _loading = false;
            _error = e.message;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'unable to load games, please check your internet';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: SafeArea(
        child: Column(
          children: [_buildHeader(), Expanded(child: _buildBody())],
        ),
      ),
    );
  }

  // ✅ UI ONLY: custom header replacing the plain AppBar, styled like the reference design
  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 1.5.h, 4.w, 1.5.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.arrow_back, color: Color(0xFF5B0502)),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  _gameName.isNotEmpty
                      ? _gameName.toUpperCase()
                      : 'SELECT GAME',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF5B0502),
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 0.8.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 30,
                      height: 1,
                      color: Colors.grey.shade400,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.diamond,
                        size: 8,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 1,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 44), // balances the back button
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_noInternet) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 88),
          Icon(Icons.wifi_off_rounded, size: 46, color: Colors.grey.shade500),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              'Unable to connect. Please check your internet connection and try again.',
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
              onPressed: () {
                setState(() {
                  _noInternet = false;
                  _loading = true;
                });
                _fetchOptions();
              },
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

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _error!,
              style: const TextStyle(color: Colors.deepOrange, fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchOptions,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    if (_options.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.deepOrange,
          strokeWidth: 3,
        ),
      );
    }

    // ✅ UI ONLY: 2-column grid, sized so at least 8 cards (4 rows) fit on screen
    const int crossAxisCount = 2;
    const int minVisibleRows = 4; // guarantees >= 8 cards visible at once
    final double hPad = 8.w + 3.w; // matches GridView horizontal padding below
    final double crossSpacing = 4.5.w;
    final double mainSpacing = 2.h;

    return LayoutBuilder(
      builder: (context, constraints) {
        final int totalRows = (_options.length / crossAxisCount).ceil();
        final int rowsToFit =
            totalRows < minVisibleRows ? totalRows : minVisibleRows;

        final double availableWidth = constraints.maxWidth - hPad;
        final double cellWidth =
            (availableWidth - crossSpacing * (crossAxisCount - 1)) /
            crossAxisCount;

        final double availableHeight = constraints.maxHeight;
        final double cellHeight =
            (availableHeight - mainSpacing * (rowsToFit - 1)) / rowsToFit;

        final double aspectRatio = (cellWidth / cellHeight).clamp(0.55, 1.1);
        // Shrinks icon/font/spacing together when cards get compact.
        final double scale = (cellHeight / 165).clamp(0.62, 1.0);

        return GridView.builder(
          padding: EdgeInsets.fromLTRB(4.w, 0.h, 3.w, 2.h),
          physics:
              totalRows <= minVisibleRows
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
          itemCount: _options.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: crossSpacing,
            mainAxisSpacing: mainSpacing,
            childAspectRatio: aspectRatio,
          ),
          itemBuilder: (context, index) {
            return _buildOption(_options[index], index, scale);
          },
        );
      },
    );
  }

  void showBidClosedDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder:
          (_) => Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            insetPadding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            clipBehavior: Clip.none,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: -30,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.deepOrange,
                    child: Icon(Icons.close, color: Colors.white, size: 30),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 46, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Sorry !',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Bid time is closed for the day',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: Colors.deepOrange,
                        ),
                      ),
                      SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            shape: StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            'OK',
                            style: TextStyle(
                              fontSize: 16.sp,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  // ✅ UI ONLY: card layout — colored left border, gradient circular icon,
  // bold label with underline accent, trailing chevron. Tap logic unchanged.
  // `scale` (0.62–1.0) shrinks icon/font/spacing together so cards fit the
  // available grid height without overflowing.
  Widget _buildOption(SubGame sg, int index, double scale) {
    final isSessionGated =
        sg.label == 'Jodi Digit' ||
        sg.label == 'Full Sangam' ||
        sg.label == 'Jodi Family' ||
        sg.label == 'Half Sangam';
    final isClosed = isSessionGated && !sg.enabled;
    final Color accent = isClosed ? Colors.grey : _colorForIndex(index);

    final double iconCircle = 98 * scale;
    final double iconSize = 45 * scale;
    final double fontSize = (17 * scale).clamp(10.5, 14).toDouble();
    final double chevronSize = (44 * scale).clamp(14, 24).toDouble();
    final double underlineWidth = 34 * scale;

    return GestureDetector(
      onTap: () {
        if (isClosed) {
          showBidClosedDialog(context);
          return;
        }
        switch (sg.label) {
          case 'Single Digit':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => SingleDigitPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Single Panna':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => SinglePannaPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Double Panna':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => DoublePannaPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Triple Panna':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => TriplePannaPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Jodi Digit':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => JodiDigitPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Jodi Family':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => JodiPanelPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Panel Family':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => PanelFamilyPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'SP DP TP':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => SpDpTpPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Half Sangam':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => HalfSangamPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          case 'Full Sangam':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => FullSangamPage(
                      mobile: widget.mobile,
                      gameId: widget.gameId,
                      gameName: _gameName,
                    ),
              ),
            );
            break;
          default:
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Coming soon: ${sg.label}')));
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border(left: BorderSide(color: accent, width: 4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(
          horizontal: 3.w,
          vertical: (2.2 * scale).h,
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: accent,
                  size: chevronSize,
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: iconCircle,
                    height: iconCircle,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        radius: 1.1,
                        colors: [
                          Color.lerp(accent, Colors.white, 0.15)!,
                          accent,
                        ],
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        sg.imagePath,
                        width: 30.w,
                        height: 6.h,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: (1.4 * scale).h),
                  Text(
                    sg.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: isClosed ? Colors.grey : const Color(0xFF1B1B3A),
                    ),
                  ),
                  SizedBox(height: (0.6 * scale).h),
                  Row(
                    children: [
                      SizedBox(width: 8.w),
                      Container(
                        width: underlineWidth,
                        height: 3,
                        color: accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubGame {
  final String label;
  final String imagePath;
  final bool enabled;

  SubGame({
    required this.label,
    required this.imagePath,
    required this.enabled,
  });

  factory SubGame.fromJson(Map<String, dynamic> j) => SubGame(
    label: j['label'] as String,
    imagePath: j['imagePath'] as String,
    enabled: j['enabled'] as bool,
  );
}
