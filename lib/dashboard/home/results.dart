// lib/Screen/results.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

List<ResultEntry> _parseItems(String raw) {
  final decoded = jsonDecode(raw);
  final List<dynamic> items;
  if (decoded is Map<String, dynamic>) {
    items = decoded['items'] is List ? decoded['items'] as List : const [];
  } else if (decoded is List) {
    items = decoded;
  } else {
    items = const [];
  }

  final results = <ResultEntry>[];
  for (final item in items) {
    if (item is Map<String, dynamic>) {
      try {
        results.add(ResultEntry.fromJson(item));
      } catch (e, st) {
        debugPrint('Skipping invalid result item: $e\n$st');
      }
    }
  }
  return results;
}

class _ResultLoadException implements Exception {
  const _ResultLoadException(this.message);

  final String message;

  @override
  String toString() => message;
}

// INR currency format: ₹1,23,456
final NumberFormat _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

class ResultEntry {
  final String badge;
  final String game;
  final int gameNo;
  final String dateDisp;
  final String dateYmd;
  final String bidId;
  final String digits;
  final double amount;
  final String timeDisp;
  final String session;
  final String result;
  final double winPay;
  final double indivAmount;
  final String numberLabel; // new field

  ResultEntry({
    required this.badge,
    required this.game,
    required this.gameNo,
    required this.dateDisp,
    required this.dateYmd,
    required this.bidId,
    required this.digits,
    required this.amount,
    required this.timeDisp,
    required this.session,
    required this.result,
    required this.winPay,
    required this.indivAmount,
    required this.numberLabel,
  });

  factory ResultEntry.fromJson(Map<String, dynamic> j) {
    final String badgeRaw = (j['badge'] ?? '').toString();
    final String numberLabel = (j['number_label'] ?? '').toString();
    final String badgeKey = badgeRaw.toUpperCase();

    String displayDigits =
        (j['entered_number'] ??
                j['enterednumber'] ??
                j['family_key'] ??
                j['familykey'] ??
                j['digits'] ??
                '')
            .toString();

    if (badgeKey == 'PANELFM' || badgeKey == 'JODIFM') {
      displayDigits = displayDigits.isNotEmpty ? displayDigits : 'Family';
    } else if (badgeKey == 'SP-DP-TP') {
      final String panna = (j['digits'] ?? '').toString().trim();
      if (panna.length == 3) {
        final List<int> ds =
            panna.split('').map((c) => int.tryParse(c) ?? 0).toList();
        final int keyDigit = (ds[0] + ds[1] + ds[2]) % 10;
        final String type;
        if (ds[0] == ds[1] && ds[1] == ds[2]) {
          type = 'TP';
        } else if (ds[0] == ds[1] || ds[1] == ds[2] || ds[0] == ds[2]) {
          type = 'DP';
        } else {
          type = 'SP';
        }
        displayDigits = '$keyDigit-$type';
      }
    } else if (badgeKey == 'HS') {
      final String openPick = (j['digits'] ?? '').toString().trim();
      final String closePick = (j['bid_cp'] ?? '').toString().trim();
      displayDigits = '$openPick x $closePick';
    } else if (badgeKey == 'FS') {
      final String openPana = (j['digits'] ?? '').toString().trim();
      final String closePana = (j['bid_cp'] ?? '').toString().trim();
      displayDigits = '$openPana x $closePana';
    }

    final double amt =
        (j['amount'] is num)
            ? (j['amount'] as num).toDouble()
            : (double.tryParse((j['amount'] ?? '0').toString()) ?? 0.0);

    final String badgeCheck = (j['badge'] ?? '').toString().toUpperCase();
    final bool isFamilyItem =
        badgeCheck == 'PANELFM' ||
        badgeCheck == 'JODIFM' ||
        badgeCheck == 'SP-DP-TP';
    final double indivAmt =
        isFamilyItem
            ? ((j['per_number_amount'] is num)
                ? (j['per_number_amount'] as num).toDouble()
                : (double.tryParse(
                      (j['per_number_amount'] ?? '0').toString(),
                    ) ??
                    amt))
            : amt;

    final String resultText = (j['result'] ?? '').toString();

    final double winPay =
        (j['win_amount'] is num)
            ? (j['win_amount'] as num).toDouble()
            : (double.tryParse(
                  (j['win_amount'] ?? j['pay'] ?? '0').toString(),
                ) ??
                0.0);

    return ResultEntry(
      badge: badgeRaw,
      numberLabel: numberLabel,
      game: (j['game'] ?? '').toString(),
      gameNo:
          (j['game_no'] is num)
              ? (j['game_no'] as num).toInt()
              : (int.tryParse((j['game_no'] ?? '0').toString()) ?? 0),
      dateDisp: (j['date_disp'] ?? '').toString(),
      dateYmd: (j['date'] ?? '').toString(),
      bidId: (j['bid_id'] ?? '').toString(),
      digits: displayDigits,
      amount: amt,
      timeDisp: (j['time'] ?? '').toString(),
      session: (j['session'] ?? '').toString(),
      result: resultText,
      winPay: winPay,
      indivAmount: indivAmt,
    );
  }
}

