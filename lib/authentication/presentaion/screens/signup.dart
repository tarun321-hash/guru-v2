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
      children: [
        Container(
          width: double.infinity,
          color: Colors.black,
          child: Column(
            children: [
              Image.asset(
  'assets/guruji-logo.png',
  width: 200,
  height: 200,
  fit: BoxFit.contain,
),
                SizedBox(height: 4.h),
                ],
          ),
        ),
                Container(
                  height: 8.h,
                  width: double.infinity,
                  color: const Color(0xFF5B0502),
                  child: Row(
                    children: [
                      Container(width: 10.w, color: const Color(0xFFE80800)),
                      SizedBox(width: 4.w),
                      Text(
                        'CREATE A NEW ACCOUNT',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 3.h),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [

                // Username
                TextFormField(
                  controller: _usernameController,
                  enabled: !_otpSent,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.person,
                      color: Color(0xFFE80800),
                    ),
                    hintText: 'Username',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.sp),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                SizedBox(height: 2.h),

                // Mobile
                TextFormField(
                  controller: _mobileController,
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
                    hintText: 'Mobile Number',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.sp),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                SizedBox(height: 2.h),

                // OTP field — shown only after OTP sent
                if (_otpSent) ...[
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                  SizedBox(height: 2.h),
                ],

                // Action button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        _isLoading
                            ? null
                            : (_otpSent ? _verifyAndRegister : _sendOtp),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE80800),
                      padding: EdgeInsets.symmetric(vertical: 14),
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
                              _otpSent ? 'VERIFY & SIGN UP' : 'SEND OTP',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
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
                      style: TextStyle(fontSize: 19.sp),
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
                          fontSize: 19.sp,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
