// lib/Screen/panel_family_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class PanelFamilyPage extends StatefulWidget {
  final String mobile;
  final int gameId;
  final String gameName;
  const PanelFamilyPage({
    super.key,
    required this.mobile,
    required this.gameId,
    required this.gameName,
  });

  @override
  _PanelFamilyPageState createState() => _PanelFamilyPageState();
}

class _PanelFamilyPageState extends State<PanelFamilyPage> {
  bool _loading = true, _submitting = false;
  ApiException? _loadError;

  String _openTime = '', _closeTime = '';
  double? _balance;
  DateTime _selectedDate = DateTime.now();

  String _gameStatusDisplay = '';
  final String _selectedBidSession = 'open';

  final TextEditingController _numCtrl = TextEditingController();
  final TextEditingController _amtCtrl = TextEditingController();

  final List<Map<String, dynamic>> _addedBids = [];

  final Map<String, List<String>> _families = {
    '111': ['111', '116', '166', '666'],
    '112': ['112', '117', '126', '167', '266', '667'],
    '113': ['113', '118', '136', '168', '366', '668'],
    '114': ['114', '119', '146', '169', '466', '669'],
    '115': ['110', '115', '156', '160', '566', '660'],
    '122': ['122', '127', '177', '226', '267', '677'],
    '123': ['123', '128', '137', '178', '236', '268', '367', '678'],
    '124': ['124', '129', '147', '179', '246', '269', '467', '679'],
    '125': ['120', '125', '157', '170', '256', '260', '567', '670'],
    '133': ['133', '138', '188', '336', '368', '688'],
    '134': ['134', '139', '148', '189', '346', '369', '468', '689'],
    '135': ['130', '135', '158', '180', '356', '360', '568', '680'],
    '144': ['144', '149', '199', '446', '469', '699'],
    '145': ['140', '145', '159', '190', '456', '460', '569', '690'],
    '155': ['100', '150', '155', '556', '560', '600'],
    '222': ['222', '227', '277', '777'],
    '223': ['223', '228', '237', '278', '377', '778'],
    '224': ['224', '229', '247', '279', '477', '779'],
    '225': ['220', '225', '257', '270', '577', '770'],
    '233': ['233', '238', '288', '337', '378', '788'],
    '234': ['234', '239', '248', '289', '347', '379', '478', '789'],
    '235': ['230', '235', '258', '280', '357', '370', '578', '780'],
    '244': ['244', '249', '299', '447', '479', '799'],
    '245': ['240', '245', '259', '290', '457', '470', '579', '790'],
    '255': ['200', '250', '255', '557', '570', '700'],
    '333': ['333', '338', '388', '888'],
    '334': ['334', '339', '348', '389', '488', '889'],
    '335': ['330', '335', '358', '380', '588', '880'],
    '344': ['344', '349', '399', '448', '489', '899'],
    '345': ['340', '345', '359', '390', '458', '480', '589', '890'],
    '355': ['300', '350', '355', '558', '580', '800'],
    '444': ['444', '449', '499', '999'],
    '445': ['440', '445', '459', '490', '599', '990'],
    '455': ['400', '450', '455', '559', '590', '900'],
    '555': ['000', '500', '550', '555'],
  };

  @override
  void initState() {
    super.initState();
    _fetchGameInfo();
  }

  @override
  void dispose() {
    _numCtrl.dispose();
    _amtCtrl.dispose();
    super.dispose();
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

      final walletJson = results[1];

      if (mounted) {
        setState(() {
          _openTime = game['open'] as String;
          _closeTime = game['close'] as String;
          _gameStatusDisplay = _computeSession(_openTime, _closeTime);
          _balance = (walletJson['data']['balance'] as num).toDouble();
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
      final clean = s.replaceAll(RegExp(r'\s*IST$'), '').trim();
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
    return (now.isAfter(o) && now.isBefore(c)) ? 'Close' : 'Open';
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 0)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (d != null) setState(() => _selectedDate = d);
  }

  void _addFamily() {
    String input = _numCtrl.text.trim();
    String aText = _amtCtrl.text.trim();

    if (input.length != 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter 3 digits Panel Code')),
      );
      return;
    }

    int? amount = int.tryParse(aText);
    if (amount == null || amount < 10) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Min amount 10')));
      return;
    }

    List<String>? foundFamily;
    if (_families.containsKey(input)) {
      foundFamily = _families[input];
    } else {
      for (var entry in _families.entries) {
        if (entry.value.contains(input)) {
          foundFamily = entry.value;
          break;
        }
      }
    }

    if (foundFamily == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Number not found in any Panel Family')),
      );
      return;
    }

