import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
import 'package:flutter/services.dart';

import '../../services/api_client_service.dart';

class FullSangamPage extends StatefulWidget {
  final String mobile;
  final int gameId;
  final String gameName;

  const FullSangamPage({
    super.key,
    required this.mobile,
    required this.gameId,
    required this.gameName,
  });

  @override
  _FullSangamPageState createState() => _FullSangamPageState();
}

class _FullSangamPageState extends State<FullSangamPage> {
  bool _loading = true, _submitting = false;
  ApiException? _loadError;

  String _openTime = '', _closeTime = '';
  double? _balance;
  DateTime _selectedDate = DateTime.now();

  String _gameStatusDisplay = '';

  // 1. Controllers & FocusNodes for 10 rows
  late List<TextEditingController> _openCtrls;
  late List<TextEditingController> _closeCtrls;
  late List<TextEditingController> _amtCtrls;

  late List<FocusNode> _openNodes;
  late List<FocusNode> _closeNodes;
  late List<FocusNode> _amtNodes;

  // 2. List to store added bids
  final List<Map<String, dynamic>> _addedBids = [];

  // Row accent colors (cycled) — purely visual, matches the "numbered badge" look
  static const List<Color> _badgeColors = [
    Color(0xFFFF6F00), // orange
    Color(0xFF7B1FA2), // purple
    Color(0xFF1976D2), // blue
    Color(0xFF2E7D32), // green
    Color(0xFFD81B60), // pink
    Color(0xFF00897B), // teal
    Color(0xFFF57C00), // orange2
    Color(0xFF5E35B1), // deep purple
    Color(0xFF00695C), // dark teal
    Color(0xFFC2185B), // magenta
  ];

  // Validation Lists (All Panas)
  static const List<String> _allPanas = [
    '128',
    '137',
    '146',
    '236',
    '245',
    '290',
    '380',
    '470',
    '489',
    '560',
    '579',
    '678',
    '129',
    '138',
    '147',
    '156',
    '237',
    '246',
    '345',
    '390',
    '480',
    '570',
    '589',
    '679',
    '120',
    '139',
    '148',
    '157',
    '238',
    '247',
    '256',
    '346',
    '490',
    '580',
    '670',
    '689',
    '130',
    '149',
    '158',
    '167',
    '239',
    '248',
    '257',
    '347',
    '356',
    '590',
    '680',
    '789',
    '140',
    '159',
    '168',
    '230',
    '249',
    '258',
    '267',
    '348',
    '357',
    '456',
    '690',
    '780',
    '123',
    '150',
    '169',
    '178',
    '240',
    '259',
    '268',
    '349',
    '358',
    '367',
    '457',
    '790',
    '124',
    '160',
    '178',
    '179',
    '250',
    '269',
    '340',
    '359',
    '368',
    '458',
    '467',
    '890',
    '125',
    '134',
    '170',
    '189',
    '260',
    '279',
    '350',
    '369',
    '468',
    '378',
    '459',
    '567',
    '126',
    '135',
    '180',
    '234',
    '270',
    '289',
    '360',
    '379',
    '450',
    '469',
    '478',
    '568',
    '127',
    '136',
    '145',
    '190',
    '235',
    '280',
    '370',
    '389',
    '460',
    '479',
    '569',
    '578',
    '118',
    '226',
    '244',
    '299',
    '334',
    '488',
    '550',
    '668',
    '677',
    '100',
    '119',
    '155',
    '227',
    '335',
    '344',
    '399',
    '588',
    '669',
    '110',
    '200',
    '228',
    '255',
    '336',
    '499',
    '660',
    '688',
    '778',
    '166',
    '229',
    '300',
    '337',
    '355',
    '445',
    '599',
    '779',
    '788',
    '112',
    '220',
    '266',
    '338',
    '400',
    '446',
    '455',
    '699',
    '770',
    '113',
    '122',
    '177',
    '339',
    '366',
    '447',
    '500',
    '799',
    '889',
    '114',
    '224',
    '277',
    '330',
    '448',
    '466',
    '556',
    '880',
    '899',
    '115',
    '133',
    '188',
    '223',
    '377',
    '449',
    '557',
    '566',
    '700',
    '116',
    '224',
    '233',
    '288',
    '440',
    '477',
    '558',
    '800',
    '990',
    '117',
    '144',
    '199',
    '225',
    '388',
    '559',
    '577',
    '667',
    '900',
    '000',
    '111',
    '222',
    '333',
    '444',
    '555',
    '666',
    '777',
    '888',
    '999',
  ];

