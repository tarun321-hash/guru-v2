// lib/Screen/single_panna_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class SinglePannaPage extends StatefulWidget {
  final String mobile;
  final int gameId;
  final String gameName;

  const SinglePannaPage({
    super.key,
    required this.mobile,
    required this.gameId,
    required this.gameName,
  });

  @override
  _SinglePannaPageState createState() => _SinglePannaPageState();
}

class _SinglePannaPageState extends State<SinglePannaPage> {
  bool _loading = true, _submitting = false;
  ApiException? _loadError;

  String _openTime = '', _closeTime = '';
  double? _balance;

  DateTime _selectedDate = DateTime.now();
  String _session = '';

  final _numCtl = TextEditingController();
  String? _numberError;
  bool _isValidSp(String v) => _allSpNumbers.contains(v);

  late final List<String> _allSpNumbers;

  String? _selectedNumber;
  final _amtCtl = TextEditingController();
  final List<_Bid> _bids = [];

  @override
  void initState() {
    super.initState();
    const spGroups = {
      "1": [
        "128",
        "137",
        "146",
        "236",
        "245",
        "290",
        "380",
        "470",
        "489",
        "560",
        "579",
        "678",
      ],
      "2": [
        "129",
        "138",
        "147",
        "156",
        "237",
        "246",
        "345",
        "390",
        "480",
        "570",
        "589",
        "679",
      ],
      "3": [
        "120",
        "139",
        "148",
        "157",
        "238",
        "247",
        "256",
        "346",
        "490",
        "580",
        "670",
        "689",
      ],
      "4": [
        "130",
        "149",
        "158",
        "167",
        "239",
        "248",
        "257",
        "347",
        "356",
        "590",
        "680",
        "789",
      ],
      "5": [
        "140",
        "159",
        "168",
        "230",
        "249",
        "258",
        "267",
        "348",
        "357",
        "456",
        "690",
        "780",
      ],
      "6": [
        "123",
        "150",
        "169",
        "178",
        "240",
        "259",
        "268",
        "349",
        "358",
        "367",
        "457",
        "790",
      ],
      "7": [
        "124",
        "160",
        "278",
        "179",
        "250",
        "269",
        "340",
        "359",
        "368",
        "458",
        "467",
        "890",
      ],
      "8": [
        "125",
        "134",
        "170",
        "189",
        "260",
        "279",
        "350",
        "369",
        "468",
        "378",
        "459",
        "567",
      ],
      "9": [
        "126",
        "135",
        "180",
        "234",
        "270",
        "289",
        "360",
        "379",
        "450",
        "469",
        "478",
        "568",
      ],
      "0": [
        "127",
        "136",
        "145",
        "190",
        "235",
        "280",
        "370",
        "389",
        "460",
        "479",
        "569",
        "578",
      ],
    };
    _allSpNumbers = spGroups.values.expand((l) => l).toSet().toList()..sort();
    _fetchGameInfo();
  }