    setState(() {
      for (var num in foundFamily!) {
        _addedBids.add({
          'number': num,
          'amount': amount,
          'entered_number': input,
        });
      }
      _numCtrl.clear();
      _amtCtrl.clear();
    });
    FocusScope.of(context).unfocus();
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
  //               width: 78.w,
  //               constraints: const BoxConstraints(maxWidth: 300),
  //               padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
  //               decoration: BoxDecoration(
  //                 color: Colors.white,
  //                 borderRadius: BorderRadius.circular(28),
  //                 boxShadow: [
  //                   BoxShadow(
  //                     color: Colors.black.withOpacity(0.18),
  //                     blurRadius: 24,
  //                     offset: const Offset(0, 10),
  //                   ),
  //                 ],
  //               ),
  //               child: Column(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   // ---- Check icon with halo ring + scattered sparkles ----
  //                   SizedBox(
  //                     width: 140,
  //                     height: 130,
  //                     child: Stack(
  //                       alignment: Alignment.center,
  //                       children: [
  //                         Positioned(
  //                           top: 14,
  //                           left: 8,
  //                           child: Icon(
  //                             Icons.auto_awesome,
  //                             color: const Color(0xFF1E4FD6),
  //                             size: 20,
  //                           ),
  //                         ),
  //                         Positioned(
  //                           top: 6,
  //                           right: 24,
  //                           child: Container(
  //                             width: 7,
  //                             height: 7,
  //                             decoration: const BoxDecoration(
  //                               shape: BoxShape.circle,
  //                               color: Color(0xFF1E4FD6),
  //                             ),
  //                           ),
  //                         ),
  //                         Positioned(
  //                           top: 52,
  //                           right: 4,
  //                           child: Icon(
  //                             Icons.auto_awesome,
  //                             color: const Color(0xFF1E4FD6),
  //                             size: 16,
  //                           ),
  //                         ),
  //                         Positioned(
  //                           bottom: 26,
  //                           left: 16,
  //                           child: Container(
  //                             width: 6,
  //                             height: 6,
  //                             decoration: const BoxDecoration(
  //                               shape: BoxShape.circle,
  //                               color: Color(0xFF1E4FD6),
  //                             ),
  //                           ),
  //                         ),
  //                         Positioned(
  //                           bottom: 10,
  //                           right: 18,
  //                           child: Container(
  //                             width: 10,
  //                             height: 10,
  //                             decoration: BoxDecoration(
  //                               shape: BoxShape.circle,
  //                               border: Border.all(
  //                                 color: const Color(0xFF1E4FD6),
  //                                 width: 1.4,
  //                               ),
  //                             ),
  //                           ),
  //                         ),
  //                         // soft halo behind the circle
  //                         Container(
  //                           width: 104,
  //                           height: 104,
  //                           decoration: BoxDecoration(
  //                             shape: BoxShape.circle,
  //                             color: const Color(0xFF1E4FD6).withOpacity(0.07),
  //                           ),
  //                         ),
  //                         // main navy check circle
  //                         Container(
  //                           width: 82,
  //                           height: 82,
  //                           decoration: BoxDecoration(
  //                             shape: BoxShape.circle,
  //                             gradient: const LinearGradient(
  //                               colors: [Color(0xFF13245E), Color(0xFF1E3A8A)],
  //                               begin: Alignment.topLeft,
  //                               end: Alignment.bottomRight,
  //                             ),
  //                             boxShadow: [
  //                               BoxShadow(
  //                                 color: const Color(
  //                                   0xFF1E3A8A,
  //                                 ).withOpacity(0.4),
  //                                 blurRadius: 16,
  //                                 offset: const Offset(0, 6),
  //                               ),
  //                             ],
  //                           ),
  //                           child: const Icon(
  //                             Icons.check,
  //                             color: Colors.white,
  //                             size: 40,
  //                             weight: 900,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                   SizedBox(height: 0.6.h),
  //                   Text(
  //                     'Bid Placed!',
  //                     style: TextStyle(
  //                       color: const Color(0xFF0D2B4E),
  //                       fontSize: 24.sp,
  //                       fontWeight: FontWeight.w800,
  //                     ),
  //                   ),
  //                   SizedBox(height: 1.4.h),
  //                   Row(
  //                     mainAxisAlignment: MainAxisAlignment.center,
  //                     children: [
  //                       Container(
  //                         width: 10.w,
  //                         height: 1.4,
  //                         color: const Color(0xFF1E4FD6).withOpacity(0.35),
  //                       ),
  //                       SizedBox(width: 2.w),
  //                       Transform.rotate(
  //                         angle: 0.785,
  //                         child: Container(
  //                           width: 8,
  //                           height: 8,
  //                           color: const Color(0xFF1E4FD6),
  //                         ),
  //                       ),
  //                       SizedBox(width: 2.w),
  //                       Container(
  //                         width: 10.w,
  //                         height: 1.4,
  //                         color: const Color(0xFF1E4FD6).withOpacity(0.35),
  //                       ),
  //                     ],
  //                   ),
  //                   SizedBox(height: 1.4.h),
  //                   Text(
  //                     'Your bid has been placed successfully.',
  //                     textAlign: TextAlign.center,
  //                     style: TextStyle(
  //                       color: Colors.black87,
  //                       fontSize: 13.5.sp,
  //                       fontWeight: FontWeight.w500,
  //                       height: 1.3,
  //                     ),
  //                   ),
  //                   SizedBox(height: 2.2.h),
  //                   // ---- "Good Luck" pill (display only — dialog still
  //                   // auto-closes on its own timer, same as before) ----
  //                   Container(
  //                     width: double.infinity,
  //                     padding: EdgeInsets.symmetric(vertical: 1.6.h),
  //                     decoration: BoxDecoration(
  //                       gradient: const LinearGradient(
  //                         colors: [Color(0xFF13245E), Color(0xFF1E3A8A)],
  //                         begin: Alignment.centerLeft,
  //                         end: Alignment.centerRight,
  //                       ),
  //                       borderRadius: BorderRadius.circular(30),
  //                       boxShadow: [
  //                         BoxShadow(
  //                           color: const Color(0xFF1E3A8A).withOpacity(0.35),
  //                           blurRadius: 12,
  //                           offset: const Offset(0, 5),
  //                         ),
  //                       ],
  //                     ),
  //                     child: Row(
  //                       mainAxisAlignment: MainAxisAlignment.center,
  //                       children: [
  //                         Text(
  //                           'Good Luck ',
  //                           style: TextStyle(
  //                             color: Colors.white,
  //                             fontSize: 16.5.sp,
  //                             fontWeight: FontWeight.bold,
  //                           ),
  //                         ),
  //                         const Text('🍀', style: TextStyle(fontSize: 18)),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ),
  //         ),
  //   );
  //   // 🔗 unchanged: auto-close the popup after 2 seconds
  //   Future.delayed(const Duration(seconds: 2), () {
  //     if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
  //       Navigator.of(context, rootNavigator: true).pop();
  //     }
  //   });
  // }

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

