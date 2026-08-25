// lib/Screen/jodi_digit_page.dart

import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
import 'package:flutter/services.dart';

class JodiDigitPage extends StatefulWidget {
  final String mobile;
  final int gameId;
  final String gameName;
  const JodiDigitPage({
    super.key,
    required this.mobile,
    required this.gameId,
    required this.gameName,
  });

  @override
  _JodiDigitPageState createState() => _JodiDigitPageState();
}

class _JodiDigitPageState extends State<JodiDigitPage> {
  bool _loading = true, _submitting = false;
  ApiException? _loadError;

  String _openTime = '', _closeTime = '';
  double? _balance;
  DateTime _selectedDate = DateTime.now();
  String _session = '';
  String _openBidLast = '';
  String _closeBidLast = '';

  // 1. Controllers for 10 rows (Jodi Number & Amount)
  late List<TextEditingController> _numCtrls;
  late List<TextEditingController> _amtCtrls;

  // 2. List to store added bids
  final List<Map<String, dynamic>> _addedBids = [];

  // ✅ Accent colors cycled per row, purely cosmetic (matches the
  // colored-badge row style requested) — does not affect any logic.
  static const List<Color> _rowColors = [
    Color(0xFFFF7043), // orange
    Color(0xFF7C4DFF), // purple
    Color(0xFF2196F3), // blue
    Color(0xFF43A047), // green
    Color(0xFFEC407A), // pink
    Color(0xFF26A69A), // teal
    Color(0xFFFFA726), // amber
    Color(0xFF7E57C2), // deep purple
    Color(0xFF26C6DA), // cyan
    Color(0xFFEF5350), // red
  ];

  @override
  void initState() {
    super.initState();
    // Initialize 10 empty controllers
    _numCtrls = List.generate(10, (_) => TextEditingController());
    _amtCtrls = List.generate(10, (_) => TextEditingController());
    _loadInitialData();
  }

