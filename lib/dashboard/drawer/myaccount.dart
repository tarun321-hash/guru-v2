// lib/Screen/myaccount.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';

// ═══════════════════════════════════════════════════════════════════════
// Wavy bottom-edge clipper used by the gradient header
// ═══════════════════════════════════════════════════════════════════════
class _HeaderWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 55);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.52,
      size.height - 35,
    );
    path.quadraticBezierTo(
      size.width * 0.78,
      size.height - 75,
      size.width,
      size.height - 15,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ✅ UI ONLY: mirrored wave clipper for the decorative footer blob seen at
// the bottom of the reference design.
class _FooterWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, 55);
    path.quadraticBezierTo(size.width * 0.22, -15, size.width * 0.5, 35);
    path.quadraticBezierTo(size.width * 0.78, 85, size.width, 20);
    path.lineTo(size.width, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Small scattered-dot decoration echoing the reference design
class _DotField extends StatelessWidget {
  final Color color;
  final int columns;
  final int rows;
  const _DotField({required this.color, this.columns = 4, this.rows = 5});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(columns * rows, (_) {
        return Container(
          width: 3.5,
          height: 3.5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
      }),
    );
  }
}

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

  static const Color _brandDark = Color(0xFFBF360C);
  static const Color _brandStart = Color(0xFFFF7A1A);
  static const Color _brandEnd = Color(0xFFE64A19);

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

  // ── Small diamond + line divider used under the title and inside the card
  Widget _diamondDivider({Color color = Colors.white70}) {
    return Row(
      children: [
        Expanded(child: Divider(color: color, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Transform.rotate(
            angle: 0.785398, // 45deg
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 1.4),
              ),
            ),
          ),
        ),
        Expanded(child: Divider(color: color, thickness: 1)),
      ],
    );
  }

  // ── Floating-label text field styled like the reference (colored
  // outline, colored square leading icon, label sitting on the border)
  Widget _styledField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color accent,
    bool enabled = true,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: Color(0xFF212121),
      ),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: TextStyle(
          color: accent,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        // ✅ UI ONLY: keep the white background even when the field is
        // disabled (e.g. the read-only mobile field), matching the
        // reference — the `enabled` flag still blocks editing as before.
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.withOpacity(0.5), width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.withOpacity(0.5), width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.withOpacity(0.5), width: 1.4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6F1),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ═══════════════════════════════════════════════════
            // GRADIENT WAVE HEADER
            // ═══════════════════════════════════════════════════
            ClipPath(
              clipper: _HeaderWaveClipper(),
              child: Container(
                height: 230,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_brandStart, _brandEnd, _brandDark],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 18,
                      bottom: 70,
                      child: Opacity(
                        opacity: 0.35,
                        child: _DotField(
                          color: Colors.white,
                          columns: 4,
                          rows: 4,
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 20, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ✅ UI ONLY: darker glowing circle behind the
                            // back arrow, matching the reference.
                            Material(
                              color: _brandDark.withOpacity(0.55),
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: Colors.white.withOpacity(0.25),
                                  width: 1,
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.of(context).maybePop(),
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  const SizedBox(height: 10),
                                  const Text(
                                    'My Account',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 60,
                                    ),
                                    child: _diamondDivider(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person, color: _brandEnd),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ═══════════════════════════════════════════════════
            // WHITE CARD (overlaps the header wave)
            // ═══════════════════════════════════════════════════
            SizedBox(height: 2.h),
            Transform.translate(
              offset: const Offset(0, -60),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _profileFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [_brandStart, _brandEnd],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: _brandStart.withOpacity(0.18),
                                  width: 6,
                                ),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Edit Profile',
                                    style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Update your account details and keep your profile secure',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.grey.shade600,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // ✅ UI ONLY: solid (not outlined) pencil icon,
                            // matching the reference.
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _brandStart.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.edit,
                                color: _brandEnd,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _diamondDivider(color: _brandStart.withOpacity(0.35)),
                        const SizedBox(height: 22),

                        // Username field
                        _styledField(
                          controller: _userCtl,
                          label: 'Username',
                          icon: Icons.person_outline,
                          accent: _brandEnd,
                          validator: (v) {
                            if (v == null || v.trim().length < 3) {
                              return 'At least 3 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Mobile field
                        _styledField(
                          controller: _mobileCtl,
                          label: 'Mobile Number',
                          icon: Icons.call_outlined,
                          accent: const Color(0xFF2979FF),
                          enabled: false,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 26),

                        // Save button
                        Material(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _loadingProfile ? null : _submitProfile,
                            child: Ink(
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [_brandStart, _brandEnd],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // ✅ UI ONLY: faint dot texture on the
                                  // button, matching the reference.
                                  Positioned(
                                    right: 60,
                                    top: 0,
                                    bottom: 0,
                                    child: ClipRect(
                                      child: Opacity(
                                        opacity: 0.15,
                                        child: _DotField(
                                          color: Colors.white,
                                          columns: 3,
                                          rows: 3,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.shield_outlined,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        const Spacer(),
                                        Text(
                                          _loadingProfile
                                              ? 'Saving...'
                                              : 'Save Profile',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child:
                                              _loadingProfile
                                                  ? const Padding(
                                                    padding: EdgeInsets.all(8),
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: _brandEnd,
                                                          strokeWidth: 2.4,
                                                        ),
                                                  )
                                                  : const Icon(
                                                    Icons.arrow_forward,
                                                    color: _brandEnd,
                                                    size: 18,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ═══════════════════════════════════════════════════
            // "Your information is safe" banner
            // ═══════════════════════════════════════════════════
            Transform.translate(
              offset: const Offset(0, -40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _brandStart.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _brandStart.withOpacity(0.18)),
                  ),
                  child: Row(
                    children: [
                      // ✅ UI ONLY: solid gradient badge with a shield-check
                      // glyph, matching the reference (was an outlined
                      // circle with a plain verified-user icon).
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_brandStart, _brandEnd],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.gpp_good,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your Information is Safe',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'We never share your details with anyone.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.lock_outline,
                        color: _brandStart.withOpacity(0.4),
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ═══════════════════════════════════════════════════
            // ✅ UI ONLY: decorative footer wave + dot field, matching the
            // bottom of the reference design. Purely visual — no
            // interactive content.
            // ═══════════════════════════════════════════════════
            SizedBox(height: 12.h),
            Transform.translate(
              offset: const Offset(0, 20),
              child: SizedBox(
                height: 300,
                width: double.infinity,
                child: ClipPath(
                  clipper: _FooterWaveClipper(),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_brandStart, _brandEnd, _brandDark],
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Opacity(
                          opacity: 0.35,
                          child: _DotField(
                            color: Colors.white,
                            columns: 4,
                            rows: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
