// lib/Screen/game_rates.dart

import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';

class GameRatesPage extends StatefulWidget {
  const GameRatesPage({super.key});

  @override
  _GameRatesPageState createState() => _GameRatesPageState();
}

class _GameRatesPageState extends State<GameRatesPage> {
  List<Map<String, String>> rates = [];
  bool isLoading = true;
  String errorMessage = '';

  // ✅ Colors cycle in this exact order (matches reference image)
  static const List<Color> _cardColors = [
    Color(0xFFFF7A1A), // orange
    Color(0xFF7C3AED), // purple
    Color(0xFF1976D2), // blue
    Color(0xFF2E7D32), // green
    Color(0xFFE91E8C), // pink/magenta
    Color(0xFF00897B), // teal
    Color(0xFFFF6D00), // deep orange
  ];

  @override
  void initState() {
    super.initState();
    _fetchGameRates();
  }

  Future<void> _fetchGameRates() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final data = await ApiClient.get('game_rates_api.php');

      if (data['success'] == true) {
        final List ratesData = data['data'] as List;

        if (mounted) {
          setState(() {
            rates =
                ratesData
                    .map(
                      (item) => {
                        'game': item['game'].toString(),
                        'rate': item['rate'].toString(),
                      },
                    )
                    .toList();
            isLoading = false;
          });
        }
      } else {
        throw Exception('Failed to load game rates');
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.message;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage =
              'Unable to connect with server. Please check your internet connection, try again.';
          isLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------
  // Orange gradient header with dice + coin decoration (like image)
  // ---------------------------------------------------------------------
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 10,
        bottom: 22,
        left: 16,
        right: 16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF5A00), Color(0xFFFF7A1A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                'Game Rates',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          // Decorative coin + dice (top-right)
          Positioned(
            right: 4,
            top: -6,
            child: SizedBox(
              width: 90,
              height: 70,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.5),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '₹',
                          style: TextStyle(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFB45300),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Transform.rotate(angle: -0.35, child: _buildDie()),
                  ),
                  Positioned(
                    left: 22,
                    bottom: -8,
                    child: Transform.rotate(
                      angle: 0.25,
                      child: _buildDie(size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDie({double size = 28}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(1, 2)),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(size * 0.12),
        children: const [
          SizedBox(),
          Icon(Icons.circle, size: 4, color: Colors.red),
          SizedBox(),
          Icon(Icons.circle, size: 4, color: Colors.red),
          SizedBox(),
          Icon(Icons.circle, size: 4, color: Colors.red),
          SizedBox(),
          Icon(Icons.circle, size: 4, color: Colors.red),
          SizedBox(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Rate card - colored left border, star icon, game name, rate pill
  // ---------------------------------------------------------------------
  Widget _buildRateCard(String game, String rate, Color color) {
    return Container(
      margin: EdgeInsets.only(bottom: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: color, width: 5),
          top: BorderSide(color: color, width: 1),
          right: BorderSide(color: color, width: 1),
          bottom: BorderSide(color: color, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade200, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Icon(Icons.star_rounded, color: color, size: 24),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                game,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                maxLines: 1,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildRatePill(rate, color),
          ),
        ],
      ),
    );
  }

  // ✅ Cleans whatever the API sends (a plain number like "90", or an
  // already-formatted string like "₹10 → ₹90") down to just the final
  // payout amount, e.g. "90" — so it never gets shown twice.
  String _cleanFinalAmount(String rate) {
    String value = rate.trim();
    if (value.contains('→')) {
      value = value.split('→').last.trim();
    }
    value = value.replaceAll('₹', '').trim();
    return value;
  }

  Widget _buildRatePill(String rate, Color color) {
    final finalAmount = _cleanFinalAmount(rate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '₹10',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const Icon(
              Icons.arrow_forward,
              color: Colors.white,
              size: 15,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '₹$finalAmount',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child:
                isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: Colors.deepOrange,
                      ),
                    )
                    : errorMessage.isNotEmpty
                    ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 88),
                        Icon(
                          Icons.wifi_off_rounded,
                          size: 46,
                          color: Colors.grey.shade500,
                        ),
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
                            onPressed: _fetchGameRates,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try again'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                    : RefreshIndicator(
                      onRefresh: _fetchGameRates,
                      color: Colors.deepOrange,
                      child:
                          rates.isEmpty
                              ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(height: 40.h),
                                  Center(
                                    child: Text(
                                      'No game rates available',
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                              : ListView.builder(
                                padding: EdgeInsets.fromLTRB(
                                  4.w,
                                  3.h,
                                  4.w,
                                  3.h,
                                ),
                                itemCount: rates.length,
                                itemBuilder: (context, i) {
                                  final item = rates[i];
                                  final color =
                                      _cardColors[i % _cardColors.length];
                                  return _buildRateCard(
                                    item['game']!,
                                    item['rate']!,
                                    color,
                                  );
                                },
                              ),
                    ),
          ),
        ],
      ),
    );
  }
}
