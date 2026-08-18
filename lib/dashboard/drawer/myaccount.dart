// lib/Screen/myaccount.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';

class MyAccountPage extends StatefulWidget {
  final String mobile;
  const MyAccountPage({super.key, required this.mobile});

  @override
  _MyAccountPageState createState() => _MyAccountPageState();
}

class _MyAccountPageState extends State<MyAccountPage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _mpinFormKey = GlobalKey<FormState>();

  final _userCtl = TextEditingController();
  final _mobileCtl = TextEditingController();

  final _currentCtl = TextEditingController();
  final _newCtl = TextEditingController();
  final _confirmCtl = TextEditingController();

  bool _loadingProfile = false;
  bool _loadingMpin = false;

  final bool _currentObscured = true;
  final bool _newObscured = true;
  final bool _confirmObscured = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    try {
      final body = await ApiClient.post('get_profile_api.php', {
        'mobile': widget.mobile,
      });

      if (body['status'] == 'success') {
        final data = body['data'];
        if (mounted) {
          setState(() {
            _userCtl.text = data['username'] ?? '';
            _mobileCtl.text = data['mobile'] ?? '';
          });
        }
      } else {
        _showSnack(body['message'] ?? 'Failed to load profile', isError: true);
      }
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('Failed to load profile data', isError: true);
    }
  }

  Future<void> _submitProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    setState(() => _loadingProfile = true);

    try {
      final body = await ApiClient.post('settings_api.php', {
        'mobile': widget.mobile,
        'new_username': _userCtl.text.trim(),
      });
      final success = body['status'] == 'success';
      _showSnack(
        success
            ? 'Profile updated successfully.'
            : (body['message'] ?? 'Update failed'),
        isError: !success,
      );
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('Network error. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _submitMpin() async {
    if (!_mpinFormKey.currentState!.validate()) return;
    setState(() => _loadingMpin = true);

    try {
      final body = await ApiClient.post('settings_api.php', {
        'mobile': widget.mobile,
        'current_password': _currentCtl.text,
        'new_password': _newCtl.text,
      });
      final success = body['status'] == 'success';
      _showSnack(
        success
            ? 'MPIN changed successfully.'
            : (body['message'] ?? 'Change failed'),
        isError: !success,
      );
      if (success) {
        _currentCtl.clear();
        _newCtl.clear();
        _confirmCtl.clear();
      }
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('Network error. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _loadingMpin = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    _userCtl.dispose();
    _mobileCtl.dispose();
    _currentCtl.dispose();
    _newCtl.dispose();
    _confirmCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.grey.shade400),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('My Account', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.deepOrange,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _profileFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _userCtl,
                        decoration: InputDecoration(
                          labelText: 'Username',
                          border: border,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 3) {
                            return 'At least 3 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _mobileCtl,
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: 'Mobile',
                          border: border,
                          filled: true,
                          fillColor: Colors.grey.shade200,
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loadingProfile ? null : _submitProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child:
                              _loadingProfile
                                  ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Text('Save Profile'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