  Future<void> _submit() async {
    if (_addedBids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one bid')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final j = await ApiClient.post('panel_family_api.php', {
        'mobile': widget.mobile,
        'game_id': widget.gameId,
        'game_name': widget.gameName,
        'session': _selectedBidSession,
        'bids': _addedBids,
      });

      if (j['status'] == true) {
        setState(() {
          _balance = (j['data']['wallet_balance'] as num).toDouble();
          _addedBids.clear();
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
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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

    int totalPoints = _addedBids.fold(
      0,
      (sum, item) => sum + (item['amount'] as int),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.gameName,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20.sp,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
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
                                        _gameStatusDisplay == 'Open'
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                ),
                                SizedBox(width: 1.5.w),
                                Text(
                                  _gameStatusDisplay,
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _numCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 3,
                            style: TextStyle(fontSize: 18.sp),
                            decoration: InputDecoration(
                              hintText: 'Panel Family',
                              hintStyle: TextStyle(
                                fontSize: 16.sp,
                                overflow: TextOverflow.ellipsis,
                              ),
                              hintMaxLines: 1,
                              counterText: "",
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _amtCtrl,
                            keyboardType: TextInputType.number,
                            style: TextStyle(fontSize: 18.sp),
                            decoration: InputDecoration(
                              hintText: 'Points',
                              hintStyle: TextStyle(
                                fontSize: 16.sp,
                                overflow: TextOverflow.ellipsis,
                              ),
                              hintMaxLines: 1,
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: 50.w,
                      child: ElevatedButton(
                        onPressed: _addFamily,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B0000),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Add',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_addedBids.isNotEmpty) ...[
                      Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey),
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
                                  'POINTS',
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
                      ListView.builder(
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
                      SizedBox(
                        width: double.infinity,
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
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                        ),
                      ),
                      SizedBox(height: 2.h),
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
