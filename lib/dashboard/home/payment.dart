import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';
import 'package:guru/dashboard/home/home.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:gal/gal.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:external_app_launcher/external_app_launcher.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 🔗 NEW: creates the wavy ribbon edge for the green "Thank you" footer,
// matching the reference screenshot's curved transition.
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.45);
    path.quadraticBezierTo(
      size.width * 0.25,
      0,
      size.width * 0.5,
      size.height * 0.35,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.65,
      size.width,
      size.height * 0.15,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// 🔗 NEW: dome-shaped wavy green backdrop behind the check icon in the
// "submitted" tracking modal — matches Image 1's attractive top curve.
class _TopDomeClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.55);
    path.quadraticBezierTo(
      size.width * 0.5,
      -size.height * 0.65,
      size.width,
      size.height * 0.55,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

enum _ReqStage { submitted, verifying }

// 🔗 NEW: pop-in/bounce animation for the green check in the success modal
class _AnimatedCheckIcon extends StatefulWidget {
  const _AnimatedCheckIcon();

  @override
  State<_AnimatedCheckIcon> createState() => _AnimatedCheckIconState();
}

class _AnimatedCheckIconState extends State<_AnimatedCheckIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _scaleAnim = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.4),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.check, color: Colors.white, size: 34),
        ),
      ),
    );
  }
}

// 🔗 NEW: one-time pop-in animation for the blue check in the "submitted" modal
class _AnimatedBlueCheckIcon extends StatefulWidget {
  const _AnimatedBlueCheckIcon();

  @override
  State<_AnimatedBlueCheckIcon> createState() => _AnimatedBlueCheckIconState();
}

class _AnimatedBlueCheckIconState extends State<_AnimatedBlueCheckIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _scaleAnim = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1E4FD6).withOpacity(0.08),
          ),
          child: const Icon(
            Icons.check_circle,
            color: Color(0xFF1E4FD6),
            size: 44,
          ),
        ),
      ),
    );
  }
}

// 🔗 NEW: dotted circular spinner matching the reference "Verification in
// Progress" loader — a ring of dots fading around a rotating circle.
class _DottedSpinner extends StatefulWidget {
  final double size;
  final Color color;
  const _DottedSpinner({this.size = 16, this.color = const Color(0xFF2E7D32)});

  @override
  State<_DottedSpinner> createState() => _DottedSpinnerState();
}

class _DottedSpinnerState extends State<_DottedSpinner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _DottedSpinnerPainter(color: widget.color),
      ),
    );
  }
}

class _DottedSpinnerPainter extends CustomPainter {
  final Color color;
  _DottedSpinnerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const dotCount = 12;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final dotRadius = radius * 0.16;
    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i) / dotCount;
      final opacity = (i + 1) / dotCount;
      final dx = center.dx + (radius - dotRadius) * math.cos(angle);
      final dy = center.dy + (radius - dotRadius) * math.sin(angle);
      final paint =
          Paint()..color = color.withOpacity(opacity.clamp(0.15, 1.0));
      canvas.drawCircle(Offset(dx, dy), dotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedSpinnerPainter oldDelegate) => false;
}

class PaymentScreen extends StatefulWidget {
  final String mobile;
  final double amount;
  final String upiId;
  final String businessName;
  final int? resumeRequestId;

