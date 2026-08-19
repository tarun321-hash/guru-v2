import 'package:flutter/material.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 🔗 Adjust this import path if your payment.dart lives in a different folder
import 'package:guru/dashboard/home/payment.dart';

class AddWalletScreen extends StatefulWidget {
  final String mobile;
  const AddWalletScreen({super.key, required this.mobile});

  @override
  State<AddWalletScreen> createState() => _AddWalletScreenState();
}

class _AddWalletScreenState extends State<AddWalletScreen> {
  // Endpoints (relative — ApiClient owns the base URL, headers, and retries)
  static const _balanceEndpoint = 'add_wallet_api.php';
  static const _detailsEndpoint = 'get_payment_details_api.php';
  static const _blockCheckEndpoint = 'check_block_status.php'; // 🔗 NEW

  // 🎨 Theme colors (matches the maroon "Add Fund" design)
  static const Color _maroonDark = Color(0xFF4A0404);
  static const Color _maroonLight = Color(0xFF9E0A0A);
  static const Color _screenBg = Color(0xFFFBF4EE);
  static const Color _quickAmountBg = Color(0xFFF4D999); // cream/gold card bg
  static const Color _quickAmountBorder = Color(0xFFE9C371);
  static const Color _walletIconBg = Color(
    0xFFF6A623,
  ); // gold wallet icon square

  // State
  int selectedAmount = 0;
  double currentBalance = 0.0;
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = true;
  ApiException? _loadError;
  Map<String, dynamic> _paySettings = {};

  String _depositVideoUrl = '';

  // ✅ Quick-amount cards, 2 per row (matches screenshot order)
  static const List<int> _quickAmounts = [
    200,
    500,
    1000,
    2000,
    5000,
    10000,
    20000,
  ];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _checkPendingDepositRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final pendingId = prefs.getInt('pending_deposit_id_${widget.mobile}');
    if (pendingId == null) return;