  Future<void> _fetchGameInfo() async {
    try {
      final results = await Future.wait([
        ApiClient.post('games_api.php', {'mobile': widget.mobile}),
        ApiClient.post('add_wallet_api.php', {'mobile': widget.mobile}),
      ]);

      final gamesJson = results[0];
      final List gamesData = gamesJson['data'] as List;
      final game =
          gamesData.firstWhere(
                (g) => (g as Map)['game_id'] == widget.gameId,
                orElse: () => throw Exception('Game not found'),
              )
              as Map;

      final bj = results[1];

      if (mounted) {
        setState(() {
          _openTime = game['open'] as String;
          _closeTime = game['close'] as String;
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
    final clean = s.replaceAll('IST', '').trim();
    final dt = DateFormat('h:mm a').parse(clean);
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
  }

  String _computeSession(String open, String close) {
    if (open.isEmpty || close.isEmpty) return '';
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

  void _addBid() {
    final amt = double.tryParse(_amtCtl.text) ?? 0.0;
    final v = (_selectedNumber ?? '').trim();

    if (v.length != 3) {
      setState(() => _numberError = 'Enter a 3-digit Single Panna number');
      return;
    }
    if (!_isValidSp(v)) {
      setState(
        () =>
            _numberError =
                'Only Single Panna numbers allowed (e.g. 128, 137, 146 …)',
      );
      return;
    }
    setState(() => _numberError = null);

    if (amt < 10) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Minimum bid is ₹10.')));
      return;
    }

    setState(() {
      _bids.add(_Bid(number: v, amount: amt, session: _session));
      _amtCtl.clear();
      _numCtl.clear();
      _selectedNumber = '';
    });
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

  Future<void> _submitAll() async {
    if (_bids.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add at least one bid')));
      return;
    }

    setState(() => _submitting = true);

    try {
      final j = await ApiClient.post('sp_api.php', {
        'mobile': widget.mobile,
        'game_id': widget.gameId,
        'game_name': widget.gameName,
        'bids':
            _bids
                .map(
                  (b) => {
                    'number': b.number,
                    'amount': b.amount,
                    'session': b.session,
                    'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
                  },
                )
                .toList(),
      });

      if (j['status'] == true) {
        setState(() {
          _balance = (j['data']['wallet_balance'] as num).toDouble();
          _bids.clear();
        });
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

  @override
  Widget build(BuildContext ctx) {
    // ✅ Single full-page loader while game info + wallet balance are fetched.
    // Nothing else in build() runs until this clears, so there's exactly one
    // loading indicator for the whole page instead of scattered spinners.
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

    final total = _bids.fold<double>(0, (s, b) => s + b.amount);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(
          widget.gameName,
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        leading: const BackButton(color: Colors.white),
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ================= HEADER (Time Bazar style) =================
            Container(
              color: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // ---- Date pill ----
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 1.3.h,
                              horizontal: 3.w,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.grey.shade300,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  color: Colors.deepOrange,
                                  size: 20.sp,
                                ),
                                SizedBox(width: 2.w),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        DateFormat(
                                          'dd/MM/yyyy',
                                        ).format(_selectedDate),
                                        style: TextStyle(
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.deepOrange,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        DateFormat(
                                          'EEEE',
                                        ).format(_selectedDate),
                                        style: TextStyle(
                                          fontSize: 15.5.sp,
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
                      // ---- Status pill ----
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 1.3.h),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        _session == 'Open'
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                ),
                                SizedBox(width: 1.5.w),
                                Text(
                                  _session,
                                  style: TextStyle(
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 1.5.h),
                  // ---- Wallet balance card (light green, accent border) ----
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
                  SizedBox(height: 1.5.h),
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
            // ================= /HEADER =================
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              child: Row(
                children: [
                  Flexible(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _numCtl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(3),
                          ],
                          style: TextStyle(fontSize: 18.sp),
                          decoration: InputDecoration(
                            isDense: true,
                            border: const UnderlineInputBorder(),
                            // ✅ FittedBox auto-shrinks the label so it
                            // always fits fully, on any screen width.
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Single Panna',
                                style: TextStyle(fontSize: 16.sp),
                              ),
                            ),
                          ),
                          onChanged: (v) {
                            setState(() {
                              _selectedNumber = v;
                              if (v.length == 3 && !_isValidSp(v)) {
                                _numberError =
                                    'Only Single Panna numbers allowed (e.g. 128, 137, 146 …)';
                              } else {
                                _numberError = null;
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 16,
                          child:
                              (_numberError == null)
                                  ? null
                                  : Text(
                                    _numberError!,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    flex: 4,
                    child: TextField(
                      controller: _amtCtl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(fontSize: 18.sp),
                      decoration: InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        // ✅ FittedBox auto-shrinks the label so it
                        // always fits fully, on any screen width.
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Amount (₹)',
                            style: TextStyle(fontSize: 16.sp),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _addBid,
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text(
                        'Add',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: EdgeInsets.symmetric(vertical: 1.7.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_bids.isNotEmpty)
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Colors.grey)),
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
                    Expanded(
                      child: ListView.builder(
                        itemCount: _bids.length,
                        itemBuilder: (context, index) {
                          final bid = _bids[index];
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
                                      bid.number,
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
                                      bid.amount.toStringAsFixed(0),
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
                                          () => _bids.removeAt(index),
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.grey)),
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
                                total.toStringAsFixed(0),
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
                    SizedBox(height: 2.h),
                  ],
                ),
              ),
            if (_bids.isEmpty) Expanded(child: Container()),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amtCtl.dispose();
    _numCtl.dispose();
    super.dispose();
  }
}

class _Bid {
  final String number;
  final double amount;
  final String session;
  _Bid({required this.number, required this.amount, required this.session});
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

class _ChevronClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, size.height / 2);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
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
