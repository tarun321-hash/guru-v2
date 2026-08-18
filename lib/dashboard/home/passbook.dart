// lib/Screen/passbook.dart
import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:intl/intl.dart';

class PassbookEntry {
  final String date;
  final String time;
  final String particular;
  final double amount;

  PassbookEntry({
    required this.date,
    required this.time,
    required this.particular,
    required this.amount,
  });

  factory PassbookEntry.fromJson(Map<String, dynamic> json) {
    return PassbookEntry(
      date: json['date'] as String,
      time: json['time'] as String,
      particular: json['particular'] as String,
      amount: (json['amount'] as num).toDouble(),
    );
  }
}

class PassbookPage extends StatefulWidget {
  final String mobile;
  const PassbookPage({super.key, required this.mobile});

  @override
  State<PassbookPage> createState() => _PassbookPageState();
}

class _PassbookPageState extends State<PassbookPage> {
  late Future<List<PassbookEntry>> _futureEntries;
  DateTime _selectedDate = DateTime.now();

  // 🎨 Accent color cycle for card borders/icons — purely visual variety,
  // matching the reference design (red, orange, purple, blue, ...).
  static const List<Color> _accentColors = [
    Color(0xFFE53935), // red
    Color(0xFFFF9800), // orange
    Color(0xFF8E24AA), // purple
    Color(0xFF1E88E5), // blue
    Color(0xFF43A047), // green
    Color(0xFF00ACC1), // teal
    Color(0xFFD81B60), // pink
  ];

  @override
  void initState() {
    super.initState();
    _futureEntries = _fetchPassbook();
  }

  Future<List<PassbookEntry>> _fetchPassbook() async {
    final ymd = DateFormat('yyyy-MM-dd').format(_selectedDate);

    // ApiClient.post already handles SocketException, TimeoutException,
    // FormatException, non-200 status codes, headers, and retry/backoff.
    // We only need to handle the app-level "status" field here.
    final body = await ApiClient.post('bids_sd_api.php', {
      'mobile': widget.mobile,
      'date': ymd,
      'filter_date': ymd,
    });

    if (body['status'] != 'success') {
      throw ApiException(
        ApiErrorType.serverError,
        body['message'] ?? 'Something went wrong on the server.',
      );
    }

    final List data = body['data'] as List;
    return data
        .map((e) => PassbookEntry.fromJson(e as Map<String, dynamic>))
        .where((e) => e.date == ymd)
        .toList();
  }

