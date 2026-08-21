import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class SingleDigitPage extends StatefulWidget {
  final String mobile;
  final int gameId;
  final String gameName;

  const SingleDigitPage({
    super.key,
    required this.mobile,
    required this.gameId,
    required this.gameName,
  });

  @override
  _SingleDigitPageState createState() => _SingleDigitPageState();
}

class _SingleDigitPageState extends State<SingleDigitPage> {
  bool _loading = true, _submitting = false;
  ApiException? _loadError;

  String _openTime = '';
  String _closeTime = '';
  double? _balance;

  late List<TextEditingController> _digitCtrls;
  late List<TextEditingController> _amountCtrls;

  final List<Map<String, int>> _addedBids = [];

  DateTime _selectedDate = DateTime.now();
  String _session = '';

  // ✅ UI ONLY: accent color cycled per row — colors the digit-entry chip
  // and the ₹ suffix badge, matching the reference design.
  static const List<Color> _rowColors = [
    Color(0xFFFF7A00), // orange
    Color(0xFF7B1FA2), // purple
    Color(0xFF1E88E5), // blue
    Color(0xFF2E7D32), // green
    Color(0xFFE91E63), // pink
    Color(0xFF00ACC1), // teal
  ];

  Color _rowColor(int i) => _rowColors[i % _rowColors.length];

  DateTime _parseTime(String s) {
    try {
      final clean = s.replaceAll(RegExp(r'\s*IST\$'), '').trim();
      final dt = DateFormat('h:mm a').parse(clean);
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
    } catch (e) {
      return DateTime.now();
    }
  }

  String _computeSession(String open, String close) {
    if (open.isEmpty || close.isEmpty) return ''; // ✅ changed from 'Open'
    final now = DateTime.now();
    var o = _parseTime(open);
    var c = _parseTime(close);
    if (!c.isAfter(o)) c = c.add(const Duration(days: 1));
    return (now.isAfter(o) && now.isBefore(c)) ? 'Close' : 'Open';
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (d != null) setState(() => _selectedDate = d);
  }

  @override
  void initState() {
    super.initState();
    _digitCtrls = List.generate(10, (_) => TextEditingController());
    _amountCtrls = List.generate(10, (_) => TextEditingController());
    _fetchGameInfo();
  }

  @override
  void dispose() {
    for (var c in _digitCtrls) {
      c.dispose();
    }
    for (var c in _amountCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future _fetchGameInfo() async {
    try {
      final responses = await Future.wait([
        ApiClient.post('games_api.php', {'mobile': widget.mobile}),
        ApiClient.post('add_wallet_api.php', {'mobile': widget.mobile}),
      ]);

      final gJson = responses[0];
      final List<dynamic> gamesData = gJson['data'] as List;
      final game =
          gamesData.firstWhere(
                (g) => (g as Map)['game_id'] == widget.gameId,
                orElse: () => throw Exception('Game not found'),
              )
              as Map<String, dynamic>;

      final bJson = responses[1];

      if (mounted) {
        setState(() {
          _openTime = game['open'] as String;
          _closeTime = game['close'] as String;
          _session = _computeSession(_openTime, _closeTime);
          _balance = (bJson['data']['balance'] as num).toDouble();
          _loadError = null; // ✅ Clear on success
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = const ApiException(
            ApiErrorType.unknown,
            'Unable to connect with server. Please check your internet connection and try again.',
          );
          _loading = false;
        });
      }
    }
  }

  void _addBidsToList() {
    int addedCount = 0;
    for (int i = 0; i < 10; i++) {
      String dText = _digitCtrls[i].text.trim();
      String aText = _amountCtrls[i].text.trim();

      if (dText.isNotEmpty && aText.isNotEmpty) {
        int? digit = int.tryParse(dText);
        int? amount = int.tryParse(aText);

        if (digit != null &&
            amount != null &&
            digit >= 0 &&
            digit <= 9 &&
            amount >= 10) {
          setState(() {
            _addedBids.add({'digit': digit, 'amount': amount});
          });
          _digitCtrls[i].clear();
          _amountCtrls[i].clear();
          addedCount++;
        }
      }
    }

    if (addedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid digit (0-9) and amount (>=10)'),
        ),
      );
    } else {
      FocusScope.of(context).unfocus();
    }
  }

