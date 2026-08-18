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
    final appBar = AppBar(
      title: Text(
        _gameName.isNotEmpty ? _gameName : 'Select Game',
        style: TextStyle(
          color: const Color(0xFF5B0502),
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Colors.white,
      leading: const BackButton(color: Color(0xFF5B0502)),
      elevation: 0,
    );

    if (_noInternet) {
      return Scaffold(
        appBar: appBar,
        backgroundColor: Colors.white,
        body: ListView(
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
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      backgroundColor: Colors.grey[200],
      body:
          _error != null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.deepOrange,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _fetchOptions,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              )
              : _options.isEmpty
              ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.deepOrange,
                  strokeWidth: 3,
                ),
              )
              : SingleChildScrollView(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                child: Column(
                  children: [
                    for (int i = 0; i < _options.length; i += 2)
                      Padding(
                        padding: EdgeInsets.only(bottom: 2.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildOption(_options[i]),
                            if (i + 1 < _options.length)
                              _buildOption(_options[i + 1]),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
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

  Widget _buildOption(SubGame sg) {
    final isSessionGated =
        sg.label == 'Jodi Digit' ||
        sg.label == 'Full Sangam' ||
        sg.label == 'Jodi Family' ||
        sg.label == 'Half Sangam';
    final isClosed = isSessionGated && !sg.enabled;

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
      child: Column(
        children: [
          Container(
            height: 20.h,
            width: 35.w,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 2,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Image.asset(
                sg.imagePath,
                width: 60,
                height: 60,
                color: isClosed ? Colors.grey : Colors.deepOrange,
              ),
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            sg.label,
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.bold,
              color: isClosed ? Colors.grey : Colors.black,
            ),
          ),
        ],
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
