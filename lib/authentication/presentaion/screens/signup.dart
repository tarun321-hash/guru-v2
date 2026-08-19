// lib/Screen/signup.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guru/dashboard/home/home.dart';
import 'package:guru/authentication/presentaion/screens/login.dart';
import 'package:sizer/sizer.dart';

// ═══════════════════════════════════════════════════════════════════════
// Arrow-flag clipper for the bright red tab on the left of the ribbon
// ═══════════════════════════════════════════════════════════════════════
class _ArrowFlagClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final double point = size.height * 0.42;
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width - point, 0);
    path.lineTo(size.width, size.height / 2);
    path.lineTo(size.width - point, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});
  @override
  _SignUpPageState createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isLoading = false;
  bool _otpSent = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  static const Color _brandRed = Color(0xFFE80800);
  static const Color _brandDark = Color(0xFF5B0502);
  static const Color _brandGold = Color(0xFFF5B301);

  @override
  void dispose() {
    _usernameController.dispose();
    _mobileController.dispose();
    _otpController.dispose();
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
    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter username')));
      return;
    }
    if (_mobileController.text.trim().length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 10-digit mobile number')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = await ApiClient.post('send_otp_api.php', {
        'mobile': _mobileController.text.trim(),
        'purpose': 'signup',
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

  Future<void> _verifyAndRegister() async {
    if (_otpController.text.trim().length != 4) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter the 4-digit OTP')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Step 1: verify OTP
      final verifyData = await ApiClient.post('verify_otp_api.php', {
        'mobile': _mobileController.text.trim(),
        'otp': _otpController.text.trim(),
        'purpose': 'signup',
      });
      if (verifyData['success'] != true) {
        throw Exception(verifyData['message'] ?? 'OTP verification failed');
      }

      // Step 2: complete registration
      final regResp = await ApiClient.postRaw('register_api.php', {
        'username': _usernameController.text.trim(),
        'mobile': _mobileController.text.trim(),
      });
      final regData = jsonDecode(regResp.body) as Map<String, dynamic>;
      if (regResp.statusCode == 201 && regData['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('savedMobile', regData['data']['mobile']);
        await prefs.setString('authToken', regData['data']['token']);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(mobile: _mobileController.text.trim()),
          ),
        );
      } else {
        throw Exception(regData['message'] ?? 'Registration failed');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Pill field with a circular icon badge + thin divider, matching
  // the reference design ──
  Widget _pillField({
    required TextEditingController controller,
    required bool enabled,
    required IconData icon,
    required String hint,
    TextInputType? keyboardType,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _brandRed.withOpacity(0.22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF3A3A3A),
        ),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontWeight: FontWeight.w500,
          ),
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 6, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: _brandRed,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Container(width: 1.2, height: 24, color: Colors.grey.shade300),
              ],
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ═══════════════════════════════════════════════
                // BLACK HERO with logo
                // ═══════════════════════════════════════════════
                Container(
                  width: double.infinity,
                  color: Colors.black,
                  child: Column(
                    children: [
                      SizedBox(height: 3.h),
                      Image.asset(
                        'assets/logo_guruji.png',
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                      SizedBox(height: 4.h),
                    ],
                  ),
                ),

                // ═══════════════════════════════════════════════
                // RIBBON BANNER
                // ═══════════════════════════════════════════════
                Container(
                  height: 9.h,
                  color: Colors.black,
                  child: Stack(
                    children: [
                      // Dark maroon banner strip, full width, gold rules
                      // top and bottom.
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: _brandDark,
                            border: Border(
                              top: BorderSide(color: _brandGold, width: 1.4),
                              bottom: BorderSide(color: _brandGold, width: 1.4),
                            ),
                          ),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 118),
                          child: Text(
                            'CREATE A NEW ACCOUNT',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                      // Bright red arrow-flag tab on the left
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 100,
                        child: ClipPath(
                          clipper: _ArrowFlagClipper(),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [Color(0xFFFF3B1F), _brandRed],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 3.h),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      // Username
                      _pillField(
                        controller: _usernameController,
                        enabled: !_otpSent,
                        icon: Icons.person,
                        hint: 'Username',
                      ),
                      SizedBox(height: 2.h),

                      // Mobile
                      _pillField(
                        controller: _mobileController,
                        enabled: !_otpSent,
                        icon: Icons.phone,
                        hint: 'Mobile Number',
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                      SizedBox(height: 2.h),

                      // OTP field — shown only after OTP sent
                      if (_otpSent) ...[
                        _pillField(
                          controller: _otpController,
                          enabled: true,
                          icon: Icons.sms,
                          hint: 'Enter 4-digit OTP',
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        SizedBox(height: 1.h),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 2.h),
                      ],

                      // Action button
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFF3B1F), _brandDark],
                            ),
                            borderRadius: BorderRadius.circular(50),
                            border: Border.all(
                              color: _brandGold.withOpacity(0.8),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _brandRed.withOpacity(0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed:
                                _isLoading
                                    ? null
                                    : (_otpSent
                                        ? _verifyAndRegister
                                        : _sendOtp),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(50),
                              ),
                            ),
                            child:
                                _isLoading
                                    ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : Text(
                                      _otpSent
                                          ? 'VERIFY & SIGN UP'
                                          : 'SEND OTP',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                          ),
                        ),
                      ),
                      SizedBox(height: 3.h),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: TextStyle(
                              fontSize: 15.sp,
                              color: const Color(0xFF3A3A3A),
                            ),
                          ),
                          GestureDetector(
                            onTap:
                                () => Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginPage(),
                                  ),
                                ),
                            child: Text(
                              'LOGIN',
                              style: TextStyle(
                                fontSize: 15.sp,
                                color: _brandRed,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