    final amt = prefs.getDouble('pending_deposit_amount_${widget.mobile}') ?? 0;
    final upiId = (_paySettings['admin_upi_id'] ?? '').toString();
    if (!mounted || upiId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => PaymentScreen(
              mobile: widget.mobile,
              amount: amt,
              upiId: upiId,
              businessName:
                  (_paySettings['business_name'] ?? 'Guruji Online').toString(),
              resumeRequestId: pendingId,
            ),
      ),
    );
  }

  Future<void> _loadAllData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final responses = await Future.wait([
        ApiClient.post(_balanceEndpoint, {'mobile': widget.mobile}),
        ApiClient.get(_detailsEndpoint),
      ]);

      final balanceData = responses[0];
      if (balanceData['success'] == true) {
        currentBalance = (balanceData['data']['balance'] as num).toDouble();
      }

      final settingsJson = responses[1];
      if (settingsJson['success'] == true) {
        _paySettings = Map.from(settingsJson['data']);
      }
      _depositVideoUrl = _paySettings['deposit_video_url']?.trim() ?? '';
      await _checkPendingDepositRequest();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  // ✅ Validates the amount then navigates to the dedicated payment page
  Future<void> _continueToPayment() async {
    // 🔗 NEW: check admin block status before any other validation
    final blocked = await _checkDepositBlocked();
    if (blocked) return; // modal already shown inside _checkDepositBlocked

    final amt = double.tryParse(_amountController.text.trim());

    if (amt == null || amt <= 0) {
      _toast('Please enter a valid amount');
      return;
    }

    if (amt < 100) {
      _toast('Minimum deposit amount is ₹100');
      return;
    }

    final upiId = (_paySettings['admin_upi_id'] ?? '').toString();
    if (upiId.isEmpty) {
      _toast('UPI payment unavailable. Contact support.');
      return;
    }

    final businessName =
        (_paySettings['business_name'] ?? 'Guruji Online').toString();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => PaymentScreen(
              mobile: widget.mobile,
              amount: amt,
              upiId: upiId,
              businessName: businessName,
            ),
      ),
    );
  }

  // 🔗 NEW: asks backend if this mobile's deposits are blocked; shows modal if so
  Future<bool> _checkDepositBlocked() async {
    try {
      final res = await ApiClient.post(_blockCheckEndpoint, {
        'mobile': widget.mobile,
      });
      if (res['success'] == true &&
          res['data'] != null &&
          res['data']['blocked'] == true) {
        final number = (res['data']['whatsapp_number'] ?? '').toString();
        final message =
            (res['data']['whatsapp_message'] ??
                    'Hello Sir, Submit button multiple times use kar diya hai. help me Sir. Payment guide please.')
                .toString();
        if (mounted) _showBlockedModal(number, message);
        return true;
      }
      return false;
    } catch (_) {
      return false; // fail-open — a network hiccup shouldn't block the flow
    }
  }

  Future<void> _openWhatsApp(String number, String message) async {
    final cleanNumber = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanNumber.isEmpty) {
      _toast('WhatsApp number not configured. Contact support.');
      return;
    }
    final uri = Uri.parse(
      'https://wa.me/$cleanNumber?text=${Uri.encodeComponent(message)}',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _toast('Could not open WhatsApp.');
    }
  }

  // 🔗 NEW: matches the "Add Wallet Request Under Review" reference screenshot
  void _showBlockedModal(String whatsappNumber, String whatsappMessage) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 6.w),
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ---- Maroon gradient header ----
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 5.w,
                        vertical: 3.h,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_maroonDark, _maroonLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.credit_card,
                              color: _maroonLight,
                              size: 32,
                            ),
                          ),
                          SizedBox(height: 1.4.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 3.5.w,
                              vertical: 0.6.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'ADD WALLET SUPPORT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          SizedBox(height: 1.4.h),
                          Text(
                            'Add Wallet Request Under Review',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.5.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 0.6.h),
                          Text(
                            'Please check your add wallet request status',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ---- White body ----
                    Padding(
                      padding: EdgeInsets.all(4.5.w),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _blockedInfoTile(
                            1,
                            'Multiple Submit Not Allowed',
                            'Aapki add wallet request pehle se submit ho chuki hai. Multiple requests submit karna allowed nahi hai.',
                          ),
                          SizedBox(height: 1.4.h),
                          _blockedInfoTile(
                            2,
                            'Payment Help Required?',
                            'Agar payment karne mein problem aa rahi hai ya payment guide chahiye, Admin se contact karein.',
                          ),
                          SizedBox(height: 2.h),
                          GestureDetector(
                            onTap:
                                () => _openWhatsApp(
                                  whatsappNumber,
                                  whatsappMessage,
                                ),
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(vertical: 1.6.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFF25D366),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withOpacity(0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.chat,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  SizedBox(width: 2.5.w),
                                  Text(
                                    'Contact Admin on WhatsApp',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            'Admin Support • $whatsappNumber',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 1.6.h),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'Close',
                                style: TextStyle(
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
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
            ),
          ),
        );
      },
    );
  }

  Widget _blockedInfoTile(int number, String title, String desc) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _maroonLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 0.4.h),
                Text(
                  desc,
                  style: TextStyle(fontSize: 12.5.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Custom app bar — maroon gradient, back arrow, title, plain balance pill
  // ---------------------------------------------------------------------
  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight + 8),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_maroonDark, _maroonLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                SizedBox(width: 1.w),
                Expanded(
                  child: Text(
                    'Add Fund',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 6.w,
                    vertical: 0.8.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    '₹ ${currentBalance.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: const Color(0xFF14142B),
                      fontWeight: FontWeight.w800,
                      fontSize: 18.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ✅ "How to Deposit" — white card with a maroon circular video icon
  Widget _buildDepositVideoBanner() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () async {
          String url = _depositVideoUrl.trim();
          if (url.isEmpty) {
            _toast('Video link is not configured.');
            return;
          }

          if (!url.startsWith('http://') && !url.startsWith('https://')) {
            url = 'https://$url';
          }

          try {
            final uri = Uri.parse(url);
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (e) {
            _toast('Could not open video link. Please check the URL.');
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: _maroonLight,
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.desktop_windows_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    Positioned(
                      bottom: 4,
                      right: 6,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.play_arrow,
                          color: _maroonLight,
                          size: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How to Deposit',
                      style: TextStyle(
                        color: _maroonLight,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Watch step-by-step guide',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: _maroonLight, size: 26),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ Total wallet balance — maroon gradient card, gold wallet icon left,
  // amount + label stacked to the right (matches screenshot layout)
  Widget _buildWalletBalanceCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_maroonDark, _maroonLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _maroonLight.withOpacity(0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _walletIconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            // 🔁 Swap for Image.asset('assets/icons/wallet.png') once
            // you provide the exact wallet artwork from the screenshot.
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹ ${currentBalance.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total Wallet Balance',
                  style: TextStyle(
                    color: Colors.amber[400],
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ "Enter Amount" label + plain rounded input box (matches screenshot)
  Widget _buildAmountInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter Amount',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16.5.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 1.2.h),
        TextFormField(
          controller: _amountController,
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          decoration: InputDecoration(
            hintText: 'Enter Amount',
            hintStyle: TextStyle(
              color: Colors.grey[400],
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _maroonLight, width: 1.8),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 18,
            ),
          ),
        ),
      ],
    );
  }

  // ✅ Quick amount cards — 2 per row, cream/gold pills (matches screenshot)
  Widget _buildQuickAmountGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _quickAmounts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.6,
      ),
      itemBuilder: (context, index) => _buildAmountCard(_quickAmounts[index]),
    );
  }

  Widget _buildAmountCard(int amt) {
    final sel = selectedAmount == amt;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedAmount = amt;
          _amountController.text = amt.toString();
        });
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _quickAmountBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: sel ? _maroonLight : _quickAmountBorder,
            width: sel ? 2 : 1,
          ),
        ),
        child: Text(
          '$amt',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }

  // ✅ Pay Now button — solid maroon pill, centered white bold text
  Widget _buildContinueButton() {
    return GestureDetector(
      onTap: _continueToPayment,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          color: _maroonDark,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: _maroonDark.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'Pay Now',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      final error = _loadError!;
      return Scaffold(
        backgroundColor: _screenBg,
        appBar: _buildAppBar(),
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
                    _isLoading = true;
                    _loadError = null;
                  });
                  _loadAllData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _maroonLight,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _screenBg,
      appBar: _buildAppBar(),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: _maroonLight),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // if (_depositVideoUrl.isNotEmpty) _buildDepositVideoBanner(),
                    _buildWalletBalanceCard(),
                    const SizedBox(height: 22),
                    _buildAmountInput(),
                    SizedBox(height: 12.sp),
                    _buildQuickAmountGrid(),
                    const SizedBox(height: 20),
                    _buildContinueButton(),
                  ],
                ),
              ),
    );
  }
}