  const PaymentScreen({
    super.key,
    required this.mobile,
    required this.amount,
    required this.upiId,
    this.businessName = 'Sai Online',
    this.resumeRequestId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with SingleTickerProviderStateMixin {
  static const _depositEndpoint = 'deposit_request_api.php';

  // Fixed size used for both the mini UPI-app icon buttons and the
  // "More Apps" button so the row stays perfectly aligned on every device.
  static const double _miniBoxSize = 66;

  // Unified border color used for every mini app tile (PhonePe, Google Pay,
  // Paytm, More Apps) so they all look consistent, matching the screenshot.
  static const Color _miniBorderColor = Color(0xFF1E4FD6);

  bool _busy = false;
  String _qrData = '';
  String _transactionId = '';
  Timer? _qrTimer;
  int _timeLeft = 120; // 2 minutes
  final GlobalKey _qrImageKey = GlobalKey();

  // 🔗 NEW: controller for the user-entered Transaction ID (UTR / Ref No.)
  final TextEditingController _txnIdController = TextEditingController();
  // 🔗 NEW: live status tracking after submit
  static const _statusEndpoint = 'check_deposit_status.php';
  Timer? _statusPollTimer;
  Timer? _verifyCountdownTimer;
  _ReqStage _reqStage = _ReqStage.submitted;
  int _verifySecondsLeft = 5;
  AnimationController?
  _verifyProgressController; // 🔗 NEW: smooth ring animation
  BuildContext? _trackingDialogContext;
  void Function(void Function())? _dialogSetState;

  @override
  void initState() {
    super.initState();
    _transactionId = 'TXN${DateTime.now().millisecondsSinceEpoch}';
    _qrData =
        'upi://pay?pa=${widget.upiId}'
        '&pn=${Uri.encodeComponent(widget.businessName)}'
        '&am=${widget.amount}'
        '&cu=INR'
        '&tn=${Uri.encodeComponent(_transactionId)}';
    if (widget.resumeRequestId == null) {
      _startTimer();
    }
    if (widget.resumeRequestId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTrackingModal(widget.resumeRequestId!);
      });
    }
  }

  @override
  void dispose() {
    _qrTimer?.cancel();
    _statusPollTimer?.cancel(); // 🔗 NEW
    _verifyCountdownTimer?.cancel(); // 🔗 NEW
    _verifyProgressController?.dispose(); // 🔗 NEW
    _txnIdController.dispose(); // 🔗 NEW
    super.dispose();
  }

  void _startTimer() {
    _qrTimer?.cancel();
    _qrTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        if (mounted) setState(() => _timeLeft--);
      } else {
        _expireQR();
      }
    });
  }

  void _expireQR() {
    _qrTimer?.cancel();
    if (!mounted) return;

    // 🔗 UPDATED: close any open dialog first (tracking / incorrect-txn /
    // rejected modal) so the pop below actually lands back on
    // AddWalletScreen (add.dart) instead of just dismissing a dialog.
    _statusPollTimer?.cancel();
    _verifyCountdownTimer?.cancel();
    _verifyProgressController?.stop(); // 🔗 NEW
    if (_trackingDialogContext != null &&
        Navigator.canPop(_trackingDialogContext!)) {
      Navigator.of(_trackingDialogContext!).pop();
    }
    _trackingDialogContext = null;
    _dialogSetState = null;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('⛔ QR Expired. Please try again.')),
    );

    // Small delay so the snackbar is visible before navigating away —
    // then pop back to AddWalletScreen (the screen that pushed this one).
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    });
  }

  String _formatTime(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  String get _amountLabel =>
      widget.amount == widget.amount.roundToDouble()
          ? widget.amount.toStringAsFixed(0)
          : widget.amount.toStringAsFixed(2);

  void _copyUpiId() {
    Clipboard.setData(ClipboardData(text: widget.upiId));
    _toast('UPI ID copied');
  }

  Future<void> _downloadScanner() async {
    try {
      final boundary =
          _qrImageKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        _toast('Scanner not ready yet, try again');
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      await Gal.putImageBytes(
        byteData.buffer.asUint8List(),
        name: 'payment_scanner_${DateTime.now().millisecondsSinceEpoch}',
      );
      _toast('✅ Scanner saved to gallery');
    } catch (e) {
      _toast('Could not save scanner image');
    }
  }

  // 🔗 NEW: paste clipboard content into the Transaction ID field
  Future<void> _pasteTransactionId() async {
    try {
      final data = await Clipboard.getData('text/plain');
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty) {
        _toast('Clipboard is empty');
        return;
      }
      setState(() {
        _txnIdController.text = text;
      });
    } catch (e) {
      _toast('Could not paste from clipboard');
    }
  }

  Future<void> _handleAppLaunch(String appName, String packageName) async {
    try {
      bool isInstalled = await LaunchApp.isAppInstalled(
        androidPackageName: packageName,
      );
      if (isInstalled) {
        await LaunchApp.openApp(
          androidPackageName: packageName,
          openStore: false,
        );
      } else {
        await _openPlayStore(packageName);
      }
    } catch (e) {
      _toast('Error launching $appName');
    }
  }

  Future<void> _openPlayStore(String packageName) async {
    final playStoreUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageName',
    );
    if (await canLaunchUrl(playStoreUri)) {
      await launchUrl(playStoreUri, mode: LaunchMode.externalApplication);
    } else {
      _toast('Could not open Play Store');
    }
  }

  Future<void> _showMoreBanksModal() async {
    final List<Map<String, dynamic>> allBankApps = [
      {
        'name': 'BHIM UPI',
        'package': 'in.org.npci.upiapp',
        'color': Colors.green,
      },
      {
        'name': 'ICICI Bank',
        'package': 'com.csam.icici.bank.imobile',
        'color': Colors.orange,
      },
      {
        'name': 'HDFC Bank',
        'package': 'com.snapwork.hdfc',
        'color': Colors.blue[900]!,
      },
      {
        'name': 'SBI Bank',
        'package': 'com.sbi.lotusintouch',
        'color': Colors.blue,
      },
      {
        'name': 'Axis Bank',
        'package': 'com.axis.mobile',
        'color': Colors.redAccent,
      },
      {
        'name': 'Kotak Bank',
        'package': 'com.msf.kbank.mobile',
        'color': Colors.red[900]!,
      },
      {
        'name': 'IDBI Bank',
        'package': 'com.idbibank.mobile',
        'color': Colors.green[800]!,
      },
      {
        'name': 'Bank of India',
        'package': 'com.boi.mobile',
        'color': Colors.orangeAccent,
      },
      {'name': 'PNB Bank', 'package': 'com.pnb.mbanking', 'color': Colors.red},
      {
        'name': 'Amazon Pay',
        'package': 'in.amazon.mShop.android.shopping',
        'color': Colors.amber,
      },
      {
        'name': 'Freecharge',
        'package': 'com.freecharge.android',
        'color': Colors.blue,
      },
      {'name': 'MobiKwik', 'package': 'com.mobikwik_new', 'color': Colors.red},
      {
        'name': 'Airtel Payments Bank',
        'package': 'com.myairtelapp',
        'color': Colors.red,
      },
      {'name': 'WhatsApp', 'package': 'com.whatsapp', 'color': Colors.green},
      {
        'name': 'Cred',
        'package': 'com.dreamplug.androidapp',
        'color': Colors.black,
      },
    ];

    List<Map<String, dynamic>> installedApps = [];
    for (var app in allBankApps) {
      try {
        bool isInstalled = await LaunchApp.isAppInstalled(
          androidPackageName: app['package'],
        );
        if (isInstalled) installedApps.add(app);
      } catch (_) {}
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select UPI App',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${installedApps.length} apps found on your device',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 15),
              Expanded(
                child:
                    installedApps.isEmpty
                        ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.mobile_off,
                                size: 64,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No UPI apps found',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Please install a UPI app to continue',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        )
                        : ListView.builder(
                          itemCount: installedApps.length,
                          itemBuilder: (context, index) {
                            final app = installedApps[index];
                            return _buildBankTile(
                              app['name'],
                              app['package'],
                              app['color'],
                            );
                          },
                        ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBankTile(String name, String packageName, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(Icons.account_balance, color: color, size: 24),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
        onTap: () {
          Navigator.pop(context);
          _handleAppLaunch(name, packageName);
        },
      ),
    );
  }

  Future<void> _submitPaymentRequest() async {
    // 🔗 NEW: require the Transaction ID before submitting
    final enteredTxnId = _txnIdController.text.trim();
    if (enteredTxnId.isEmpty) {
      _toast('Please enter the Transaction ID (UTR / Reference No.)');
      return;
    }

    setState(() => _busy = true);

    try {
      final data = await ApiClient.post(_depositEndpoint, {
        'mobile': widget.mobile,
        'amount': widget.amount.toString(),
        'payment_method': 'upi_qr',
        'transaction_id': enteredTxnId, // 🔗 sends the user-entered UTR/Ref No.
      });

      if (data['success'] == true) {
        _qrTimer?.cancel();

        if (!mounted) return;

        final int? requestId =
            data['data'] != null
                ? int.tryParse(data['data']['request_id'].toString())
                : null;

        if (requestId == null) {
          _toast('Submitted, but could not track status.');
          return;
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('pending_deposit_id_${widget.mobile}', requestId);
        await prefs.setDouble(
          'pending_deposit_amount_${widget.mobile}',
          widget.amount,
        );

        _showTrackingModal(
          requestId,
        ); // 🔗 NEW: Image-1 style modal + live polling
      } else {
        _toast(data['message'] ?? 'Failed to submit request');
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // 🔗 NEW: Image-1 modal — shows "submitted", polls backend, then
  // transitions to Image-2 verify countdown, then resolves.
  void _showTrackingModal(int requestId) {
    _qrTimer?.cancel();
    _reqStage = _ReqStage.submitted;
    _verifySecondsLeft = 5;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        _trackingDialogContext = dialogCtx;
        return PopScope(
          canPop: false,
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              _dialogSetState = setDialogState;
              return _buildTrackingDialog();
            },
          ),
        );
      },
    );

    _startStatusPolling(requestId);
  }

  void _startStatusPolling(int requestId) {
    _statusPollTimer?.cancel();
    _statusPollTimer = Timer.periodic(const Duration(seconds: 3), (
      timer,
    ) async {
      try {
        final res = await ApiClient.get(
          '$_statusEndpoint?request_id=$requestId',
        );
        if (res['success'] == true) {
          final status = (res['data']['status'] ?? 'pending').toString();
          if (status == 'approved' ||
              status == 'rejected' ||
              status == 'incorrect_txn_id') {
            timer.cancel();
            _beginVerificationCountdown(status);
          }
        }
      } catch (_) {
        // transient network hiccup — keep polling, don't disturb the modal
      }
    });
  }

  void _beginVerificationCountdown(String finalStatus) {
    _verifySecondsLeft = 5;
    _dialogSetState?.call(() {
      _reqStage = _ReqStage.verifying;
    });

    // 🔗 UPDATED: smooth frame-by-frame ring animation, separate from the
    // once-per-second numeral countdown below.
    _verifyProgressController?.dispose();
    _verifyProgressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    _verifyProgressController!.addListener(() {
      _dialogSetState?.call(() {});
    });
    _verifyProgressController!.forward(from: 0);

    _verifyCountdownTimer?.cancel();
    _verifyCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _verifySecondsLeft--;
      if (_verifySecondsLeft <= 0) {
        timer.cancel();
        _resolveTracking(finalStatus);
      } else {
        _dialogSetState?.call(() {});
      }
    });
  }

  void _resolveTracking(String finalStatus) {
    _verifyProgressController?.stop(); // 🔗 NEW
    SharedPreferences.getInstance().then(
      (prefs) => prefs.remove('pending_deposit_id_${widget.mobile}'),
    );
    if (_trackingDialogContext != null &&
        Navigator.canPop(_trackingDialogContext!)) {
      Navigator.of(_trackingDialogContext!).pop();
    }
    _trackingDialogContext = null;
    _dialogSetState = null;

    if (!mounted) return;

    if (finalStatus == 'approved') {
      _showSuccessModal(); // ✅ your existing modal, untouched

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.of(context).pop();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => HomeScreen(mobile: widget.mobile),
            ),
            (route) => false,
          );
        }
      });
    } else if (finalStatus == 'incorrect_txn_id') {
      _showIncorrectTxnIdModal(); // 🔗 new — built once you share the image
    } else {
      _showRejectedModal();
    }
  }

  Future<void> _launchGooglePayWithAmount() async {
    final gpayUri = Uri.parse(
      'tez://upi/pay?pa=${widget.upiId}'
      '&pn=${Uri.encodeComponent(widget.businessName)}'
      '&am=${widget.amount}'
      '&cu=INR'
      '&tn=${Uri.encodeComponent(_transactionId)}',
    );
    try {
      final launched = await launchUrl(
        gpayUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await _handleAppLaunch(
          'Google Pay',
          'com.google.android.apps.nbu.paisa.user',
        );
      }
    } catch (_) {
      await _handleAppLaunch(
        'Google Pay',
        'com.google.android.apps.nbu.paisa.user',
      );
    }
  }

  // 🔗 RESTORED: original two-stage dialog (Image 1 = submitted, Image 2 =
  // verifying countdown) — blue check now pops in once, the small
  // "Verification in Progress" row uses the dotted spinner, and the
  // verifying ring animates smoothly instead of jumping per second.
  Widget _buildTrackingDialog() {
    final bool verifying = _reqStage == _ReqStage.verifying;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Material(
        color: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Container(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!verifying) ...[
                  // ---- Attractive wavy green dome backdrop + check (Image 1 style) ----
                  Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      ClipPath(
                        clipper: _TopDomeClipper(),
                        child: Container(
                          width: double.infinity,
                          height: 9.5.h,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 1.5.h),
                        child: SizedBox(
                          width: 200,
                          height: 120,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                top: 10,
                                left: 20,
                                child: Transform.rotate(
                                  angle: 0.5,
                                  child: Icon(
                                    Icons.square_rounded,
                                    color: const Color(
                                      0xFF2C3E86,
                                    ).withOpacity(0.85),
                                    size: 10,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 2,
                                right: 26,
                                child: Icon(
                                  Icons.auto_awesome,
                                  color: Colors.orange.withOpacity(0.9),
                                  size: 14,
                                ),
                              ),
                              Positioned(
                                top: 30,
                                right: 8,
                                child: Icon(
                                  Icons.star_rounded,
                                  color: Colors.blue.withOpacity(0.8),
                                  size: 12,
                                ),
                              ),
                              Positioned(
                                bottom: 20,
                                left: 16,
                                child: Icon(
                                  Icons.star_rounded,
                                  color: Colors.teal.withOpacity(0.8),
                                  size: 11,
                                ),
                              ),
                              Positioned(
                                bottom: 36,
                                left: 2,
                                child: Transform.rotate(
                                  angle: 0.7,
                                  child: Icon(
                                    Icons.square_rounded,
                                    color: const Color(
                                      0xFF2C3E86,
                                    ).withOpacity(0.7),
                                    size: 8,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 16,
                                right: 20,
                                child: Transform.rotate(
                                  angle: 0.4,
                                  child: Icon(
                                    Icons.square_rounded,
                                    color: Colors.deepPurple.withOpacity(0.75),
                                    size: 9,
                                  ),
                                ),
                              ),
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withOpacity(0.9),
                                      blurRadius: 24,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 82,
                                height: 82,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.green.withOpacity(0.08),
                                ),
                              ),
                              const _AnimatedCheckIcon(), // 🔗 same animated check as success modal
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(5.w, 1.h, 5.w, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 0.4.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 14,
                              height: 1.4,
                              color: const Color(0xFF2E7D32).withOpacity(0.5),
                            ),
                            SizedBox(width: 2.w),
                            const Icon(
                              Icons.circle,
                              size: 4,
                              color: Color(0xFF2E7D32),
                            ),
                            SizedBox(width: 2.w),
                            Container(
                              width: 14,
                              height: 1.4,
                              color: const Color(0xFF2E7D32).withOpacity(0.5),
                            ),
                          ],
                        ),
                        SizedBox(height: 0.6.h),
                        Text(
                          'Payment Request',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 0.3.h),
                        Text(
                          'Submit Ho Gayi ✅',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          'Aapka payment verification process mein hai.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            color: Colors.black54,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            vertical: 1.8.h,
                            horizontal: 4.w,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2E7D32),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet,
                                  color: Colors.white,
                                  size: 21,
                                ),
                              ),
                              SizedBox(width: 3.w),
                              Text(
                                'Amount: ',
                                style: TextStyle(
                                  fontSize: 17.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                '₹${widget.amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2E7D32),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'please 2–5 minutes wait karein. Verification ke baad amount wallet mein add ho jayega.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15.5.sp,
                            color: Colors.black54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 0.8.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const _DottedSpinner(
                              size: 24,
                              color: Color(0xFF2E7D32),
                            ), // 🔗 bigger loader
                            SizedBox(width: 2.w),
                            Flexible(
                              child: Text(
                                'Payment Verification in Progress…',
                                style: TextStyle(
                                  fontSize: 15.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 1.6.h),
                      ],
                    ),
                  ),
                  // ---- Wavy green ribbon footer, edge-to-edge (matches Image 1) ----
                  ClipPath(
                    clipper: _WaveClipper(),
                    child: Container(
                      width: double.infinity,
                      height: 7.h,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      padding: EdgeInsets.only(top: 1.6.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shield,
                              color: Color(0xFF2E7D32),
                              size: 14,
                            ),
                          ),
                          SizedBox(width: 2.w),
                          Flexible(
                            child: Text(
                              'Payment Verification in Progress…',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 5.w,
                      vertical: 3.h,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ---- Image 2: verifying countdown ----
                        SizedBox(
                          width: 70,
                          height: 70,
                          child: AnimatedBuilder(
                            animation:
                                _verifyProgressController ??
                                kAlwaysCompleteAnimation,
                            builder: (context, _) {
                              final progressValue =
                                  _verifyProgressController != null
                                      ? (1 - _verifyProgressController!.value)
                                          .clamp(0.0, 1.0)
                                      : 1.0;
                              return CircularProgressIndicator(
                                value:
                                    progressValue, // 🔗 smooth, not per-second jumps
                                strokeWidth: 4.5,
                                backgroundColor: Colors.grey.shade200,
                                color: const Color(0xFF1E4FD6),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Payment Verify Ho Raha Hai',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          'please thoda wait karein…',
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            color: Colors.black54,
                          ),
                        ),
                        SizedBox(height: 1.6.h),
                        Container(
                          width: 54,
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF1E4FD6).withOpacity(0.08),
                          ),
                          child: Text(
                            '$_verifySecondsLeft',
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E4FD6),
                            ),
                          ),
                        ),
                        SizedBox(height: 1.2.h),
                        Text(
                          'Please wait • Verification in progress',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔗 NEW: Image 3 — rejected
  void _showRejectedModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                color: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE53935),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Request Rejected',
                      style: TextStyle(
                        fontSize: 21.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 1.2.h),
                    Text(
                      'Aapki request submit ho gayi thi, lekin payment receive nahi hui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15.5.sp,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 0.6.h),
                    Text(
                      'Payment complete nahi hone ke karan aapki request reject kar di gayi hai.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15.sp, color: Colors.black54),
                    ),
                    SizedBox(height: 2.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(3.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF2FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '📌 User Guide',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E4FD6),
                            ),
                          ),
                          SizedBox(height: 1.h),
                          _guideStep(1, 'Pehle payment complete karein.'),
                          _guideStep(
                            2,
                            'Payment ke baad Transaction ID enter karein.',
                          ),
                          _guideStep(
                            3,
                            'Payment details sahi tarah enter karein.',
                          ),
                          _guideStep(
                            4,
                            'Phir Submit Payment Request par click karein.',
                          ),
                          _guideStep(
                            5,
                            'Payment verify hone ke baad request process ki jayegi.',
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 1.6.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: 1.2.h,
                        horizontal: 2.w,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '⚠️ Payment complete kiye bina request submit na karein.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          color: Colors.brown[700],
                        ),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    GestureDetector(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _resetForRetry();
                      },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 1.6.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E4FD6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '💳 Please Pay & Submit Again',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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

  // 🔗 NEW: Incorrect Transaction ID modal — matches reference screenshot
  void _showIncorrectTxnIdModal() {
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
              borderRadius: BorderRadius.circular(28),
              child: Container(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // top orange accent strip
                    Container(
                      height: 4,
                      width: double.infinity,
                      color: const Color(0xFFFFA726),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 5.w,
                        vertical: 3.h,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 74,
                                height: 74,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(
                                    0xFFFFA726,
                                  ).withOpacity(0.12),
                                ),
                              ),
                              const Icon(
                                Icons.warning_rounded,
                                color: Color(0xFFFFA726),
                                size: 46,
                              ),
                            ],
                          ),
                          SizedBox(height: 2.h),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Transaction ID ',
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 21.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextSpan(
                                  text: 'सही नहीं है',
                                  style: TextStyle(
                                    color: const Color(0xFFFB8C00),
                                    fontSize: 21.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 1.2.h),
                          Text(
                            'आपके द्वारा दर्ज की गई Transaction ID मान्य नहीं है। सही Transaction ID नीचे दिए गए steps से देखकर दर्ज करें।',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              color: Colors.black54,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(3.5.w),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _txnGuideStep(
                                  1,
                                  'अपना UPI App खोलें',
                                  'जिस UPI App से आपने payment किया है, जैसे Google Pay, PhonePe या Paytm खोलें।',
                                ),
                                Divider(
                                  height: 2.4.h,
                                  color: Colors.grey.shade200,
                                ),
                                _txnGuideStep(
                                  2,
                                  'Payment Details खोलें',
                                  'अपनी की गई payment पर जाकर Transaction Details / Payment Details खोलें।',
                                ),
                                Divider(
                                  height: 2.4.h,
                                  color: Colors.grey.shade200,
                                ),
                                _txnGuideStep(
                                  3,
                                  'सही Transaction ID दर्ज करें',
                                  'वहाँ दिखाई गई Transaction ID को ध्यान से दर्ज करके Submit करें।',
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 1.6.h),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: 1.2.h,
                              horizontal: 2.w,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '⚠️ कृपया किसी दूसरी payment की Transaction ID दर्ज न करें।',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.brown[700],
                              ),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              _resetForTxnIdRetry();
                            },
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(vertical: 1.6.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53935),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'दोबारा Transaction ID दर्ज करें',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5.sp,
                                  fontWeight: FontWeight.bold,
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

  Widget _txnGuideStep(int n, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: const Color(0xFFFB8C00),
          child: Text(
            '$n',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(width: 2.5.w),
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
              SizedBox(height: 0.3.h),
              Text(
                desc,
                style: TextStyle(fontSize: 13.sp, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 🔗 NEW: clears only the txn id field — payment was already made, QR/timer untouched
  // 🔗 UPDATED: clears the txn id field AND restarts the 2-minute payment
  // timer fresh. QR/UPI details stay the same (payment was already made),
  // but the user gets a full new 2-min window to re-enter the correct
  // Transaction ID. If they don't submit in time, _expireQR() fires as
  // usual and pops back to AddWalletScreen.
  void _resetForTxnIdRetry() {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _timeLeft = 120;
      _txnIdController.clear();
    });
    _startTimer();
  }

  Widget _guideStep(int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: const Color(0xFF1E4FD6),
            child: Text(
              '$n',
              style: const TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
          SizedBox(width: 2.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14.5.sp, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  // 🔗 NEW: lets user retry after rejection — regenerates QR/txn id/timer
  void _resetForRetry() {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _timeLeft = 120;
      _transactionId = 'TXN${DateTime.now().millisecondsSinceEpoch}';
      _qrData =
          'upi://pay?pa=${widget.upiId}'
          '&pn=${Uri.encodeComponent(widget.businessName)}'
          '&am=${widget.amount}'
          '&cu=INR'
          '&tn=${Uri.encodeComponent(_transactionId)}';
      _txnIdController.clear();
    });
    _startTimer();
  }

  // 🔗 NEW: "Payment Successful!" modal — matches the reference screenshot
  // (green check with sparkles, amount-paid card, green "Thank you!" footer).
  // 🔗 UPDATED: "Payment Successful!" modal — wavy green ribbon footer +
  // spread-out varied-color sparkles, matching the reference screenshot.
  void _showSuccessModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: 2.h),
                    // ---- Check icon with spread-out decorative sparkles ----
                    SizedBox(
                      width: 200,
                      height: 120,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 10,
                            left: 20,
                            child: Transform.rotate(
                              angle: 0.5,
                              child: Icon(
                                Icons.square_rounded,
                                color: const Color(
                                  0xFF2C3E86,
                                ).withOpacity(0.85),
                                size: 10,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 26,
                            child: Icon(
                              Icons.auto_awesome,
                              color: Colors.orange.withOpacity(0.9),
                              size: 14,
                            ),
                          ),
                          Positioned(
                            top: 30,
                            right: 8,
                            child: Icon(
                              Icons.star_rounded,
                              color: Colors.blue.withOpacity(0.8),
                              size: 12,
                            ),
                          ),
                          Positioned(
                            bottom: 20,
                            left: 16,
                            child: Icon(
                              Icons.star_rounded,
                              color: Colors.teal.withOpacity(0.8),
                              size: 11,
                            ),
                          ),
                          Positioned(
                            bottom: 36,
                            left: 2,
                            child: Transform.rotate(
                              angle: 0.7,
                              child: Icon(
                                Icons.square_rounded,
                                color: const Color(0xFF2C3E86).withOpacity(0.7),
                                size: 8,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            right: 20,
                            child: Transform.rotate(
                              angle: 0.4,
                              child: Icon(
                                Icons.square_rounded,
                                color: Colors.deepPurple.withOpacity(0.75),
                                size: 9,
                              ),
                            ),
                          ),
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.9),
                                  blurRadius: 24,
                                  spreadRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 82,
                            height: 82,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.green.withOpacity(0.08),
                            ),
                          ),
                          const _AnimatedCheckIcon(), // 🔗 animated pop-in check
                        ],
                      ),
                    ),
                    SizedBox(height: 0.4.h),
                    Text(
                      'Payment Successful!',
                      style: TextStyle(
                        color: const Color(0xFF2E7D32),
                        fontSize: 19.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 0.8.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.w),
                      child: Text(
                        'Payment has been credited to your wallet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    // ---- Amount Paid card ----
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 8.w),
                      padding: EdgeInsets.symmetric(
                        horizontal: 3.w,
                        vertical: 1.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2E7D32),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.currency_rupee,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Container(
                            width: 1.2,
                            height: 30,
                            color: Colors.grey.shade300,
                          ),
                          SizedBox(width: 3.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Amount Paid',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '₹${widget.amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: const Color(0xFF2E7D32),
                                  fontSize: 17.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 2.h),
                    // ---- Wavy green "Thank you!" ribbon footer ----
                    ClipPath(
                      clipper: _WaveClipper(),
                      child: Container(
                        width: double.infinity,
                        height: 6.5.h,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        alignment: Alignment.center,
                        padding: EdgeInsets.only(top: 1.6.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Color(0xFF2E7D32),
                                size: 13,
                              ),
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              'Thank you!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5.sp,
                                fontWeight: FontWeight.bold,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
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

  // ---------------- UI PIECES ----------------

  /// QR card now sizes to its natural content (no more Expanded / FittedBox
  /// scale-down). The whole page scrolls, so this just lays out normally —
  /// same pattern as the wallet balance card in add.dart.
  Widget _buildQrCard() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.6.h),
                // 🔗 UPDATED: warm orange gradient (was blue) to match Image 1's
                // "Guruji Online" QR card look. Same diagonal direction as before.
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFF8A00), Color(0xFFF4511E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 16,
                          height: 1.2,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.eco,
                          color: Colors.greenAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.businessName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 16,
                          height: 1.2,
                          color: Colors.white70,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Scan & Pay with Any UPI App',
                      style: TextStyle(color: Colors.white70, fontSize: 13.5),
                    ),
                    const SizedBox(height: 10),
                    RepaintBoundary(
                      key: _qrImageKey,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: _qrData,
                          version: QrVersions.auto,
                          size: 150,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: _copyUpiId,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'UPI ID: ${widget.upiId}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.copy,
                            color: Colors.white70,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 1.2.h,
                right: 3.w,
                child: GestureDetector(
                  onTap: _downloadScanner,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.6.h),
            child: Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet,
                  color: Color(0xFF1E4FD6),
                  size: 20,
                ),
                SizedBox(width: 2.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount to Add',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                    ),
                    Text(
                      '₹${_amountLabel}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E4FD6),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(width: 1, height: 30, color: Colors.grey.shade300),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Left',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                    ),
                    Text(
                      _formatTime(_timeLeft),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E4FD6),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 2.w),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    value: _timeLeft / 120,
                    strokeWidth: 2.2,
                    backgroundColor: Colors.grey[300],
                    color: const Color(0xFF1E4FD6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildAmountTimeRow() {
  //   return Container(
  //     padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.3.h),
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       borderRadius: BorderRadius.circular(14),
  //       border: Border.all(color: Colors.grey.shade200),
  //       boxShadow: [
  //         BoxShadow(
  //             color: Colors.black.withOpacity(0.04),
  //             blurRadius: 6,
  //             offset: const Offset(0, 2)),
  //       ],
  //     ),
  //     child: Row(
  //       children: [
  //         const Icon(Icons.account_balance_wallet, color: Color(0xFF1E4FD6), size: 20),
  //         SizedBox(width: 2.w),
  //         Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Text('Amount to Add',
  //                 style: TextStyle(fontSize: 12.5, color: Colors.grey[600])),
  //             Text('₹${_amountLabel}',
  //                 style: const TextStyle(
  //                     fontSize: 19,
  //                     fontWeight: FontWeight.bold,
  //                     color: Color(0xFF1E4FD6))),
  //           ],
  //         ),
  //         const Spacer(),
  //         Container(width: 1, height: 30, color: Colors.grey.shade300),
  //         const Spacer(),
  //         Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Text('Time Left',
  //                 style: TextStyle(fontSize: 12.5, color: Colors.grey[600])),
  //             Text(_formatTime(_timeLeft),
  //                 style: const TextStyle(
  //                     fontSize: 19,
  //                     fontWeight: FontWeight.bold,
  //                     color: Color(0xFF1E4FD6))),
  //           ],
  //         ),
  //         SizedBox(width: 2.w),
  //         SizedBox(
  //           width: 22,
  //           height: 22,
  //           child: CircularProgressIndicator(
  //             value: _timeLeft / 120,
  //             strokeWidth: 2.2,
  //             backgroundColor: Colors.grey[300],
  //             color: const Color(0xFF1E4FD6),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // 🔗 NEW: Transaction ID (UTR / Reference No.) field — required, with
  // a Paste button, styled to match the reference screenshot.
  Widget _buildTransactionIdField() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.3.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                color: Color(0xFF1E4FD6),
                size: 19,
              ),
              SizedBox(width: 2.w),
              Text(
                'Transaction ID (UTR / Reference No.)',
                style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
              ),
            ],
          ),
          SizedBox(height: 1.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _txnIdController,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E4FD6),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter or Paste Transaction ID',
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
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
                      borderSide: const BorderSide(
                        color: Color(0xFF1E4FD6),
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 2.w),
              GestureDetector(
                onTap: _pasteTransactionId,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 4.w,
                    vertical: 1.5.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E4FD6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Paste',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 🔗 RESTORED: matches Image 1's maroon "Pay with Google Pay only" banner.
  // Widget _buildGPayBanner() {
  //   return GestureDetector(
  //     onTap:
  //         () => _handleAppLaunch(
  //           'Google Pay',
  //           'com.google.android.apps.nbu.paisa.user',
  //         ),
  //     child: Container(
  //       padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.2.h),
  //       decoration: BoxDecoration(
  //         gradient: const LinearGradient(
  //           colors: [Color(0xFF5E0000), Color(0xFF8E0000)],
  //           begin: Alignment.centerLeft,
  //           end: Alignment.centerRight,
  //         ),
  //         borderRadius: BorderRadius.circular(14),
  //       ),
  //       child: Row(
  //         children: [
  //           Container(
  //             width: 40,
  //             height: 40,
  //             decoration: const BoxDecoration(
  //               color: Colors.white,
  //               shape: BoxShape.circle,
  //             ),
  //             padding: const EdgeInsets.all(7),
  //             child: Image.asset('assets/google_pay.jpeg', fit: BoxFit.contain),
  //           ),
  //           SizedBox(width: 3.w),
  //           Expanded(
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 const Text(
  //                   'Pay with Google Pay only',
  //                   style: TextStyle(
  //                     color: Colors.white,
  //                     fontSize: 15.5,
  //                     fontWeight: FontWeight.bold,
  //                   ),
  //                 ),
  //                 const Text(
  //                   'Direct pay using Google Pay',
  //                   style: TextStyle(color: Colors.white70, fontSize: 12.5),
  //                 ),
  //               ],
  //             ),
  //           ),
  //           Container(
  //             padding: const EdgeInsets.all(3),
  //             decoration: BoxDecoration(
  //               shape: BoxShape.circle,
  //               border: Border.all(color: Colors.white54),
  //             ),
  //             child: const Icon(
  //               Icons.chevron_right,
  //               color: Colors.white,
  //               size: 16,
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  /// All four mini tiles now share the exact same border color/width
  /// (matches the screenshot — no more per-brand colored borders).
  Widget _miniAppButton(
    String name,
    String package,
    String asset, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () => _handleAppLaunch(name, package),
      child: Column(
        children: [
          Container(
            width: _miniBoxSize,
            height: _miniBoxSize,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border(
                bottom: BorderSide(color: _miniBorderColor, width: 2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.28),
                  blurRadius: 3,
                  spreadRadius: 0.2,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Image.asset(asset, fit: BoxFit.contain),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreAppsMini() {
    return GestureDetector(
      onTap: _showMoreBanksModal,
      child: Column(
        children: [
          Container(
            width: _miniBoxSize,
            height: _miniBoxSize,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border(
                bottom: BorderSide(color: _miniBorderColor, width: 2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.28),
                  blurRadius: 3,
                  spreadRadius: 0.2,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 11, color: Color(0xFF1E4FD6)),
                  SizedBox(width: 4),
                  Icon(Icons.circle, size: 11, color: Color(0xFF1E4FD6)),
                  SizedBox(width: 4),
                  Icon(Icons.circle, size: 11, color: Color(0xFF1E4FD6)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'More Apps',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreUpiAppsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _miniAppButton('PhonePe', 'com.phonepe.app', 'assets/phonepe.png'),
        _miniAppButton(
          'Google Pay',
          'com.google.android.apps.nbu.paisa.user',
          'assets/google_pay.jpeg',
          onTap:
              () => _handleAppLaunch(
                'Google Pay',
                'com.google.android.apps.nbu.paisa.user',
              ),
        ),
        _miniAppButton('Paytm', 'net.one97.paytm', 'assets/paytm.png'),
        _buildMoreAppsMini(),
      ],
    );
  }

  // Hidden per request — keep for later use.
  // Widget _buildHowToPayBox() {
  //   final steps = [
  //     'Open any\nUPI App',
  //     'Scan this\nQR Code',
  //     'Complete\nthe Payment',
  //     'Click\n"Submit Request"'
  //   ];
  //   return Container(
  //     padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.6.h),
  //     decoration:
  //         BoxDecoration(color: const Color(0xFFEFF2FF), borderRadius: BorderRadius.circular(14)),
  //     child: Column(
  //       mainAxisSize: MainAxisSize.min,
  //       children: [
  //         Row(
  //           children: [
  //             const Icon(Icons.help_outline, color: Color(0xFF1E4FD6), size: 22),
  //             SizedBox(width: 1.5.w),
  //             const Text('How to Pay?',
  //                 style: TextStyle(
  //                     fontWeight: FontWeight.bold,
  //                     fontSize: 14.5,
  //                     color: Color(0xFF1E4FD6))),
  //           ],
  //         ),
  //         SizedBox(height: 1.2.h),
  //         Row(
  //           children: List.generate(steps.length * 2 - 1, (i) {
  //             if (i.isOdd) {
  //               return const Expanded(
  //                   child: Icon(Icons.chevron_right, color: Colors.grey, size: 16));
  //             }
  //             final idx = i ~/ 2;
  //             return Expanded(
  //               flex: 2,
  //               child: Column(
  //                 children: [
  //                   CircleAvatar(
  //                     radius: 18,
  //                     backgroundColor: const Color(0xFF1E4FD6),
  //                     child: Text('${idx + 1}',
  //                         style: const TextStyle(
  //                             color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
  //                   ),
  //                   const SizedBox(height: 5),
  //                   Text(
  //                     steps[idx],
  //                     textAlign: TextAlign.center,
  //                     style: TextStyle(
  //                         fontSize: 11,
  //                         fontWeight: FontWeight.w600,
  //                         color: Colors.grey[800]),
  //                   ),
  //                 ],
  //               ),
  //             );
  //           }),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  /// Orange gradient button, matching the screenshot (was green before).
  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _busy ? null : _submitPaymentRequest,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 1.6.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF7A1A), Color(0xFFF4511E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.deepOrange.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child:
            _busy
                ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  ),
                )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: 2.w),
                    const Text(
                      'Submit Payment Request',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'Payment',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: Row(
              children: [
                const Icon(Icons.verified_user, color: Colors.green, size: 17),
                const SizedBox(width: 4),
                Text(
                  'Secure Payment',
                  style: TextStyle(
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Scrollable now — content lays out at its natural size and scrolls
      // on shorter screens instead of being squeezed/scaled to fit one
      // screen. Same approach as add.dart.
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildQrCard(),
              SizedBox(height: 1.2.h),
              _buildTransactionIdField(), // 🔗 NEW field, placed exactly like image 1
              SizedBox(height: 1.2.h),
              // _buildGPayBanner(), // 🔗 RESTORED — matches Image 1
              SizedBox(height: 1.6.h),
              _buildMoreUpiAppsRow(),
              SizedBox(height: 1.6.h),
              // _buildHowToPayBox(),
              // SizedBox(height: 1.1.h),
              _buildSubmitButton(),
              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }
}