class ResultsPage extends StatefulWidget {
  final String mobile;
  const ResultsPage({super.key, required this.mobile});

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  // ✅ endpoint is now just the path — ApiClient.baseUrl supplies the host
  static const String _endpoint = 'api_trs1.php';

  late Future<List<ResultEntry>> _futureResults;
  DateTime _selectedDate = DateTime.now();
  Timer? _pollTimer;
  int _refreshIntervalSec = 60;
  Map<String, double> _payoutRates = {};
  List<ResultEntry> _lastGoodResults = const <ResultEntry>[];

  bool _fetching = false;

  // ✅ UI ONLY: accent color cycled per card index — drives the left border
  // and the badge-chip gradient, matching the reference design where each
  // card gets a different accent regardless of game type.
  static const List<Color> _cardAccentColors = [
    Color(0xFFFF5722), // orange
    Color(0xFFE91E63), // pink/red
    Color(0xFF7B1FA2), // purple
    Color(0xFF2E7D32), // green
    Color(0xFF00ACC1), // teal
    Color(0xFF2962FF), // blue
  ];

  Color _cardAccent(int index) =>
      _cardAccentColors[index % _cardAccentColors.length];

  String _baseFamilyBidId(String bidId) {
    final parts = bidId.split('_');
    if (parts.length >= 2) return '${parts[0]}_${parts[1]}';
    return bidId;
  }

  bool _isFamilyBadge(String badge) =>
      badge == 'PanelFM' || badge == 'JodiFM' || badge == 'SP-DP-TP';

