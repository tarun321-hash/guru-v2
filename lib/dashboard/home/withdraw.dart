import 'package:flutter/material.dart';
import 'package:guru/dashboard/home/home.dart';
import 'package:guru/services/api_client_service.dart';
import 'package:sizer/sizer.dart';
import 'package:flutter/services.dart';


class BankDetail {
  final String holderName, bankName, accountNo, ifsc;
  BankDetail({
    required this.holderName,
    required this.bankName,
    required this.accountNo,
    required this.ifsc,
  });

  factory BankDetail.fromJson(Map<String, dynamic> j) => BankDetail(
        holderName: j['holder_name'] ?? '',
        bankName: j['bank_name'] ?? '',
        accountNo: j['account_no'] ?? '',
        ifsc: j['ifsc'] ?? '',
      );
}

class WithdrawPointsScreen extends StatefulWidget {
  final String mobile;
  const WithdrawPointsScreen({super.key, required this.mobile});

  @override
  State<WithdrawPointsScreen> createState() => _WithdrawPointsScreenState();
}

class _WithdrawPointsScreenState extends State<WithdrawPointsScreen> {
  final TextEditingController _amountCtl = TextEditingController();
  final TextEditingController _paymentDetailCtl = TextEditingController();

  final TextEditingController _holderCtl = TextEditingController();
  final TextEditingController _bankNameCtl = TextEditingController();
  final TextEditingController _accountNoCtl = TextEditingController();
  final TextEditingController _ifscCtl = TextEditingController();
  final TextEditingController _nameCtl = TextEditingController();

  String? _selectedMethod;
  String _openTimeStr = "Loading...";
  String _closeTimeStr = "Loading...";

  bool _isLoading = true;
  bool _submitting = false;
  bool _submittingBank = false;
  bool _noInternet = false;

  double _currentBalance = 0.0;

