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

    return SafeArea(
      child: Scaffold(
  backgroundColor: Colors.white,
  body: SingleChildScrollView(
    child: Column(
      children: [
        Container(
          width: double.infinity,
          color: Colors.black,
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Image.asset(
  'assets/guruji-logo.png',
  width: 200,
  height: 200,
  fit: BoxFit.contain,
),
              SizedBox(height: 5.h),
            ],
          ),
        ),
              Container(
                height: 9.h,
                width: double.infinity,
                color: const Color(0xFF5B0502),
                child: Row(
                  children: [
                    Container(width: 10.w, color: const Color(0xFFE80800)),
                    SizedBox(width: 5.w),
                    Text(
                      'LOGIN YOUR ACCOUNT',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 2.h),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    SizedBox(height: 1.h),

                    // Mobile Number
                    TextFormField(
                      controller: _mobileCtl,
                      enabled: !_otpSent,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        counterText: '',
                        prefixIcon: const Icon(
                          Icons.phone,
                          color: Color(0xFFE80800),
                        ),
                        hintText: 'Enter Mobile Number',
                        filled: true,
                        fillColor: Colors.grey[200],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.sp),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // OTP field — shown after OTP sent
                    if (_otpSent) ...[
                      TextFormField(
                        controller: _otpCtl,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          counterText: '',
                          prefixIcon: const Icon(
                            Icons.sms,
                            color: Color(0xFFE80800),
                          ),
                          hintText: 'Enter 4-digit OTP',
                          filled: true,
                          fillColor: Colors.grey[200],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30.sp),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      SizedBox(height: 1.h),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _resendSeconds == 0 ? _sendOtp : null,
                          child: Text(
                            _resendSeconds == 0
                                ? 'Resend OTP'
                                : 'Resend OTP in ${_resendSeconds}s',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    _isLoading
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                          onPressed: _otpSent ? _verifyOtpAndLogin : _sendOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE80800),
                            padding: EdgeInsets.symmetric(
                              horizontal: 26.w,
                              vertical: 2.h,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30.sp),
                            ),
                          ),
                          child: Text(
                            _otpSent ? 'VERIFY & LOGIN' : 'SEND OTP',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              SizedBox(height: 3.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Create New Account? ',
                    style: TextStyle(fontSize: 17.sp, color: Colors.black),
                  ),
                  GestureDetector(
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SignUpPage()),
                        ),
                    child: Text(
                      'SIGNUP',
                      style: TextStyle(
                        fontSize: 18.sp,
                        color: const Color(0xFFE80800),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }
}