  @override
  void initState() {
    super.initState();
    _openCtrls = List.generate(10, (_) => TextEditingController());
    _closeCtrls = List.generate(10, (_) => TextEditingController());
    _amtCtrls = List.generate(10, (_) => TextEditingController());

    _openNodes = List.generate(10, (_) => FocusNode());
    _closeNodes = List.generate(10, (_) => FocusNode());
    _amtNodes = List.generate(10, (_) => FocusNode());

    _loadInitialData();
  }

  @override
  void dispose() {
    for (var c in _openCtrls) {
      c.dispose();
    }
    for (var c in _closeCtrls) {
      c.dispose();
    }
    for (var c in _amtCtrls) {
      c.dispose();
    }
    for (var n in _openNodes) {
      n.dispose();
    }
    for (var n in _closeNodes) {
      n.dispose();
    }
    for (var n in _amtNodes) {
      n.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        ApiClient.post('games_api.php', {'mobile': widget.mobile}),
        ApiClient.post('add_wallet_api.php', {'mobile': widget.mobile}),
      ]);

      final gamesJson = results[0];
      final List gamesData = gamesJson['data'] as List;
      final game =
          gamesData.firstWhere(
                (g) => (g as Map<String, dynamic>)['game_id'] == widget.gameId,
                orElse: () => throw Exception('Game not found'),
              )
              as Map<String, dynamic>;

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
    return now.isAfter(o) && now.isBefore(c) ? 'Close' : 'Open';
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

  bool _isValidPana(String v) => _allPanas.contains(v);