  BankDetail? _bankDetail;
  bool _bankConfirmed = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _noInternet = false;
      });
    }

    try {
      final results = await Future.wait([
        ApiClient.post('add_wallet_api.php', {'mobile': widget.mobile}),
        ApiClient.post('get_bank_details_api.php', {
          'mobile': widget.mobile,
        }).catchError((e) => <String, dynamic>{'status': false}),
        ApiClient.get('get_settings_api.php'),
      ]);

      final balanceData = results[0];
      final bankData = results[1];
      final settingsData = results[2];

      if (balanceData['success'] == true) {
        _currentBalance = (balanceData['data']['balance'] as num).toDouble();
      }

      if (bankData['status'] == true) {
        final bd = BankDetail.fromJson(bankData['data']);
        _bankDetail = bd;
        _bankConfirmed = true;
        _holderCtl.text = bd.holderName;
        _bankNameCtl.text = bd.bankName;
        _accountNoCtl.text = bd.accountNo;
        _ifscCtl.text = bd.ifsc;
      } else {
        _bankDetail = null;
        _bankConfirmed = false;
      }

      if (settingsData['status'] == true) {
        _openTimeStr = settingsData['data']['withdraw_open'] ?? '10:00 AM';
        _closeTimeStr = settingsData['data']['withdraw_close'] ?? '11:00 AM';
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _noInternet = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (e.type == ApiErrorType.noInternet) {
            _noInternet = true;
          } else {
            _toast(e.message);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _amountCtl.dispose();
    _paymentDetailCtl.dispose();
    _holderCtl.dispose();
    _bankNameCtl.dispose();
    _accountNoCtl.dispose();
    _ifscCtl.dispose();
    _nameCtl.dispose();
    super.dispose();
  }

  void _showTimeRestrictedPopup(String openTime, String closeTime) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top icon — banknote in soft blue rounded square (matches image 2)
              Container(
                width: 15.w,
                height: 15.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FE),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text('💸', style: TextStyle(fontSize: 24.sp)),
              ),
              SizedBox(height: 1.8.h),
              Text(
                'Withdrawal Information',
                style: TextStyle(
                  fontSize: 19.sp.clamp(18, 22),
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 2.2.h),

              // Withdrawal Request Time card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(3.5.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 18.sp.clamp(16, 20), color: const Color(0xFF1792F2)),
                        SizedBox(width: 1.5.w),
                        Text(
                          'Withdrawal Request Time',
                          style: TextStyle(
                            fontSize: 14.5.sp.clamp(13, 16),
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1792F2),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 1.4.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 1.6.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE3E3E3)),
                      ),
                      child: Text(
                        '$openTime – $closeTime',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17.sp.clamp(16, 20),
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Text(
                      'Withdrawal requests sirf isi time mein accept/process ki jayengi.',
                      style: TextStyle(
                        fontSize: 12.5.sp.clamp(11.5, 14),
                        color: const Color(0xFF6F6F6F),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 2.h),

              // Fast Withdrawal checklist card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(3.5.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bolt, size: 18.sp.clamp(16, 20), color: const Color(0xFFE28B14)),
                        SizedBox(width: 1.5.w),
                        Text(
                          'Fast Withdrawal',
                          style: TextStyle(
                            fontSize: 14.5.sp.clamp(13, 16),
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1792F2),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 1.2.h),
                    _popupChecklistRow('Minimum: ₹500'),
                    _popupChecklistRow('Maximum: No Limit'),
                    _popupChecklistRow('Withdrawal: 1 request per day'),
                    _popupChecklistRow('Big Amount Withdrawal fast bank transfer'),
                    _popupChecklistRow('Super Fast Processing'),
                  ],
                ),
              ),
              SizedBox(height: 2.h),

              // Warning notice
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.6.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0DE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2A04C), width: 1.1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16.sp.clamp(15, 18), color: const Color(0xFFE28B14)),
                    SizedBox(width: 2.w),
                    Expanded(
                      child: Text(
                        'Please request withdrawal only during the available request time.',
                        style: TextStyle(
                          fontSize: 12.5.sp.clamp(11.5, 14),
                          color: const Color(0xFF7A4F17),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 2.2.h),

              // Continue button
              SizedBox(
                width: double.infinity,
                height: 6.5.h,
                child: ElevatedButton(
                  onPressed: () {
  Navigator.of(context).pop(); // close the dialog
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => HomeScreen(mobile: widget.mobile)),
    (route) => false,
  );
},
style: ElevatedButton.styleFrom(
  backgroundColor: const Color(0xFF1B4FD8),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
),
                  child: Text(
                    'Continue TO HOME ✅',
                    style: TextStyle(
                      fontSize: 15.sp.clamp(14, 17),
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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
}

Widget _popupChecklistRow(String text) {
  return Padding(
    padding: EdgeInsets.symmetric(vertical: 0.5.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 5.w,
          height: 5.w,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF1792F2),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.check, size: 11.sp.clamp(10, 13), color: Colors.white),
        ),
        SizedBox(width: 2.5.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.sp.clamp(12, 15),
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

  void _toast(String msg, {bool ok = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _saveBankDetails() async {
    if (_holderCtl.text.trim().isEmpty ||
        _bankNameCtl.text.trim().isEmpty ||
        _accountNoCtl.text.trim().isEmpty ||
        _ifscCtl.text.trim().isEmpty) {
      _toast('Please fill all bank fields');
      return;
    }

    setState(() => _submittingBank = true);

    try {
      final jsonResp = await ApiClient.post('save_bank_details_api.php', {
        'mobile': widget.mobile,
        'holder_name': _holderCtl.text.trim(),
        'bank_name': _bankNameCtl.text.trim(),
        'account_no': _accountNoCtl.text.trim(),
        'ifsc': _ifscCtl.text.trim(),
      });

      if (jsonResp['status'] == true) {
        setState(() {
          _bankDetail = BankDetail(
            holderName: _holderCtl.text.trim(),
            bankName: _bankNameCtl.text.trim(),
            accountNo: _accountNoCtl.text.trim(),
            ifsc: _ifscCtl.text.trim(),
          );
          _bankConfirmed = true;
        });
        _toast('Bank details saved', ok: true);
      } else {
        _toast(jsonResp['message'] ?? 'Failed to save');
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast('Error saving: $e');
    } finally {
      if (mounted) setState(() => _submittingBank = false);
    }
  }

  Future<void> _deleteBankDetails() async {
    try {
      final jsonResp = await ApiClient.post('delete_bank_details_api.php', {
        'mobile': widget.mobile,
      });

      if (jsonResp['status'] == true) {
        setState(() {
          _bankDetail = null;
          _bankConfirmed = false;
          _holderCtl.clear();
          _bankNameCtl.clear();
          _accountNoCtl.clear();
          _ifscCtl.clear();
        });
        _toast('Bank details removed', ok: true);
      } else {
        _toast(jsonResp['message'] ?? 'Failed to remove');
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast('Error removing: $e');
    }
  }

  void showSuccessPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 220,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
            decoration: const BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 48),
                SizedBox(height: 12),
                Text(
                  'Withdrawal\nRequested!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  Future<void> _submitWithdraw() async {
    if (_nameCtl.text.trim().isEmpty) {
      _toast('Please enter your name');
      return;
    }

    final amt = double.tryParse(_amountCtl.text) ?? 0;
    if (amt <= 0) {
      _toast('Enter a valid amount');
      return;
    }
    if (amt < 500) {
      _toast('Minimum withdrawal amount is ₹500');
      return;
    }
    if (amt > _currentBalance) {
      _toast('Insufficient balance');
      return;
    }
    if (_selectedMethod == null) {
      _toast('Select a withdrawal method');
      return;
    }
    if (_selectedMethod == 'Bank Account' &&
        (!_bankConfirmed || _bankDetail == null)) {
      _toast('Please confirm bank details');
      return;
    }

    setState(() => _submitting = true);

    try {
      final body = <String, dynamic>{
        'mobile': widget.mobile,
        'amount': amt,
        'method': _selectedMethod,
        'name': _nameCtl.text.trim(),
      };

      if (_selectedMethod == 'Bank Account') {
        body.addAll({
          'holder_name': _bankDetail!.holderName,
          'bank_name': _bankDetail!.bankName,
          'account_no': _bankDetail!.accountNo,
          'ifsc': _bankDetail!.ifsc,
        });
      } else {
        if (_paymentDetailCtl.text.trim().isEmpty) {
          _toast('Please enter your $_selectedMethod details');
          setState(() => _submitting = false);
          return;
        }
        body['payment_details'] = _paymentDetailCtl.text.trim();
      }

      final json = await ApiClient.post('withdraw_api.php', body);
      final success = json['status'] == true;

      if (success) {
        setState(() {
          _currentBalance =
              double.tryParse(json['data']['wallet_balance'].toString()) ??
                  _currentBalance;
          _amountCtl.clear();
          _nameCtl.clear();
        });
        showSuccessPopup();
      } else {
        if (json['code'] == 'OUTSIDE_WITHDRAW_TIME') {
          _showTimeRestrictedPopup(
            json['data']?['open'] ?? _openTimeStr,
            json['data']?['close'] ?? _closeTimeStr,
          );
        } else {
          _toast(json['message'] ?? 'Failed');
        }
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast('Error: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    required IconData icon,
    Color iconBg = const Color(0xFFE9F8E8),
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: Color(0xFF7B7B7B),
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      prefixIcon: Container(
        width: 56,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            bottomLeft: Radius.circular(24),
          ),
        ),
        child: Icon(icon, color: const Color(0xFF0D8F1E), size: 24),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFE8E8E8), width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFE8E8E8), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFF0D8F1E), width: 1.4),
      ),
    );
  }

  Widget _buildPaymentTile({
    required String title,
    required String subtitle,
    required String method,
    required Widget brandWidget,
  }) {
    final selected = _selectedMethod == method;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? const Color(0xFF1AA21E) : const Color(0xFFE7E7E7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _selectedMethod = method),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 26,
                alignment: Alignment.center,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.grey.shade700,
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF0D8F1E),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7B1010),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        color: Color(0xFF5F5F5F),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 1,
                height: 52,
                color: const Color(0xFFD5D5D5),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 72,
                child: Center(child: brandWidget),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Bank details entry form (shown when Bank Account is selected & no bank saved yet)
  Widget _buildBankDetailsForm() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E7E7), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add Your Bank Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF7B1010),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _holderCtl,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 16, color: Color(0xFF555555)),
            decoration: _fieldDecoration(
              hintText: 'Account Holder Name',
              icon: Icons.person_outline,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bankNameCtl,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 16, color: Color(0xFF555555)),
            decoration: _fieldDecoration(
              hintText: 'Bank Name',
              icon: Icons.account_balance_outlined,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _accountNoCtl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 16, color: Color(0xFF555555)),
            decoration: _fieldDecoration(
              hintText: 'Account Number',
              icon: Icons.pin_outlined,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ifscCtl,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 16, color: Color(0xFF555555)),
            decoration: _fieldDecoration(
              hintText: 'IFSC Code',
              icon: Icons.confirmation_number_outlined,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _submittingBank ? null : _saveBankDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D8F1E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submittingBank
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save Bank Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Saved bank details preview card (shown when a bank detail already exists)
  Widget _buildBankDetailsCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB8E0C0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F5E6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance,
                  color: Color(0xFF0D8F17),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Saved Bank Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7B1010),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _bankDetailRow('Holder', _bankDetail!.holderName),
          _bankDetailRow('Bank', _bankDetail!.bankName),
          _bankDetailRow('A/c No', _bankDetail!.accountNo),
          _bankDetailRow('IFSC', _bankDetail!.ifsc),
          const SizedBox(height: 6),
          Row(
            children: [
              Checkbox(
                value: _bankConfirmed,
                activeColor: const Color(0xFF0D8F17),
                onChanged: (v) => setState(() => _bankConfirmed = v ?? false),
              ),
              const Expanded(
                child: Text(
                  'Use these bank details for withdrawal',
                  style: TextStyle(fontSize: 13, color: Color(0xFF5F5F5F)),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _holderCtl.text = _bankDetail!.holderName;
                      _bankNameCtl.text = _bankDetail!.bankName;
                      _accountNoCtl.text = _bankDetail!.accountNo;
                      _ifscCtl.text = _bankDetail!.ifsc;
                      _bankDetail = null;
                      _bankConfirmed = false;
                    });
                  },
                  icon: const Icon(Icons.edit, color: Color(0xFF0D8F17), size: 18),
                  label: const Text(
                    'Edit',
                    style: TextStyle(color: Color(0xFF0D8F17)),
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: _deleteBankDetails,
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                  label: const Text('Remove', style: TextStyle(color: Colors.red)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bankDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A8A8A)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3A3A3A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    Widget pageScaffold({required Widget body}) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back,
              color: Color(0xFF7B1010),
              size: 28,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Withdraw',
            style: TextStyle(
              color: Color(0xFF7B1010),
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        body: body,
      );
    }

    if (_noInternet) {
      return pageScaffold(
        body: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 88),
            Icon(Icons.wifi_off_rounded, size: 46, color: Colors.grey.shade500),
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
                onPressed: _loadAllData,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isLoading) {
  return pageScaffold(
    body: const Center(
      child: CircularProgressIndicator(color: Colors.deepOrange),
    ),
  );
}

    return pageScaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Minimum withdrawal notice
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0DE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2A04C), width: 1.2),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFFE28B14), size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Minimum withdrawal amount is ₹500',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF7A4F17),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Withdraw Open/Close time - compact
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C0909),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(Icons.access_time, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.white.withOpacity(0.45),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Withdraw Open Time: $_openTimeStr',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Withdraw Close Time: $_closeTimeStr',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Wallet balance - compact
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFB8E0C0), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      color: Color(0xFF1792F2),
                      size: 36,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '₹ ${_currentBalance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 28,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0B8F17),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Current Balance',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF0B8F17),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Please fill bank details notice - compact
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF16981C),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      child: const Icon(
                        Icons.account_balance_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.white.withOpacity(0.45),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'PLZZ FILL YOUR BANK ACCOUNT DETAILS\nFOR FAST WITHDRAWAL.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _nameCtl,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(fontSize: 18, color: Color(0xFF555555)),
                decoration: InputDecoration(
                  hintText: 'Enter Your Name',
                  hintStyle: const TextStyle(
                    color: Color(0xFF707070),
                    fontSize: 18,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 74,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6F5E6),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(28),
                        bottomLeft: Radius.circular(28),
                      ),
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Color(0xFF0B8F17),
                      size: 30,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE3E3E3), width: 1.2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE3E3E3), width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFF0B8F17), width: 1.2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _amountCtl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18, color: Color(0xFF555555)),
                decoration: InputDecoration(
                  hintText: 'Enter Amount',
                  hintStyle: const TextStyle(
                    color: Color(0xFF707070),
                    fontSize: 18,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 74,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6F5E6),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(28),
                        bottomLeft: Radius.circular(28),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_upward,
                      color: Color(0xFF0B8F17),
                      size: 30,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE3E3E3), width: 1.2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE3E3E3), width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFF0B8F17), width: 1.2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              _buildPaymentTile(
                title: 'Google Pay',
                subtitle: 'Withdraw to Google Pay',
                method: 'Google Pay',
                brandWidget: Image.asset(
                  'assets/google_pay.jpeg',
                  width: 60,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
              _buildPaymentTile(
                title: 'PhonePe',
                subtitle: 'Withdraw to PhonePe',
                method: 'PhonePe',
                brandWidget: Image.asset(
                  'assets/phonepe.png',
                  width: 60,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
              _buildPaymentTile(
                title: 'Paytm',
                subtitle: 'Withdraw to Paytm',
                method: 'Paytm',
                brandWidget: Image.asset(
                  'assets/paytm.png',
                  width: 60,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
              _buildPaymentTile(
                title: 'Bank Account',
                subtitle: 'Withdraw directly to\nyour bank account',
                method: 'Bank Account',
                brandWidget: Image.asset(
                  'assets/bank.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                ),
              ),

              // Non-bank UPI payment detail entry (Google Pay / PhonePe / Paytm)
              if (_selectedMethod != null &&
                  _selectedMethod != 'Bank Account') ...[
                TextFormField(
                  controller: _paymentDetailCtl,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(fontSize: 16, color: Color(0xFF555555)),
                  decoration: _fieldDecoration(
                    hintText: _selectedMethod == 'Google Pay'
                        ? 'Enter Google Pay Number'
                        : _selectedMethod == 'PhonePe'
                            ? 'Enter PhonePe Number'
                            : 'Enter Paytm Number',
                    icon: Icons.payment,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 14),
              ],

              // Bank account details - form or saved card
              if (_selectedMethod == 'Bank Account') ...[
                _bankDetail == null
                    ? _buildBankDetailsForm()
                    : _buildBankDetailsCard(),
              ],

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submitWithdraw,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B8F17),
                    disabledBackgroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'SUBMIT',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}