  Future<void> _refresh() async {
    final f = _fetchPassbook();
    setState(() => _futureEntries = f);
    await f;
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
        _futureEntries = _fetchPassbook();
      });
    }
  }

  // ─── Error Widget ─────────────────────────────────────────────────────────
  Widget _buildErrorWidget(Object error) {
    String message = 'Unable to load passbook. Please try again.';
    IconData icon = Icons.error_outline_rounded;

    if (error is ApiException) {
      message = error.message;
      icon = ApiClient.errorIcon(error.type);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 88),
        Icon(icon, size: 46, color: Colors.grey.shade500),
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
            onPressed: _refresh,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3EC),
      appBar: AppBar(
        backgroundColor: Colors.deepOrange,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Passbook',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              DateFormat('dd/MM/yyyy').format(_selectedDate),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt, color: Colors.white),
            onPressed: _pickDate,
            tooltip: 'Filter Date',
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<PassbookEntry>>(
        future: _futureEntries,
        builder: (context, snap) {
          // ── Loading ──
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.deepOrange),
                  SizedBox(height: 16),
                  Text(
                    'Loading passbook...',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            );
          }

          // ── Error ──
          if (snap.hasError) {
            return _buildErrorWidget(snap.error!);
          }

          // ── Empty ──
          final entries = snap.data!;
          if (entries.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.receipt_long, color: Colors.grey, size: 60),
                  const SizedBox(height: 12),
                  Text(
                    'No entries for ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          // ── Data ──
          return RefreshIndicator(
            onRefresh: _refresh,
            color: Colors.deepOrange,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                final isCredit = e.amount > 0;
                final isPending = e.particular.startsWith('Deposit Pending');
                final isRejected = e.particular.startsWith('Deposit Rejected');
                final isDepositType = isPending || isRejected;
                final accent = _accentColors[i % _accentColors.length];

                // Icon: wallet for deposit/withdraw money-movement rows,
                // play-circle for placed game bids.
                final bool isWalletOp =
                    e.particular.toLowerCase().contains('deposit') ||
                    e.particular.toLowerCase().contains('withdraw');

                Widget leadingIcon;
                if (isWalletOp) {
                  leadingIcon = Icon(
                    Icons.account_balance_wallet_outlined,
                    color: accent,
                    size: 32,
                  );
                } else {
                  leadingIcon = Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  );
                }

                // Status text (top-right) + pill label (bottom-right)
                Widget statusText;
                String pillLabel;
                if (isPending) {
                  statusText = Text(
                    '₹${e.amount.abs().toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                  pillLabel = 'Deposit';
                } else if (isRejected) {
                  statusText = Text(
                    '₹${e.amount.abs().toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                  pillLabel = 'Deposit';
                } else {
                  statusText = Text(
                    '${isCredit ? '+' : '-'}₹${e.amount.abs().toStringAsFixed(2)}',
                    style: TextStyle(
                      color: isCredit ? Colors.green : Colors.red,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                  pillLabel = isCredit ? 'Credit' : 'Debit';
                }

                // Middle particular text — split into main line + optional
                // second line (amount shown as body text for deposit rows).
                // Middle particular text — main line only.
                // Deposit-related entries (Pending / Rejected / Approved)
                // never show the amount as a second line in the body —
                // the amount is shown once, up top in statusText instead.
                // Middle particular text — main line only.
                // Deposit-related entries (Pending / Approved / Rejected)
                // never show the amount as a second line in the body —
                // the amount is shown once, on the right side instead.
                final bool isDepositRelated =
                    e.particular.toLowerCase().contains('deposit');
                final particularLines = e.particular.split('\n');

                // ✅ For deposit rows, don't trust the raw string split —
                // the amount may already be embedded in the first line
                // itself rather than on a separate line. Hardcode the
                // label from status instead, so it can never include
                // the amount no matter how the server formats it.
                final String mainLine =
                    isPending
                        ? 'Deposit Pending'
                        : isRejected
                        ? 'Deposit Rejected'
                        : isDepositRelated
                        ? 'Deposit Approved'
                        : particularLines.first;
                final String? secondLine =
                    isDepositRelated
                        ? null
                        : (particularLines.length > 1
                            ? particularLines[1]
                            : null);
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border(
                      left: BorderSide(color: accent, width: 4),
                      top: BorderSide(color: accent, width: 1),
                      right: BorderSide(color: accent, width: 1),
                      bottom: BorderSide(color: accent, width: 1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  // ✅ FIX: two stacked rows instead of one wide row.
                  // The particulars text now always gets the full card
                  // width (minus icon) to wrap in, on every screen size —
                  // it's no longer squeezed between the date column and
                  // the status/pill column.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                     // ── Row 1: clock icon | date + time ..... amount ──
                      // Date+time shrink first (via Flexible+FittedBox) so
                      // the amount always keeps its full readable size and
                      // is never the one squeezed down on narrow screens.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            color: accent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    e.date.split('-').reversed.join('/'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    e.time,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          statusText,
                        ],
                      ),
                      const SizedBox(height: 8),
                      // ── Row 2: wallet/play icon | particular text | pill ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(width: 22, child: Center(child: leadingIcon)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mainLine,
                                  softWrap: true,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                if (secondLine != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    secondLine,
                                    softWrap: true,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              pillLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}