  void showSuccessPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 78.w,
                constraints: const BoxConstraints(maxWidth: 300),
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.18),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ---- Check icon with halo ring + scattered sparkles ----
                    SizedBox(
                      width: 140,
                      height: 130,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 14,
                            left: 8,
                            child: Icon(
                              Icons.auto_awesome,
                              color: const Color(0xFF1E4FD6),
                              size: 20,
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 24,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF1E4FD6),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 52,
                            right: 4,
                            child: Icon(
                              Icons.auto_awesome,
                              color: const Color(0xFF1E4FD6),
                              size: 16,
                            ),
                          ),
                          Positioned(
                            bottom: 26,
                            left: 16,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF1E4FD6),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 10,
                            right: 18,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF1E4FD6),
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          // soft halo behind the circle
                          Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF1E4FD6).withOpacity(0.07),
                            ),
                          ),
                          // main navy check circle
                          Container(
                            width: 82,
                            height: 82,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF13245E), Color(0xFF1E3A8A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF1E3A8A,
                                  ).withOpacity(0.4),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 40,
                              weight: 900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 0.6.h),
                    Text(
                      'Bid Placed!',
                      style: TextStyle(
                        color: const Color(0xFF0D2B4E),
                        fontSize: 24.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 1.4.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 10.w,
                          height: 1.4,
                          color: const Color(0xFF1E4FD6).withOpacity(0.35),
                        ),
                        SizedBox(width: 2.w),
                        Transform.rotate(
                          angle: 0.785,
                          child: Container(
                            width: 8,
                            height: 8,
                            color: const Color(0xFF1E4FD6),
                          ),
                        ),
                        SizedBox(width: 2.w),
                        Container(
                          width: 10.w,
                          height: 1.4,
                          color: const Color(0xFF1E4FD6).withOpacity(0.35),
                        ),
                      ],
                    ),
                    SizedBox(height: 1.4.h),
                    Text(
                      'Your bid has been placed successfully.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: 2.2.h),
                    // ---- "Good Luck" pill (display only — dialog still
                    // auto-closes on its own timer, same as before) ----
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 1.6.h),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF13245E), Color(0xFF1E3A8A)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E3A8A).withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Good Luck ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('🍀', style: TextStyle(fontSize: 18)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
    // 🔗 unchanged: auto-close the popup after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  // void showSuccessPopup() {
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder:
  //         (dialogContext) => Center(
  //           child: Material(
  //             color: Colors.transparent,
  //             child: Container(
  //               width: 68.w,
  //               constraints: const BoxConstraints(maxWidth: 260),
  //               padding: const EdgeInsets.all(
  //                 4,
  //               ), // equal white frame on all 4 sides
  //               decoration: BoxDecoration(
  //                 color: const Color(0xFF4CAF50),
  //                 borderRadius: BorderRadius.circular(26),
  //                 boxShadow: [
  //                   BoxShadow(
  //                     color: Colors.black.withOpacity(0.2),
  //                     blurRadius: 20,
  //                     offset: const Offset(0, 8),
  //                   ),
  //                 ],
  //               ),
  //               child: Container(
  //                 clipBehavior: Clip.antiAlias,
  //                 decoration: BoxDecoration(
  //                   color: Colors.white,
  //                   borderRadius: BorderRadius.circular(22),
  //                 ),
  //                 child: Column(
  //                   mainAxisSize: MainAxisSize.min,
  //                   children: [
  //                     SizedBox(height: 1.6.h),
  //                     // ---- Compact check icon (no decorative shapes) ----
  //                     Container(
  //                       width: 52,
  //                       height: 52,
  //                       decoration: BoxDecoration(
  //                         shape: BoxShape.circle,
  //                         color: Colors.white,
  //                         border: Border.all(
  //                           color: const Color(0xFF4CAF50),
  //                           width: 4.5,
  //                         ),
  //                       ),
  //                       child: const Icon(
  //                         Icons.check,
  //                         color: Color(0xFF4CAF50),
  //                         size: 28,
  //                         weight: 900,
  //                       ),
  //                     ),
  //                     SizedBox(height: 0.6.h),
  //                     Text(
  //                       'BID PLACED',
  //                       style: TextStyle(
  //                         color: const Color(0xFF0D2B4E),
  //                         fontSize: 17.sp,
  //                         fontWeight: FontWeight.w900,
  //                         letterSpacing: 0.5,
  //                       ),
  //                     ),
  //                     SizedBox(height: 0.2.h),
  //                     Text(
  //                       'Successfully!',
  //                       style: TextStyle(
  //                         color: const Color(0xFF4CAF50),
  //                         fontSize: 18.sp,
  //                         fontWeight: FontWeight.w600,
  //                         fontStyle: FontStyle.italic,
  //                       ),
  //                     ),
  //                     SizedBox(height: 1.h),
  //                     Row(
  //                       mainAxisAlignment: MainAxisAlignment.center,
  //                       children: [
  //                         Container(
  //                           width: 8.w,
  //                           height: 1,
  //                           color: Colors.grey.shade300,
  //                         ),
  //                         SizedBox(width: 1.5.w),
  //                         Transform.rotate(
  //                           angle: 0.785,
  //                           child: Container(
  //                             width: 6,
  //                             height: 6,
  //                             color: const Color(0xFF4CAF50),
  //                           ),
  //                         ),
  //                         SizedBox(width: 1.5.w),
  //                         Container(
  //                           width: 8.w,
  //                           height: 1,
  //                           color: Colors.grey.shade300,
  //                         ),
  //                       ],
  //                     ),
  //                     SizedBox(height: 0.7.h),
  //                     Padding(
  //                       padding: EdgeInsets.symmetric(horizontal: 5.w),
  //                       child: Text(
  //                         'Your bid has been placed successfully.',
  //                         textAlign: TextAlign.center,
  //                         style: TextStyle(
  //                           color: Colors.black87,
  //                           fontSize: 12.sp,
  //                           fontWeight: FontWeight.w500,
  //                           height: 1.25,
  //                         ),
  //                       ),
  //                     ),
  //                     SizedBox(height: 1.2.h),
  //                     // ---- Wavy green footer ----
  //                     Stack(
  //                       alignment: Alignment.bottomCenter,
  //                       clipBehavior: Clip.none,
  //                       children: [
  //                         ClipPath(
  //                           clipper: _BidSuccessWaveClipper(),
  //                           child: Container(
  //                             width: double.infinity,
  //                             height: 38,
  //                             decoration: const BoxDecoration(
  //                               gradient: LinearGradient(
  //                                 colors: [
  //                                   Color(0xFF43A047),
  //                                   Color(0xFF1B5E20),
  //                                 ],
  //                                 begin: Alignment.topCenter,
  //                                 end: Alignment.bottomCenter,
  //                               ),
  //                             ),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ),
  //   );
  //   // 🔗 NEW: auto-close the popup after 3 seconds
  //   Future.delayed(const Duration(seconds: 2), () {
  //     if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
  //       Navigator.of(context, rootNavigator: true).pop();
  //     }
  //   });
  // }

  void _showApiErrorSnackBar(ApiException e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(ApiClient.errorIcon(e.type), color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                e.message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[700],
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submit() async {
    if (_addedBids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one bid first.')),
      );
      return;
    }

    setState(() => _submitting = true);

    final Map<String, double> bidsPayload = {};
    for (var bid in _addedBids) {
      String key = bid['digit'].toString();
      double amount = bid['amount']!.toDouble();
      bidsPayload[key] = (bidsPayload[key] ?? 0) + amount;
    }

    try {
      final js = await ApiClient.post('single_digit_api.php', {
        'mobile': widget.mobile,
        'game_id': widget.gameId,
        'game_name': widget.gameName,
        'bids': bidsPayload,
      });

      if (js['status'] == true) {
        final data = js['data'] as Map<String, dynamic>;
        setState(() {
          _balance = (data['wallet_balance'] as num).toDouble();
          _addedBids.clear();
        });
        showSuccessPopup();
      } else {
        throw Exception(js['message'] ?? 'Unknown server error');
      }
    } on ApiException catch (e) {
      _showApiErrorSnackBar(e);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Single full-page loader while game info + wallet balance are fetched.
    // Nothing else in build() runs until this clears, so there's exactly one
    // loading indicator for the whole page instead of several scattered
    // inline spinners.
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.gameName),
          backgroundColor: Colors.deepOrange,
          leading: const BackButton(color: Colors.white),
        ),
        backgroundColor: Colors.white,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.deepOrange),
        ),
      );
    }

    // ✅ Full-screen error UI (no internet, timeout, server error, etc.) with Retry button
    if (_loadError != null) {
      final error = _loadError!;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.gameName),
          backgroundColor: Colors.deepOrange,
          leading: const BackButton(color: Colors.white),
        ),
        backgroundColor: Colors.white,
        body: ListView(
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
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _loadError = null;
                  });
                  _fetchGameInfo();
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

    int totalPoints = _addedBids.fold(0, (sum, item) => sum + item['amount']!);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.gameName.toUpperCase(),
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: Colors.deepOrange,
        leading: const BackButton(color: Colors.white),
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Date card + Session card ──
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 3.w,
                          vertical: 1.4.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.deepOrange.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.calendar_today_rounded,
                                color: Colors.deepOrange,
                                size: 18,
                              ),
                            ),
                            SizedBox(width: 2.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    DateFormat(
                                      'dd/MM/yyyy',
                                    ).format(_selectedDate),
                                    style: TextStyle(
                                      fontSize: 15.5.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepOrange,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    DateFormat('EEEE').format(_selectedDate),
                                    style: TextStyle(
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 1.8.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    _session == 'Open'
                                        ? Colors.green
                                        : Colors.red,
                              ),
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              _session,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color:
                                    _session == 'Open'
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.6.h),

              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F7EC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    left: BorderSide(color: const Color(0xFF2E7D32), width: 4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromARGB(
                        255,
                        4,
                        4,
                        4,
                      ).withOpacity(0.3),
                      blurRadius: 14,
                      offset: Offset(0, 0),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Image.asset(
                        'assets/wallet-icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Wallet Balance',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 0.3.h),
                          Text(
                            '₹ ${_balance!.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: const Color(0xFF2E7D32),
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: Colors.black45,
                      size: 24.sp,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 1.6.h),

              // ── Open Time / Close Time cards ──
              Row(
                children: [
                  Expanded(
                    child: _OpenCloseTimeCard(
                      label: 'Open Time',
                      time: _openTime.replaceAll(' IST', ''),
                      color: const Color(0xFF2E7D32), // green
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: _OpenCloseTimeCard(
                      label: 'Close Time',
                      time: _closeTime.replaceAll(' IST', ''),
                      color: const Color(0xFFD84315), // orange/red
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.h),

              // --- 10 Rows of Inputs ---
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 10,
                separatorBuilder: (_, __) => SizedBox(height: 1.4.h),
                itemBuilder: (context, index) {
                  final Color accent = _rowColor(index);
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 3.w,
                      vertical: 1.2.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withOpacity(0.35)),
                    ),
                    child: Row(
                      children: [
                        // ── Colored digit-entry chip (still the same
                        // TextEditingController — only the styling
                        // changed) ──
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: TextField(
                            controller: _digitCtrls[index],
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            textAlign: TextAlign.center,
                            cursorColor: Colors.white,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              isDense: true,
                              border: InputBorder.none,
                              hintText: (index + 1).toString().padLeft(1, '0'),
                              hintStyle: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          'Single Digit',
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w400,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Container(
                          width: 1,
                          height: 24,
                          color: Colors.grey.shade300,
                        ),
                        SizedBox(width: 3.w),
                        Expanded(
                          child: TextField(
                            controller: _amountCtrls[index],
                            keyboardType: TextInputType.number,
                            style: TextStyle(fontSize: 18.sp),
                            decoration: InputDecoration(
                              hintText: 'Enter Amount',
                              hintStyle: TextStyle(
                                fontSize: 17.sp,
                                color: const Color.fromARGB(255, 123, 122, 122),
                                fontWeight: FontWeight.w400,
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: accent),
                              ),
                              // suffixIcon: Padding(
                              //   padding: const EdgeInsets.all(8),
                              //   child: Container(
                              //     decoration: BoxDecoration(
                              //       color: accent.withOpacity(0.12),
                              //       borderRadius: BorderRadius.circular(8),
                              //     ),
                              //     child: Icon(
                              //       Icons.currency_rupee_rounded,
                              //       color: accent,
                              //       size: 18,
                              //     ),
                              //   ),
                              // ),
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              SizedBox(height: 2.h),

              // --- ADD Button ---
              Center(
                child: ElevatedButton(
                  onPressed: _addBidsToList,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B0000),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 1.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),

              SizedBox(height: 2.h),

              if (_addedBids.isNotEmpty) ...[
                // --- Table Header ---
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey, width: 0.5),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: Text(
                            'NUMBER',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'AMOUNT',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 28),
                    ],
                  ),
                ),

                // --- Added Bids List ---
                ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _addedBids.length,
                  itemBuilder: (context, index) {
                    final bid = _addedBids[index];
                    return Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey, width: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: Text(
                                '${bid['digit']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                '${bid['amount']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: IconButton(
                              icon: const Icon(
                                Icons.delete_forever,
                                color: Colors.red,
                                size: 16,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed:
                                  () => setState(
                                    () => _addedBids.removeAt(index),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // --- Total Row ---
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Total',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$totalPoints',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 28),
                    ],
                  ),
                ),

                SizedBox(height: 2.h),

                // --- Submit Button ---
                Center(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E8B57),
                      padding: EdgeInsets.symmetric(
                        horizontal: 15.w,
                        vertical: 1.5.h,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _submitting
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : const Text(
                              'Submit',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                              ),
                            ),
                  ),
                ),
                SizedBox(height: 4.h),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenCloseTimeCard extends StatelessWidget {
  final String label;
  final String time;
  final Color color;

  const _OpenCloseTimeCard({
    required this.label,
    required this.time,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time_rounded, color: color, size: 40),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BidSuccessWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.85);
    path.quadraticBezierTo(
      size.width * 0.5,
      -size.height * 0.55,
      size.width,
      size.height * 0.85,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