  @override
  void dispose() {
    for (var c in _numCtrls) {
      c.dispose();
    }
    for (var c in _amtCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      // ✅ PARALLEL API CALLS via shared ApiClient
      final results = await Future.wait([
        ApiClient.post('games_api.php', {'mobile': widget.mobile}),
        ApiClient.post('add_wallet_api.php', {'mobile': widget.mobile}),
      ]);

      // Parse games response
      final gamesJson = results[0];
      final List<dynamic> gamesData = gamesJson['data'] as List;
      final game =
          gamesData.firstWhere(
                (g) => (g as Map<String, dynamic>)['game_id'] == widget.gameId,
                orElse: () => throw Exception('Game not found'),
              )
              as Map<String, dynamic>;

      // Parse balance response
      final bj = results[1];

      // ✅ Update all at once
      if (mounted) {
        setState(() {
          _openTime = game['open'] as String;
          _closeTime = game['close'] as String;
          _openBidLast = game['open_bid_last'] as String;
          _closeBidLast = game['close_bid_last'] as String;
          _balance = (bj['data']['balance'] as num).toDouble();
          _session = _computeSession(_openTime, _closeTime);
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
    if (open.isEmpty || close.isEmpty) return 'Open';
    final now = DateTime.now();
    var o = _parseTime(open);
    var c = _parseTime(close);
    if (!c.isAfter(o)) c = c.add(const Duration(days: 1));

    // If time is AFTER Open but BEFORE Close, session is 'Close'
    // Otherwise it is 'Open'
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

  // 3. Logic to Add bids to the list
  void _addBidsToList() {
    int addedCount = 0;
    for (int i = 0; i < 10; i++) {
      String nText = _numCtrls[i].text.trim();
      String aText = _amtCtrls[i].text.trim();

      if (nText.isNotEmpty && aText.isNotEmpty) {
        // Validate Jodi: must be 2 digits
        if (nText.length == 2 && int.tryParse(nText) != null) {
          int? amount = int.tryParse(aText);
          if (amount != null && amount >= 10) {
            setState(() {
              _addedBids.add({'number': nText, 'amount': amount});
            });
            // Clear inputs
            _numCtrls[i].clear();
            _amtCtrls[i].clear();
            addedCount++;
          }
        }
      }
    }

    if (addedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid Jodi (00-99) and Amount (>=10)'),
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

  void _showApiErrorSnack(ApiException e) {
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

  // 4. Submit Logic
  Future<void> _submitAll() async {
    if (_addedBids.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add at least one bid')));
      return;
    }
    setState(() => _submitting = true);

    // Aggregate duplicate Jodis
    final Map<String, int> aggregated = {};
    for (var b in _addedBids) {
      String num = b['number'];
      int amt = b['amount'];
      aggregated[num] = (aggregated[num] ?? 0) + amt;
    }

    // Convert to list format expected by API
    final List<Map<String, dynamic>> finalBids =
        aggregated.entries
            .map((e) => {'number': e.key, 'amount': e.value})
            .toList();

    try {
      final j = await ApiClient.post('jd_api.php', {
        'mobile': widget.mobile,
        'game_id': widget.gameId,
        'game_name': widget.gameName,
        'bids': finalBids,
      });
      if (j['status'] == true) {
        setState(() {
          _balance = (j['data']['wallet_balance'] as num).toDouble();
          _addedBids.clear();
        });
        await _loadInitialData();
        showSuccessPopup();
      } else {
        throw Exception(j['message']);
      }
    } on ApiException catch (e) {
      _showApiErrorSnack(e);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ─── UI helper: single colorful bid-entry row (Jodi + Amount) ──────────
  // Cosmetic only — still reads/writes _numCtrls[index] / _amtCtrls[index],
  // exactly as before.
  Widget _buildBidInputRow(int index) {
    final color = _rowColors[index % _rowColors.length];
    return Container(
      margin: EdgeInsets.only(bottom: 1.3.h),
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.1.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.35), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Container(
          //   width: 34,
          //   height: 34,
          //   alignment: Alignment.center,
          //   decoration: BoxDecoration(
          //     color: color,
          //     borderRadius: BorderRadius.circular(9),
          //   ),
          //   child: Text(
          //     (index + 1).toString().padLeft(1, '0'),
          //     style: TextStyle(
          //       color: Colors.white,
          //       fontWeight: FontWeight.bold,
          //       fontSize: 12.sp,
          //     ),
          //   ),
          // ),
          // SizedBox(width: 2.5.w),
          Expanded(
            flex: 4,
            child: TextField(
              controller: _numCtrls[index],
              keyboardType: TextInputType.number,
              maxLength: 2, // Limit to 2 digits for Jodi
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w400),
              decoration: InputDecoration(
                hintText: 'Jodi',
                hintStyle: TextStyle(
                  fontSize: 17.sp,
                  color: const Color.fromARGB(255, 0, 0, 0),
                ),
                counterText: "",
                isDense: true,
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: color.withOpacity(0.35)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: color.withOpacity(0.35)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: color, width: 1.6),
                ),
              ),
            ),
          ),
          SizedBox(width: 2.w),
          Expanded(
            flex: 5,
            child: TextField(
              controller: _amtCtrls[index],
              keyboardType: TextInputType.number,
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w400),
              decoration: InputDecoration(
                hintText: 'Enter Amount',
                hintStyle: TextStyle(
                  fontSize: 17.sp,
                  color: const Color.fromARGB(255, 0, 0, 0),
                ),
                isDense: true,
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 34,
                  minHeight: 30,
                ),
                // prefixIcon: Padding(
                //   padding: const EdgeInsets.only(left: 6, right: 4),
                //   child: Container(
                //     width: 22,
                //     height: 22,
                //     alignment: Alignment.center,
                //     decoration: BoxDecoration(
                //       color: color.withOpacity(0.12),
                //       borderRadius: BorderRadius.circular(6),
                //     ),
                //     child: Icon(Icons.currency_rupee, size: 13, color: color),
                //   ),
                // ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: color, width: 1.6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Single full-page loader while game info + wallet balance are fetched.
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
                  _loadInitialData(); // retry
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

    int totalAmount = _addedBids.fold(
      0,
      (sum, item) => sum + (item['amount'] as int),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.gameName,
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        leading: const BackButton(color: Colors.white),
      ),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ─── HEADER (light, bordered-card style) ─────────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              padding: EdgeInsets.symmetric(vertical: 1.6.h, horizontal: 4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // Date card
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 1.3.h,
                              horizontal: 2.w,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.deepOrange.withOpacity(0.5),
                                width: 1.3,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  color: Colors.deepOrange,
                                  size: 18,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(_selectedDate),
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepOrange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 3.w),
                      // Session status card
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 1.3.h),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1.3,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      _session == 'Open'
                                          ? Colors.green
                                          : Colors.deepOrange,
                                ),
                              ),
                              SizedBox(width: 2.w),
                              Text(
                                _session,
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 1.2.h),
                  // Wallet balance card (light green, like Time Bazar)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.w,
                      vertical: 1.4.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F7EC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border(
                        left: BorderSide(
                          color: const Color(0xFF2E7D32),
                          width: 4,
                        ),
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
                  SizedBox(height: 1.2.h),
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
                ],
              ),
            ),

            // ─── SCROLLABLE BODY (Inputs + Table) ─────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // --- 10 Rows of Inputs (colorful bordered cards) ---
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 10,
                      itemBuilder: (context, index) => _buildBidInputRow(index),
                    ),

                    SizedBox(height: 1.h),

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

                    // --- Table & Submit (Only if bids exist) ---
                    if (_addedBids.isNotEmpty) ...[
                      // Table Header
                      Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey, width: 0.5),
                          ),
                        ),
                        child: Row(
                          children: const [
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

                      // Table Data List (Zero Padding)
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
                                bottom: BorderSide(
                                  color: Colors.grey,
                                  width: 0.5,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      '${bid['number']}',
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
                                    onPressed: () {
                                      setState(() {
                                        _addedBids.removeAt(index);
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      // Total Row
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
                                  '$totalAmount',
                                  style: TextStyle(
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

                      // Submit Button
                      Center(
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _submitAll,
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
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.3),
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