  // 3. Add Logic
  void _addBidsToList() {
    int addedCount = 0;
    for (int i = 0; i < 10; i++) {
      String oText = _openCtrls[i].text.trim();
      String cText = _closeCtrls[i].text.trim();
      String aText = _amtCtrls[i].text.trim();

      if (oText.isNotEmpty && cText.isNotEmpty && aText.isNotEmpty) {
        if (_isValidPana(oText) && _isValidPana(cText)) {
          int? amount = int.tryParse(aText);
          if (amount != null && amount >= 10) {
            setState(() {
              _addedBids.add({
                'open_panna': oText,
                'close_panna': cText,
                'amount': amount,
                // Display format: 123 X 234
                'display': '$oText X $cText',
              });
            });
            _openCtrls[i].clear();
            _closeCtrls[i].clear();
            _amtCtrls[i].clear();
            addedCount++;
          }
        }
      }
    }

    if (addedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid Panas and Amount (>=10)')),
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

    final payload = {
      'mobile': widget.mobile,
      'game_id': widget.gameId,
      'game_name': widget.gameName,
      'bids':
          _addedBids
              .map(
                (b) => {
                  'open_panna': b['open_panna'],
                  'close_panna': b['close_panna'],
                  'amount': b['amount'],
                },
              )
              .toList(),
    };

    try {
      final j = await ApiClient.post('fs_api.php', payload);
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
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ---------------------------------------------------------------------
  // UI HELPERS (visual only — no functional changes)
  // ---------------------------------------------------------------------

  Color _rowColor(int index) => _badgeColors[index % _badgeColors.length];

  Widget _numberBadge(int index) {
    final color = _rowColor(index);
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        (index + 1).toString().padLeft(1, '0'),
        style: TextStyle(
          color: Colors.white,
          fontSize: 17.sp,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  InputDecoration _pillFieldDecoration({
    required String hint,
    required Color color,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 16.sp,
        color: Colors.grey.shade500,
        overflow: TextOverflow.ellipsis,
      ),
      hintMaxLines: 1,
      counterText: "",
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      filled: true,
      fillColor: Colors.grey.shade50,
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
    );
  }

  Widget _amountRupeeChip(Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '₹',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 14.sp,
        ),
      ),
    );
  }

  Widget _buildBidRow(int index) {
    final color = _rowColor(index);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // _numberBadge(index),
          // SizedBox(width: 2.5.w),
          Container(width: 1, height: 34, color: Colors.grey.shade200),
          // SizedBox(width: 1.5.w),
          Expanded(
            child: Row(
              children: [
                // Open Pana Input
                Expanded(
                  // flex: 2,
                  child: TextField(
                    controller: _openCtrls[index],
                    focusNode: _openNodes[index],
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: (val) {
                      // Auto focus to Close Pana when 3 digits entered
                      if (val.length == 3) {
                        FocusScope.of(context).requestFocus(_closeNodes[index]);
                      }
                    },
                    decoration: _pillFieldDecoration(
                      hint: 'Open Pana',
                      color: color,
                    ),
                  ),
                ),
                SizedBox(width: 1.5.w),

                // Close Pana Input
                Expanded(
                  // flex: 2,
                  child: TextField(
                    controller: _closeCtrls[index],
                    focusNode: _closeNodes[index],
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: (val) {
                      // Auto focus to Amount when 3 digits entered
                      if (val.length == 3) {
                        FocusScope.of(context).requestFocus(_amtNodes[index]);
                      }
                    },
                    decoration: _pillFieldDecoration(
                      hint: 'Close Pana',
                      color: color,
                    ),
                  ),
                ),
                SizedBox(width: 1.5.w),

                // Amount Input
                Expanded(
                  // flex: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.35)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // _amountRupeeChip(color),
                        Expanded(
                          child: TextField(
                            controller: _amtCtrls[index],
                            focusNode: _amtNodes[index],
                            keyboardType: TextInputType.number,
                            style: TextStyle(
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Amount',
                              hintStyle: TextStyle(
                                fontSize: 16.sp,
                                color: Colors.grey.shade500,
                              ),
                              isDense: true,
                              isCollapsed: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
          title: Text(widget.gameName.toUpperCase()),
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
          title: Text(widget.gameName.toUpperCase()),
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
                  _loadInitialData();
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

    final bool isOpenStatus = _gameStatusDisplay.toLowerCase() == 'open';
    final Color statusColor =
        isOpenStatus ? const Color(0xFF2E7D32) : const Color(0xFFD84315);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          widget.gameName.toUpperCase(),
          style: TextStyle(
            fontSize: 19.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.white),
      ),
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 3.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- Date + Status ----
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.calendar_today_rounded,
                                  color: Colors.deepOrange,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: 2.5.w),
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
                                        fontSize: 16.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('EEEE').format(_selectedDate),
                                      style: TextStyle(
                                        fontSize: 14.5.sp,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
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
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              _gameStatusDisplay,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 1.6.h),

              // ---- Wallet Balance ----
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border(
                    left: BorderSide(color: const Color(0xFF2E7D32), width: 4),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF2E7D32),
                        size: 24,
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
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(height: 0.3.h),
                          Text(
                            '₹ ${_balance!.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 19.8.sp,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF2E7D32),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF2E7D32),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 1.6.h),

              // ---- Open / Close Time ----
              Row(
                children: [
                  Expanded(
                    child: _OpenCloseTimeCard(
                      label: 'Open Time',
                      time: _openTime.replaceAll(' IST', ''),
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: _OpenCloseTimeCard(
                      label: 'Close Time',
                      time: _closeTime.replaceAll(' IST', ''),
                      color: const Color(0xFFD84315),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 2.2.h),

              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'OPEN PANA',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'CLOSE PANA',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'AMOUNT',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.h),

              // --- 10 Rows of Inputs (Open | Close | Amount) — numbered badge style ---
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 10,
                separatorBuilder: (_, __) => SizedBox(height: 1.2.h),
                itemBuilder: (context, index) => _buildBidRow(index),
              ),

              SizedBox(height: 2.h),

              // --- ADD Button ---
              Center(
                child: ElevatedButton(
                  onPressed: _addBidsToList,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B0000), // Dark Red
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 1.2.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 2.h),

              // --- Table & Submit ---
              if (_addedBids.isNotEmpty) ...[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // Header
                      Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.grey.shade50,
                        child: Row(
                          children: const [
                            Expanded(
                              child: Center(
                                child: Text(
                                  'NUMBER',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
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
                                    fontSize: 13,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 28),
                          ],
                        ),
                      ),

                      // List Rows
                      ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _addedBids.length,
                        itemBuilder: (context, index) {
                          final bid = _addedBids[index];
                          return Container(
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Colors.grey.shade100),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      '${bid['display']}',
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
                                      size: 18,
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

                      // Total
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.grey.shade50,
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
                                    color: Colors.deepOrange,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 28),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 2.2.h),

                // Submit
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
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
                                fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5), width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(Icons.access_time_rounded, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w800,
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