  @override
  void initState() {
    super.initState();
    _futureResults = _fetchResults();
    _setupPolling(_refreshIntervalSec);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _setupPolling(int seconds) {
    _pollTimer?.cancel();
    if (seconds <= 0) return;
    _pollTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      if (!mounted || _fetching) return;
      // FIX: block body so the closure returns void, not the Future
      // produced by the `_futureResults = _fetchResults()` assignment.
      setState(() {
        _futureResults = _fetchResults();
      });
    });
  }

  List<ResultEntry> _collapseFamilyCards(List<ResultEntry> src) {
    final Map<String, _Agg> agg = {};
    final List<ResultEntry> out = [];
    final Set<String> seen = {};

    for (final r in src) {
      if (!_isFamilyBadge(r.badge)) {
        out.add(r);
        continue;
      }
      final base = _baseFamilyBidId(r.bidId);
      if (!agg.containsKey(base)) {
        agg[base] = _Agg(first: r);
        seen.add(base);
      }
      agg[base]!.add(r);
    }

    for (final base in seen) {
      out.add(
        agg[base]!.buildCollapsed(
          familyLabel: _familyLabel,
          baseBidId: _baseFamilyBidId,
        ),
      );
    }

    return out;
  }

  Future<List<ResultEntry>> _fetchResults() async {
    try {
      final results = await _fetchResultsImpl();
      _lastGoodResults = results;
      return results;
    } on _ResultLoadException {
      rethrow;
    } on ApiException catch (e) {
      throw _ResultLoadException(e.message);
    } catch (e, st) {
      debugPrint('Result history load failed: $e\n$st');
      throw _ResultLoadException(_friendlyLoadMessage(e));
    }
  }

  String _friendlyLoadMessage(Object error) {
    final msg = error.toString().toLowerCase();

    if (msg.contains('bad response') ||
        msg.contains('server') ||
        msg.contains('statuscode') ||
        msg.contains('status code')) {
      return 'Unable to load game history right now. Please try again in a moment.';
    }

    return 'Unable to load game history. Please try again.';
  }

  Future<List<ResultEntry>> _fetchResultsImpl() async {
    if (_fetching) return _futureResults;
    _fetching = true;

    try {
      final ymd = DateFormat('yyyy-MM-dd').format(_selectedDate);

      final payload = {
        'mobile': widget.mobile,
        'date': ymd,
        'filter_date': ymd,
      };

      // ApiClient.postRaw handles headers, retry-with-backoff, timeouts,
      // and redirect-following — same behavior as before, one shared place.
      final resp = await ApiClient.postRaw(_endpoint, payload);

      if (resp.statusCode != 200) {
        throw ApiException(
          ApiErrorType.serverError,
          'Bad response (${resp.statusCode}).',
        );
      }

      final raw = resp.body.trimLeft();
      if (raw.isEmpty || (!raw.startsWith('{') && !raw.startsWith('['))) {
        throw const ApiException(
          ApiErrorType.serverError,
          'Received an unexpected response from the server.',
        );
      }

      late final Map<String, dynamic> body;
      try {
        body = jsonDecode(raw) as Map<String, dynamic>;
        final rawRates = body['payout_rates'];
        if (rawRates is Map) {
          _payoutRates = {
            for (final e in rawRates.entries)
              e.key.toString():
                  (e.value is num)
                      ? (e.value as num).toDouble()
                      : double.tryParse(e.value.toString()) ?? 0.0,
          };
        }
      } catch (_) {
        throw const ApiException(
          ApiErrorType.serverError,
          'Received an unexpected response from the server.',
        );
      }

      if ((body['ok'] ?? false) != true) {
        throw const _ResultLoadException(
          'Unable to load game history right now. Please try again in a moment.',
        );
      }

      final int interval =
          (body['refresh_interval_sec'] is num)
              ? (body['refresh_interval_sec'] as num).toInt()
              : int.tryParse('${body['refresh_interval_sec'] ?? ''}') ?? 60;
      if (_refreshIntervalSec != interval) {
        _refreshIntervalSec = interval;
        _setupPolling(_refreshIntervalSec);
      } else if (_pollTimer == null) {
        _setupPolling(_refreshIntervalSec);
      }

      // OFFLOAD heavy parsing + collapse to background isolate
      final results = await compute(_parseItems, raw);
      final collapsed = _collapseFamilyCards(results);
      return collapsed;
    } finally {
      _fetching = false;
    }
  }

  String _familyLabel(String badge, List<String> digitsList) {
    if (badge == 'PanelFM') {
      final anyNum = digitsList.firstWhere(
        (x) => x.trim().isNotEmpty,
        orElse: () => '',
      );
      return anyNum.isEmpty ? 'Family' : anyNum;
    }

    if (badge == 'JodiFM') {
      final any = digitsList.firstWhere(
        (x) => x.trim().isNotEmpty,
        orElse: () => '',
      );
      return any.isEmpty ? 'Family' : any;
    }

    if (badge == 'SP-DP-TP') {
      final any = digitsList.firstWhere(
        (x) => x.trim().isNotEmpty,
        orElse: () => '',
      );
      return any.isEmpty ? 'SP-DP-TP' : any;
    }

    return 'Family';
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (d != null && d != _selectedDate) {
      setState(() {
        _selectedDate = d;
        _futureResults = _fetchResults();
      });
    }
  }

  void _retryResults() {
    // FIX: block body so the closure returns void, not the Future
    // produced by the `_futureResults = _fetchResults()` assignment.
    setState(() {
      _futureResults = _fetchResults();
    });
  }

  Color _badgeColor(String tag) {
    switch (tag.toUpperCase()) {
      case 'HS':
        return Colors.deepOrange;
      case 'FS':
        return Colors.green;
      case 'SD':
        return Colors.blue;
      case 'DP':
        return Colors.teal;
      case 'TP':
        return Colors.indigo;
      case 'JD':
        return Colors.orange;
      case 'JODIFM':
        return Colors.deepPurple;
      case 'PANELFM':
        return Colors.brown;
      case 'SP-DP-TP':
        return Colors.teal[800]!;
      case 'SP':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getLabelForEntry(ResultEntry r) {
    if (r.badge == 'SP-DP-TP') {
      final parts = r.digits.split('-');
      if (parts.length == 2) {
        final type = parts[1].toUpperCase();
        switch (type) {
          case 'SP':
            return 'Digits';
          case 'DP':
            return 'Digits';
          case 'TP':
            return 'Digits';
          default:
            return 'SP-DP-TP';
        }
      }
      return 'SP-DP-TP';
    }
    if (r.badge == 'JD') return 'Jodi';
    if (r.numberLabel.isNotEmpty) return r.numberLabel;
    if (r.badge == 'FS') return 'Full Sangam';
    if (r.badge == 'HS') return 'Half Sangam';
    if (r.badge == 'JD') return 'Jodi';
    return 'Digits';
  }

  String _getDisplayBadge(ResultEntry r) {
    if (r.badge == 'SP') return 'Single Panna';
    if (r.badge == 'DP') return 'Double Panna';
    if (r.badge == 'TP') return 'Triple Panna';

    if (r.badge == 'SP-DP-TP') {
      final parts = r.digits.split('-');
      if (parts.length == 2) {
        final type = parts[1].toUpperCase();
        switch (type) {
          case 'SP':
            return 'SP';
          case 'DP':
            return 'DP';
          case 'TP':
            return 'TP';
          default:
            return r.badge;
        }
      }
      return r.badge;
    }
    return r.badge;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.deepOrange),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'My Game History',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.filter_alt_outlined,
              color: Colors.deepOrange,
            ),
            onPressed: _pickDate,
            tooltip: 'Filter Date',
          ),
        ],
        // ✅ UI ONLY: decorative dot-and-line divider under the title,
        // matching the reference design.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(18),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange.shade100,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 46,
                  height: 2,
                  color: Colors.deepOrange.shade100,
                ),
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepOrange.withOpacity(0.4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                Container(width: 46, height: 2, color: Colors.deepOrange),
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(left: 6),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange.shade100,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: Colors.deepOrange,
        onRefresh: () async {
          final f = _fetchResults();
          // FIX: block body so the closure returns void, not the Future
          // assigned to _futureResults.
          setState(() {
            _futureResults = f;
          });
          try {
            await f;
          } catch (_) {
            // The FutureBuilder displays the friendly retry state.
          }
        },
        child: FutureBuilder<List<ResultEntry>>(
          future: _futureResults,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.deepOrange),
              );
            }
            if (snap.hasError) {
              final cachedResults = _lastGoodResults;
              if (cachedResults.isNotEmpty) {
                return _buildResultsList(
                  cachedResults,
                  notice: snap.error.toString(),
                );
              }
              return _buildLoadError(snap.error.toString());
            }

            final results = snap.data ?? const <ResultEntry>[];
            if (results.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 80),
                  Center(child: Text('No bids found.')),
                ],
              );
            }

            return _buildResultsList(results);
          },
        ),
      ),
    );
  }

  Widget _buildLoadError(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 88),
        Icon(Icons.wifi_off_rounded, size: 46, color: Colors.grey.shade500),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            message,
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
            onPressed: _retryResults,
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

  Widget _buildResultsList(List<ResultEntry> results, {String? notice}) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: results.length + (notice == null ? 0 : 1),
      itemBuilder: (context, i) {
        if (notice != null && i == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.orange.shade800,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notice,
                    style: TextStyle(
                      color: Colors.orange.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  color: Colors.orange.shade900,
                  tooltip: 'Retry',
                  onPressed: _retryResults,
                ),
              ],
            ),
          );
        }
        final resultIndex = notice == null ? i : i - 1;
        final r = results[resultIndex];
        final isWin = r.result.toLowerCase().startsWith('you win');
        final isPending = r.result.toLowerCase().contains('pending');
        double displayPay = r.winPay;
        if (isWin && displayPay <= 0) {
          final rate = _payoutRates[r.badge] ?? 0.0;
          displayPay = r.amount * rate;
        }
        final String resultLine =
            isWin ? 'You won ${_inr.format(displayPay)}' : r.result;

        final bool isFamilyCard =
            r.badge == 'PanelFM' ||
            r.badge == 'JodiFM' ||
            r.badge == 'SP-DP-TP';
        final String displayIndivAmt = '₹${r.indivAmount.toStringAsFixed(0)}';
        final String displayTotalAmt =
            isFamilyCard
                ? '₹${r.amount.toStringAsFixed(0)}'
                : '₹${r.amount.toStringAsFixed(2)}';

        // ✅ UI ONLY: accent now cycles per card index (matches reference),
        // instead of being fixed to the game-type badge.
        final Color accentColor = _cardAccent(resultIndex);
        final Color statusBg =
            isWin
                ? Colors.green.shade50
                : (isPending ? Colors.orange.shade50 : Colors.red.shade50);
        final Color statusFg =
            isWin
                ? Colors.green.shade700
                : (isPending ? Colors.orange.shade800 : Colors.red.shade700);

        return RepaintBoundary(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border(left: BorderSide(color: accentColor, width: 5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: badge chip + divider + game name + icon
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accentColor,
                              accentColor.withOpacity(0.75),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _getDisplayBadge(r),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 1,
                        height: 20,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.game,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.history,
                          size: 18,
                          color: Colors.deepOrange.shade400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Date banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                          color: Colors.deepOrange.shade400,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          r.dateDisp,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Value boxes
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildValueBox(_getLabelForEntry(r), r.digits),
                      ),
                      const SizedBox(width: 10),
                      if (isFamilyCard) ...[
                        Expanded(
                          flex: 2,
                          child: _buildValueBox('Amt', displayIndivAmt),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: _buildValueBox('Total Amt', displayTotalAmt),
                        ),
                      ] else
                        Expanded(
                          flex: 2,
                          child: _buildValueBox('Total Amt', displayTotalAmt),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Time, session pill, status pill
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: Colors.grey.shade500,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        r.timeDisp,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.green.shade200),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sync,
                              color: Colors.green.shade600,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              r.session.toUpperCase(),
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // ✅ FIX: Expanded must be a direct child of Row/Flex.
                      // Previously it was nested inside Padding
                      // (Padding -> Expanded), which threw:
                      // "Incorrect use of ParentDataWidget... Expanded wants
                      // to apply FlexParentData but ancestor is Padding".
                      // That assertion is silently swallowed in release
                      // builds and blanks the whole page's render output on
                      // physical devices. Swapped nesting order below —
                      // Expanded is now the direct Row child, Padding moved
                      // inside it. No visual/behavioral change otherwise.
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: 15.w),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 1.2.h,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusFg,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    resultLine,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: statusFg,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildValueBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.deepOrange,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class _Agg {
  _Agg({required this.first});

  final ResultEntry first;
  double totalAmount = 0;
  double totalWinPay = 0;
  bool anyWin = false;
  bool anyPending = false;
  final List<String> digitsList = [];

  void add(ResultEntry r) {
    totalAmount += r.amount;
    totalWinPay += r.winPay;
    digitsList.add(r.digits);

    final t = r.result.toLowerCase();
    if (t.startsWith('you win')) anyWin = true;
    if (t.contains('pending')) anyPending = true;
  }

  ResultEntry buildCollapsed({
    required String Function(String badge, List<String> digitsList) familyLabel,
    required String Function(String bidId) baseBidId,
  }) {
    final String res =
        anyWin ? 'You win' : (anyPending ? 'Pending' : 'Better luck');

    final String label = familyLabel(first.badge, digitsList);

    return ResultEntry(
      badge: first.badge,
      numberLabel: first.numberLabel,
      game: first.game,
      gameNo: first.gameNo,
      dateDisp: first.dateDisp,
      dateYmd: first.dateYmd,
      bidId: baseBidId(first.bidId),
      digits: label,
      amount: totalAmount,
      indivAmount: first.indivAmount,
      timeDisp: first.timeDisp,
      session: first.session,
      result: res,
      winPay: totalWinPay,
    );
  }
}
