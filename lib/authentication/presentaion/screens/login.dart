// lib/Screen/login.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guru/dashboard/home/home.dart';
import 'package:guru/authentication/presentaion/screens/signup.dart';
import 'package:sizer/sizer.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _mobileCtl = TextEditingController();
  final _otpCtl = TextEditingController();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _isCheckingSession = true;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  static const Color _brandRed = Color(0xFFE80800);
  static const Color _brandDark = Color(0xFF5B0502);
  static const Color _brandGold = Color(0xFFF5B301);

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final String? savedMobile = prefs.getString('savedMobile');

    if (isLoggedIn && savedMobile != null && savedMobile.isNotEmpty) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen(mobile: savedMobile)),
      );
      return;
    }
    if (mounted) setState(() => _isCheckingSession = false);
  }

  @override
  void dispose() {
    _mobileCtl.dispose();
    _otpCtl.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendSeconds = 30;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    if (_mobileCtl.text.trim().length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 10-digit mobile number')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = await ApiClient.post('send_otp_api.php', {
        'mobile': _mobileCtl.text.trim(),
        'purpose': 'login',
      });
      if (data['success'] == true) {
        setState(() => _otpSent = true);
        _startResendTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OTP sent to your mobile number')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Failed to send OTP')),
        );
      }
    } on ApiException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error, please try again')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtpAndLogin() async {
    if (_otpCtl.text.trim().length != 4) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter the 4-digit OTP')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = await ApiClient.post('verify_otp_api.php', {
        'mobile': _mobileCtl.text.trim(),
        'otp': _otpCtl.text.trim(),
        'purpose': 'login',
      });

      if (data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('savedMobile', data['data']['mobile']);
        await prefs.setString('authToken', data['data']['token']);

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Login successful')));

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(mobile: _mobileCtl.text.trim()),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Login failed')),
        );
      }
    } on ApiException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Network error, please try again')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Styled pill text field used for both mobile + OTP inputs ──
  Widget _pillField({
    required TextEditingController controller,
    required bool enabled,
    required TextInputType keyboardType,
    required int maxLength,
    required IconData icon,
    required String hint,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLength: maxLength,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: _brandDark,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        counterText: '',
        prefixIcon: Icon(icon, color: _brandRed),
        hintText: hint,
        hintStyle: TextStyle(
          color: _brandRed.withOpacity(0.55),
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: _brandRed.withOpacity(0.06),
        contentPadding: EdgeInsets.symmetric(vertical: 1.8.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: _brandRed.withOpacity(0.35)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: _brandRed.withOpacity(0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: _brandRed, width: 1.6),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: _brandRed.withOpacity(0.2)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFE80800)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F6),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ═══════════════════════════════════════════════════
            // DARK RED HERO — logo, welcome text, badge
            // ═══════════════════════════════════════════════════
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_brandDark, _brandRed],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 12, 16, 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: _brandGold.withOpacity(0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.language, color: _brandGold, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'EN',
                                style: TextStyle(
                                  color: _brandGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down,
                                color: _brandGold,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Image.asset(
                      'assets/logo_guruji.png',
                      width: 210,
                      height: 210,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: 1.h),
                    const Text(
                      'WELCOME BACK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: 1.5.h),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: _brandGold.withOpacity(0.7)),
                      ),
                      child: Text(
                        'LOGIN SECURELY',
                        style: TextStyle(
                          color: _brandGold,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    SizedBox(height: 4.h),
                  ],
                ),
              ),
            ),

            Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.fromLTRB(20, 0, 20, 0),
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(34)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.10),
                      blurRadius: 24,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _otpSent ? 'Enter OTP' : 'Enter Mobile Number',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _otpSent
                          ? 'We sent a 4-digit code to ${_mobileCtl.text.trim()}'
                          : "We'll check if you have an account",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 3.h),

                    // Mobile Number
                    _pillField(
                      controller: _mobileCtl,
                      enabled: !_otpSent,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      icon: Icons.smartphone,
                      hint: 'Mobile Number',
                    ),

                    // OTP field — shown after OTP sent
                    if (_otpSent) ...[
                      SizedBox(height: 2.h),
                      _pillField(
                        controller: _otpCtl,
                        enabled: true,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        icon: Icons.sms_outlined,
                        hint: 'Enter 4-digit OTP',
                      ),
                      SizedBox(height: 0.5.h),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _resendSeconds == 0 ? _sendOtp : null,
                          style: TextButton.styleFrom(
                            foregroundColor: _brandRed,
                          ),
                          child: Text(
                            _resendSeconds == 0
                                ? 'Resend OTP'
                                : 'Resend OTP in ${_resendSeconds}s',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],

                    SizedBox(height: _otpSent ? 1.h : 3.h),

                    // Proceed / Verify button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: _brandRed,
                                ),
                              )
                              : ElevatedButton(
                                onPressed:
                                    _otpSent ? _verifyOtpAndLogin : _sendOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _brandDark,
                                  elevation: 3,
                                  shadowColor: _brandDark.withOpacity(0.4),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: Text(
                                  _otpSent ? 'VERIFY & LOGIN' : 'PROCEED',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                    ),

                    SizedBox(height: 2.5.h),

                    Center(
                      child: GestureDetector(
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SignUpPage(),
                              ),
                            ),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 15,
                              color: _brandRed,
                              fontWeight: FontWeight.w600,
                            ),
                            children: const [
                              TextSpan(text: 'Create new account ? '),
                              TextSpan(
                                text: 'Sign up',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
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
    );
  }
}
