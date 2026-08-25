import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sizer/sizer.dart';
import 'package:guru/dashboard/home/home.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:external_app_launcher/external_app_launcher.dart';

class AddWalletScreen extends StatefulWidget {
  final String mobile;
  const AddWalletScreen({super.key, required this.mobile});

  @override
  State<AddWalletScreen> createState() => _AddWalletScreenState();
}

class _AddWalletScreenState extends State<AddWalletScreen>
    with WidgetsBindingObserver {
  // Config
  static const _base = 'https://gurujionline.shop';
  final _balanceUrl = Uri.parse('$_base/add_wallet_api.php');
  final _depositUrl = Uri.parse('$_base/deposit_request_api.php');
  final _detailsUrl = Uri.parse('$_base/get_payment_details_api.php');

  // State
  int selectedAmount = 500;
  double currentBalance = 0.0;
  final TextEditingController _amountController = TextEditingController();
  bool _busy = false;
  bool _isAmountLocked = false; //
  bool _isLoading = true;

  // 'upi' or 'bank'
  String _paymentMode = 'upi';

  File? _paymentScreenshot;
  final ImagePicker _picker = ImagePicker();
  Map<String, dynamic> _paySettings = {}; // ✅ Change to dynamic

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _amountController.text = selectedAmount.toString();
    _loadAllData();
  }

  // ✅ NEW: Parallel API calls for instant loading
  Future<void> _loadAllData() async {
    if (mounted) {
      setState(() {
        _isLoading = true; // ✅ Start loading
      });
    }

    try {
      // ✅ PARALLEL API CALLS
      final responses = await Future.wait([
        http
            .post(
              _balanceUrl,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'mobile': widget.mobile}),
            )
            .timeout(const Duration(seconds: 5)),
        http.get(_detailsUrl).timeout(const Duration(seconds: 5)),
      ]);

      // Parse balance response
      final balanceResp = responses[0];
      if (balanceResp.statusCode == 200) {
        final balanceData = jsonDecode(balanceResp.body);
        if (balanceData['success'] == true) {
          currentBalance = (balanceData['data']['balance'] as num).toDouble();
        }
      }

      // Parse payment settings response
      final settingsResp = responses[1];
      if (settingsResp.statusCode == 200) {
        final settingsJson = jsonDecode(settingsResp.body);
        if (settingsJson['success'] == true) {
          _paySettings = Map<String, dynamic>.from(settingsJson['data']);
        }
      }
    } catch (_) {
      // Silent fail with default values
    } finally {
      // ✅ Always stop loading after APIs complete
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _amountController.dispose();
    super.dispose();
  }

  // // --- 1. Fetching ---
  // Future<void> _fetchBalance() async {
  //   try {
  //     final resp = await http.post(
  //       _balanceUrl,
  //       headers: {'Content-Type': 'application/json'},
  //       body: jsonEncode({'mobile': widget.mobile}),
  //     );
  //     final data = jsonDecode(resp.body);
  //     if (resp.statusCode == 200 && data['success'] == true) {
  //       setState(() =>
  //           currentBalance = (data['data']['balance'] as num).toDouble());
  //     }
  //   } catch (_) {}
  // }

  // Future<void> _fetchPaymentSettings() async {
  //   try {
  //     final resp = await http.get(_detailsUrl);
  //     if (resp.statusCode == 200) {
  //       final json = jsonDecode(resp.body);
  //       if (json['success'] == true) {
  //         setState(() {
  //           _paySettings = Map<String, String>.from(json['data']);
  //         });
  //       }
  //     }
  //   } catch (_) {}
  // }

  // --- 2. Helper: Masking String ---
  String _maskString(String? input) {
    if (input == null || input.length < 4) return '****';
    return '*' * (input.length - 4) + input.substring(input.length - 4);
  }

  // --- 3. PROPER App Launch with Install Check ---
  Future<void> _handleAppLaunch(String appName, String packageName) async {
    try {
      // First, check if app is installed
      bool isInstalled = await LaunchApp.isAppInstalled(
        androidPackageName: packageName,
      );

      if (isInstalled) {
        // App is installed - Open it
        await LaunchApp.openApp(
          androidPackageName: packageName,
          openStore: false, // Don't open store if fails
        );
      } else {
        // App not installed - Open Play Store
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

  // --- VALIDATION: Check amount before opening app selection ---
  void _validateAndShowAppSelection() {
    final amt = double.tryParse(_amountController.text.trim());
    if (amt == null || amt <= 0) {
      _toast('Please enter amount first');
      return;
    }
    // Lock the amount after validation
    setState(() {
      _isAmountLocked = true;
    });
    // Amount is valid, show app selection modal
    _showUpiAppSelectionModal();
  }

  void _showUpiAppSelectionModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: ListView(
                controller: controller,
                children: [
                  Text(
                    'Select App',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Main UPI Apps
                  _buildAppTile(
                    'Google Pay',
                    'com.google.android.apps.nbu.paisa.user',
                    Colors.blue,
                  ),
                  _buildAppTile('PhonePe', 'com.phonepe.app', Colors.purple),
                  _buildAppTile('Paytm', 'net.one97.paytm', Colors.blueAccent),
                  _buildAppTile('BHIM', 'in.org.npci.upiapp', Colors.green),
                  _buildAppTile(
                    'Amazon Pay',
                    'in.amazon.mShop.android.shopping',
                    Colors.amber,
                  ),

                  const Divider(height: 30),
                  Text(
                    'Bank Apps',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Bank Apps
                  _buildAppTile(
                    'ICICI Bank',
                    'com.csam.icici.bank.imobile',
                    Colors.orange,
                  ),
                  _buildAppTile(
                    'HDFC Bank',
                    'com.snapwork.hdfc',
                    Colors.blue[900]!,
                  ),
                  _buildAppTile(
                    'SBI Bank',
                    'com.sbi.lotusintouch',
                    Colors.blue,
                  ),
                  _buildAppTile(
                    'Kotak Bank',
                    'com.msf.kbank.mobile',
                    Colors.red[900]!,
                  ),
                  _buildAppTile(
                    'Axis Bank',
                    'com.axis.mobile',
                    Colors.redAccent,
                  ),
                  _buildAppTile(
                    'IDBI Bank',
                    'com.idbibank.mobile',
                    Colors.green[800]!,
                  ),
                  _buildAppTile(
                    'Bank of India',
                    'com.boi.mobile',
                    Colors.orangeAccent,
                  ),
                  _buildAppTile(
                    'Punjab National Bank',
                    'com.pnb.mbanking',
                    Colors.red,
                  ),

                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAppTile(String name, String packageName, Color iconColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(Icons.account_balance_wallet, color: iconColor, size: 28),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: Colors.grey,
        ),
        onTap: () {
          Navigator.pop(context); // close modal
          _handleAppLaunch(name, packageName);
        },
      ),
    );
  }

  // --- 4. Submission Logic with VALIDATION ---
  Future<void> _submitRequest() async {
    // Validate Amount
    final amt = double.tryParse(_amountController.text.trim());
    if (amt == null || amt <= 0) {
      _toast('Please enter valid amount');
      return;
    }

    // Validate Screenshot
    if (_paymentScreenshot == null) {
      _toast('Please upload payment screenshot');
      return;
    }

    setState(() => _busy = true);
    try {
      final req =
          http.MultipartRequest('POST', _depositUrl)
            ..fields['mobile'] = widget.mobile
            ..fields['amount'] = amt.toString()
            ..fields['payment_method'] = _paymentMode
            ..files.add(
              await http.MultipartFile.fromPath(
                'screenshot',
                _paymentScreenshot!.path,
              ),
            );

      final resp = await req.send();
      final body = await resp.stream.bytesToString();
      final data = jsonDecode(body);

      if (resp.statusCode == 200 && data['success'] == true) {
        // Success Popup + Redirect
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (ctx) => const AlertDialog(
                title: Text('Success!', style: TextStyle(color: Colors.green)),
                content: Text('Request submitted successfully.'),
              ),
        );
        // Auto Redirect after 2 sec
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pop(); // Close the dialog first
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => HomeScreen(mobile: widget.mobile),
              ), // Replace with your actual HomePage
            );
          }
        });
      } else {
        _toast(data['message'] ?? 'Failed');
      }
    } catch (e) {
      _toast('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _pickImage() async {
    final f = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40, // ✅ Reduce from 80 to 40 for faster upload
      maxWidth: 800, // ✅ Limit width
      maxHeight: 800, // ✅ Limit height
    );
    if (f != null) setState(() => _paymentScreenshot = File(f.path));
  }

  // --- 5. Build UI ---
  @override
  Widget build(BuildContext context) {
    final upiId = _paySettings['admin_upi_id'] ?? '';
    final upiNum = _paySettings['admin_upi_number'] ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Add Wallet'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body:
          (_isLoading || _busy)
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Balance Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.account_balance_wallet,
                              color: Colors.blue,
                              size: 28.sp,
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '₹${currentBalance.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 24.sp,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF5B0502),
                                  ),
                                ),
                                const Text('Wallet Balance'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // UPI DETAILS (Masked)
                    // Only show if at least one UPI method is available
                    if (upiId.isNotEmpty || upiNum.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange[100]!),
                        ),
                        child: Column(
                          children: [
                            if (upiId.isNotEmpty) ...[
                              _buildCopyRow(
                                'UPI ID',
                                _maskString(upiId),
                                upiId,
                              ),
                              if (upiNum.isNotEmpty) const Divider(),
                            ],
                            if (upiNum.isNotEmpty)
                              _buildCopyRow(
                                'UPI NUMBER',
                                _maskString('+91$upiNum'),
                                '+91$upiNum',
                              ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),
                    // Show message if no UPI available
                    if (upiId.isEmpty && upiNum.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.red[700]),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'UPI payment is currently unavailable. Please use Bank Transfer.',
                                style: TextStyle(
                                  color: Colors.red[700],
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Amount Input
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      enabled: !_isAmountLocked, // Add this line
                      style: TextStyle(
                        color:
                            _isAmountLocked
                                ? Colors.grey
                                : Colors.black, // Add this line
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter Amount',
                        prefixIcon: const Icon(
                          Icons.currency_rupee,
                          color: Colors.deepOrange,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: _isAmountLocked, // Add this line
                        fillColor:
                            _isAmountLocked
                                ? Colors.grey[200]
                                : null, // Add this line
                      ),
                    ),

                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      children:
                          [500, 1000, 2000, 5000].map((amt) {
                            final sel = selectedAmount == amt;
                            return ChoiceChip(
                              label: Text(
                                '₹$amt',
                                style: TextStyle(
                                  color: sel ? Colors.white : Colors.black,
                                ),
                              ),
                              selected: sel,
                              selectedColor: Colors.deepOrange,
                              disabledColor: Colors.grey[300], // Add this line
                              onSelected:
                                  _isAmountLocked
                                      ? null
                                      : (_) => setState(() {
                                        // Change this line
                                        selectedAmount = amt;
                                        _amountController.text = amt.toString();
                                      }),
                            );
                          }).toList(),
                    ),

                    const SizedBox(height: 20),

                    // PAYMENT SELECTION
                    const Text(
                      'Select Payment Method',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 1. UPI Button
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color:
                              _paymentMode == 'upi'
                                  ? Colors.deepOrange
                                  : Colors.grey[300]!,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        color:
                            _paymentMode == 'upi'
                                ? Colors.deepOrange.withValues(alpha: 0.05)
                                : null,
                      ),
                      child: RadioListTile<String>(
                        value: 'upi',
                        groupValue: _paymentMode,
                        onChanged: (v) => setState(() => _paymentMode = v!),
                        title: const Text('UPI Apps (GPay, PhonePe, etc.)'),
                        secondary: const Icon(
                          Icons.mobile_friendly,
                          color: Colors.deepOrange,
                        ),
                        activeColor: Colors.deepOrange,
                        enabled: upiId.isNotEmpty || upiNum.isNotEmpty,
                      ),
                    ),

                    // If UPI Selected -> Show "Select App" Button with VALIDATION
                    if (_paymentMode == 'upi')
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              _validateAndShowAppSelection, // CHANGED: Added validation
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[700],
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Select UPI App to Pay',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                    // 2. Bank Transfer
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color:
                              _paymentMode == 'bank'
                                  ? Colors.deepOrange
                                  : Colors.grey[300]!,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        color:
                            _paymentMode == 'bank'
                                ? Colors.deepOrange.withValues(alpha: 0.05)
                                : null,
                      ),
                      child: RadioListTile<String>(
                        value: 'bank',
                        groupValue: _paymentMode,
                        onChanged: (v) => setState(() => _paymentMode = v!),
                        title: const Text('Bank Transfer'),
                        secondary: const Icon(
                          Icons.account_balance,
                          color: Colors.deepOrange,
                        ),
                        activeColor: Colors.deepOrange,
                      ),
                    ),

                    if (_paymentMode == 'bank') _buildBankInfo(),

                    const SizedBox(height: 20),

                    // SCREENSHOT & SUBMIT
                    const Text(
                      'Upload Payment Screenshot',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child:
                            _paymentScreenshot == null
                                ? const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.camera_alt),
                                    Text('Tap to Upload'),
                                  ],
                                )
                                : ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    _paymentScreenshot!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _submitRequest,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        'Submit Deposit Request',
                        style: TextStyle(fontSize: 16.sp, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  Widget _buildCopyRow(String label, String displayValue, String copyValue) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '$label:  $displayValue',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        ElevatedButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: copyValue));
            _toast('Copied!');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: const Text(
            'COPY',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildBankInfo() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        border: Border.all(color: Colors.orange[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCopyRow(
            'Bank',
            _paySettings['bank_name'] ?? '-',
            _paySettings['bank_name'] ?? '',
          ),
          _buildCopyRow(
            'A/C No',
            _paySettings['bank_account'] ?? '-',
            _paySettings['bank_account'] ?? '',
          ),
          _buildCopyRow(
            'IFSC',
            _paySettings['bank_ifsc'] ?? '-',
            _paySettings['bank_ifsc'] ?? '',
          ),
          _buildCopyRow(
            'Holder',
            _paySettings['bank_holder'] ?? '-',
            _paySettings['bank_holder'] ?? '',
          ),
        ],
      ),
    );
  }
}
