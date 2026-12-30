import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/custom_dialog.dart';
import '../widgets/custom_dropdown_search.dart';
import '../../utils/api_config.dart';

class DonationForm extends StatefulWidget {
  final Map<String, dynamic> memberData;
  final VoidCallback onDonationSuccess;

  const DonationForm({
    super.key,
    required this.memberData,
    required this.onDonationSuccess,
  });

  @override
  State<DonationForm> createState() => _DonationFormState();
}

class _DonationFormState extends State<DonationForm> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _amountController = TextEditingController();
  final _otherPurposeController = TextEditingController();
  final _receiverController = TextEditingController();
  final _refNoController = TextEditingController();
  final _chequeNoController = TextEditingController();
  final _chequeAmountController = TextEditingController();
  final _upiIdController = TextEditingController();
  final _cashReceiptNoController = TextEditingController();
  final _senderNameController = TextEditingController();
  final _otherBankController = TextEditingController();

  // Focus Nodes
  final _amountFocus = FocusNode();
  final _bankFocus = FocusNode();
  final _otherBankFocus = FocusNode();
  final _upiIdFocus = FocusNode();
  final _refNoFocus = FocusNode();
  final _chequeNoFocus = FocusNode();
  final _chequeAmountFocus = FocusNode();
  final _cashReceiptNoFocus = FocusNode();
  final _receiverFocus = FocusNode();
  final _senderNameFocus = FocusNode();

  // State
  String _selectedPurpose = 'General Fund';
  String? _paymentMethod;
  String? _bankTransferType;
  DateTime _bankTransferDate = DateTime.now();
  String? _selectedBank;
  bool _showOtherBank = false;
  PlatformFile? _receiptImage;
  bool _isConfirmed = false;
  bool _isLoading = false;
  bool _autoValidate = false;

  // Receiver Info State
  String _receiverType = 'Manager';
  List<dynamic> _coordinatorsList = [];
  List<dynamic> _managersList = [];
  bool _isLoadingReceivers = false;

  bool get _isAccountReceiverMethod =>
      _paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque';

  bool get _isTa => Localizations.localeOf(context).languageCode == 'ta';
  String _t(String en, String ta) => _isTa ? ta : en;

  static const List<String> _purposes = [
    'General Fund',
    'Temple Renovation',
    'Education Support',
    'Annadhanam',
    'Medical Aid',
    'Other',
  ];

  static const List<String> _banks = [
    'State Bank of India',
    'HDFC Bank',
    'ICICI Bank',
    'Axis Bank',
    'Indian Bank',
    'Canara Bank',
    'Bank of Baroda',
    'Kotak Mahindra Bank',
    'Karur Vysya Bank',
    'Tamilnad Mercantile Bank',
    'City Union Bank',
    'Union Bank of India',
    'Punjab National Bank',
    'IndusInd Bank',
    'Federal Bank',
    'IDBI Bank',
    'Indian Overseas Bank',
    'Other Bank',
  ];

  @override
  void initState() {
    super.initState();
    _senderNameController.text = (widget.memberData['Name'] ?? '').toString().trim();
    _fetchReceivers();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _otherPurposeController.dispose();
    _receiverController.dispose();
    _refNoController.dispose();
    _chequeNoController.dispose();
    _chequeAmountController.dispose();
    _upiIdController.dispose();
    _cashReceiptNoController.dispose();
    _senderNameController.dispose();
    _otherBankController.dispose();
    _amountFocus.dispose();
    _bankFocus.dispose();
    _otherBankFocus.dispose();
    _upiIdFocus.dispose();
    _refNoFocus.dispose();
    _chequeNoFocus.dispose();
    _chequeAmountFocus.dispose();
    _cashReceiptNoFocus.dispose();
    _receiverFocus.dispose();
    _senderNameFocus.dispose();
    super.dispose();
  }

  Future<void> _fetchReceivers() async {
    setState(() => _isLoadingReceivers = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserName = (prefs.getString('userName') ?? '').trim();
      final results = await Future.wait([
        http.get(Uri.parse('${ApiConfig.members}?role_filter=manager&limit=200')),
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/coordinators?limit=1000')),
      ]);
      if (results[0].statusCode == 200) {
        final data = jsonDecode(results[0].body);
        if (data['data'] != null) _managersList = List<dynamic>.from(data['data']);
      }
      if (results[1].statusCode == 200) {
        final data = jsonDecode(results[1].body);
        if (data['data'] != null) _coordinatorsList = List<dynamic>.from(data['data']);
      }
      if (mounted && _receiverType == 'Manager' && _receiverController.text.isEmpty) {
        final managerNames = _managersList
            .map((m) => m['Name']?.toString().trim() ?? '')
            .where((n) => n.isNotEmpty)
            .toSet()
            .toList();
        if (currentUserName.isNotEmpty && managerNames.contains(currentUserName)) {
          _receiverController.text = currentUserName;
        } else if (managerNames.length == 1) {
          _receiverController.text = managerNames.first;
        }
      }
    } catch (e) {
      debugPrint('Error fetching receivers: $e');
    } finally {
      if (mounted) setState(() => _isLoadingReceivers = false);
    }
  }

  List<String> _getVillageCoordinatorNames() {
    final memberVillage = (widget.memberData['Village'] ?? widget.memberData['village'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (memberVillage.isEmpty) return [];
    return _coordinatorsList
        .where((c) {
          final assigned = (c['VillageNames'] ?? c['villagenames'] ?? '').toString().trim();
          if (assigned.isNotEmpty) {
            final villages = assigned
                .split(',')
                .map((v) => v.trim().toLowerCase())
                .where((v) => v.isNotEmpty);
            return villages.contains(memberVillage);
          }
          final fallbackVillage = (c['Village'] ?? c['village'] ?? '').toString().trim().toLowerCase();
          return fallbackVillage == memberVillage;
        })
        .map((c) => (c['Name'] ?? c['name'] ?? '').toString().trim())
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();
  }

  void _onReceiverTypeChanged(String? type) async {
    if (type == null) return;
    setState(() {
      _receiverType = type;
      _receiverController.clear();
    });
    if (type == 'Poondurai Kaadaikulam') {
      setState(() => _receiverController.text = 'Poondurai Kaadaikulam');
    } else if (type == 'Poondurai Kaadaikulam Office') {
      setState(() => _receiverController.text = 'Poondurai Kaadaikulam Office');
    } else if (type == 'Village Account') {
      final village = (widget.memberData['Village'] ?? '').toString().trim();
      setState(() {
        _receiverController.text = village.isNotEmpty ? 'Village Account - $village' : 'Village Account';
      });
    } else if (type == 'Coordinator') {
      final coordNames = _getVillageCoordinatorNames();
      if (coordNames.length == 1) {
        setState(() => _receiverController.text = coordNames.first);
      }
    } else if (type == 'Manager') {
      final prefs = await SharedPreferences.getInstance();
      final currentUserName = (prefs.getString('userName') ?? '').trim();
      final managerNames = _managersList
          .map((m) => m['Name']?.toString().trim() ?? '')
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
      if (!mounted) return;
      setState(() {
        if (currentUserName.isNotEmpty && managerNames.contains(currentUserName)) {
          _receiverController.text = currentUserName;
        } else if (managerNames.length == 1) {
          _receiverController.text = managerNames.first;
        }
      });
    }
  }

  void _handlePaymentMethodChange(String method) {
    if (_paymentMethod == method) return;
    final bool willBeAccountMethod = method == 'Bank' || method == 'UPI' || method == 'Cheque';
    setState(() {
      _paymentMethod = method;
      _bankTransferType = null;
      _bankTransferDate = DateTime.now();
      if (_senderNameController.text.trim().isEmpty) {
        _senderNameController.text = (widget.memberData['Name'] ?? '').toString().trim();
      }
      _refNoController.clear();
      _chequeNoController.clear();
      _chequeAmountController.clear();
      _upiIdController.clear();
      _cashReceiptNoController.clear();
      _otherBankController.clear();
      _selectedBank = null;
      _showOtherBank = false;
      _receiptImage = null;
      if (willBeAccountMethod) {
        _receiverType = 'Poondurai Kaadaikulam';
        _receiverController.text = 'Poondurai Kaadaikulam';
      } else {
        _receiverType = 'Poondurai Kaadaikulam Office';
        _receiverController.text = 'Poondurai Kaadaikulam Office';
      }
    });
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      final ext = (file.extension ?? '').toLowerCase();
      if (!['pdf', 'jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Invalid File Type',
            message: 'Only PDF, JPG, JPEG, PNG, and WEBP files are allowed.',
            type: DialogType.warning,
          );
        }
        return;
      }
      setState(() => _receiptImage = file);
    }
  }

  Future<void> _submitDonation() async {
    if (_isLoading) return;
    if (_isAccountReceiverMethod && _receiverType == 'Poondurai Kaadaikulam' && _receiverController.text.trim().isEmpty) {
      _receiverController.text = 'Poondurai Kaadaikulam';
    } else if (!_isAccountReceiverMethod && _receiverType == 'Poondurai Kaadaikulam Office' && _receiverController.text.trim().isEmpty) {
      _receiverController.text = 'Poondurai Kaadaikulam Office';
    }

    setState(() {
      _isLoading = true;
      _autoValidate = true;
    });

    if (!_formKey.currentState!.validate()) {
      setState(() => _isLoading = false);
      return;
    }

    if (_paymentMethod == null || _paymentMethod!.isEmpty) {
      showStatusDialog(context, title: 'Payment Method Required', message: 'Please select a payment method.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    if ((_paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque') && _receiptImage == null) {
      showStatusDialog(context, title: 'Receipt Required', message: 'Please upload payment proof for $_paymentMethod donations.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    if (!_isConfirmed) {
      showStatusDialog(context, title: 'Confirmation Required', message: 'Please confirm the details before submitting.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.submitDonation));
      final userIdVal = widget.memberData['Id'] ?? widget.memberData['id'] ?? prefs.getInt('userId');
      if (userIdVal != null) request.fields['user_id'] = userIdVal.toString();
      request.fields['member_id'] = (widget.memberData['Familymembershipid'] ?? '').toString();
      request.fields['amount'] = _amountController.text.trim();
      final purposeVal = _selectedPurpose == 'Other'
          ? (_otherPurposeController.text.trim().isNotEmpty ? _otherPurposeController.text.trim() : 'Other')
          : _selectedPurpose;
      request.fields['purpose'] = purposeVal;
      request.fields['payment_method'] = _paymentMethod!;
      request.fields['received_by'] = _receiverController.text.trim();
      request.fields['payment_date'] = DateFormat('yyyy-MM-dd').format(DateTime.now());
      request.fields['creator_role'] = prefs.getInt('userRole')?.toString() ?? '3';

      if (_paymentMethod == 'Bank' || _paymentMethod == 'Cheque') {
        request.fields['bank_name'] = _selectedBank == 'Other Bank' ? _otherBankController.text.trim() : (_selectedBank ?? '');
      }
      if (_paymentMethod == 'Bank') {
        final td = DateFormat('yyyy-MM-dd').format(_bankTransferDate);
        request.fields['transaction_id'] = _refNoController.text.trim();
        request.fields['transfer_type'] = _bankTransferType ?? '';
        request.fields['transfer_date'] = td;
        request.fields['sender_name'] = _senderNameController.text.trim();
        request.fields['payment_date'] = td;
      } else if (_paymentMethod == 'Cheque') {
        request.fields['check_no'] = _chequeNoController.text.trim();
      } else if (_paymentMethod == 'UPI') {
        request.fields['upi_id'] = _upiIdController.text.trim();
      } else if (_paymentMethod == 'Cash') {
        request.fields['receipt_number'] = _cashReceiptNoController.text.trim();
      }

      if (_receiptImage != null) {
        if (_receiptImage!.bytes != null) {
          request.files.add(http.MultipartFile.fromBytes('receipt_image', _receiptImage!.bytes!, filename: _receiptImage!.name));
        } else if (!kIsWeb && _receiptImage!.path != null) {
          request.files.add(await http.MultipartFile.fromPath('receipt_image', _receiptImage!.path!));
        }
      }

      final streamedRes = await request.send();
      final res = await http.Response.fromStream(streamedRes);
      if (!mounted) return;
      if (res.statusCode == 200) {
        Navigator.pop(context);
        showStatusDialog(
          context,
          title: _t('Donation Submitted', 'நன்கொடை சமர்ப்பிக்கப்பட்டது'),
          message: _t(
            'Your donation request has been sent to the Manager for approval.',
            'உங்கள் நன்கொடை கோரிக்கை மேலாளர் ஒப்புதலுக்கு அனுப்பப்பட்டுள்ளது.',
          ),
          type: DialogType.success,
        );
        widget.onDonationSuccess();
      } else {
        String errMsg = 'Failed to submit donation (${res.statusCode})';
        try {
          final body = jsonDecode(res.body);
          if (body is Map && body['detail'] != null) errMsg = body['detail'].toString();
        } catch (_) {}
        showStatusDialog(context, title: 'Error', message: errMsg, type: DialogType.error);
      }
    } catch (e) {
      if (mounted) {
        showStatusDialog(context, title: 'Connection Error', message: 'Unable to submit donation: $e', type: DialogType.error);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildFieldLabel(String label) {
    final hasStar = label.contains('*');
    final baseLabel = label.replaceAll('*', '').trim();
    if (!hasStar) {
      return Text(baseLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)));
    }
    return Text.rich(
      TextSpan(
        text: '$baseLabel ',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        children: const [TextSpan(text: '*', style: TextStyle(color: Colors.red))],
      ),
    );
  }

  Widget _buildCard({required String title, required IconData icon, required Widget child, bool isMobile = false}) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF5D1712)),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              const Icon(Icons.volunteer_activism_outlined, color: Color(0xFF5D1712)),
              const SizedBox(width: 10),
              Text(
                _t('Make a Donation', 'நன்கொடை அளிக்கவும்'),
                style: const TextStyle(color: Color(0xFF2D1B18), fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.close, color: Color(0xFF64748B)),
              onPressed: () => Navigator.pop(context),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: const Color(0xFFE2E8F0), height: 1),
          ),
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: _autoValidate ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 12 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  _buildMyInfoCard(isMobile),
                  const SizedBox(height: 14),
                  _buildDonationDetailsCard(isMobile),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _buildMyInfoCard(isMobile)),
                      const SizedBox(width: 16),
                      Expanded(flex: 3, child: _buildDonationDetailsCard(isMobile)),
                    ],
                  ),
                SizedBox(height: isMobile ? 14 : 20),
                _buildPaymentMethodCard(isMobile),
                if (_paymentMethod != null && _paymentMethod!.isNotEmpty) ...[
                  SizedBox(height: isMobile ? 14 : 20),
                  _buildReceiverCard(isMobile),
                ],
                const SizedBox(height: 24),
                Center(
                  child: SizedBox(
                    width: isMobile ? double.infinity : 260,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _submitDonation,
                      icon: _isLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(
                        _isLoading ? _t('Submitting...', 'சமர்ப்பிக்கிறது...') : _t('Submit Donation', 'நன்கொடை சமர்ப்பிக்கவும்'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5D1712),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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

  Widget _buildMyInfoCard(bool isMobile) {
    final m = widget.memberData;
    final addrParts = [
      m['Doornumber'],
      m['Street'],
      m['Village'],
      m['Panchayat'],
      m['Taluk'],
      m['District'],
    ].map((e) => (e ?? '').toString().trim()).where((e) => e.isNotEmpty).join(', ');
    final pincode = (m['Pincode'] ?? '').toString().trim();
    final fullAddr = pincode.isNotEmpty ? '$addrParts - $pincode' : addrParts;

    return _buildCard(
      title: _t('My Info', 'எனது தகவல்'),
      icon: Icons.person_outline,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_t('Name', 'பெயர்')}: ${m['Name'] ?? '-'}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18))),
          const SizedBox(height: 6),
          Text('ID: ${m['Familymembershipid'] ?? '-'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
          if (fullAddr.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: '${_t('Address', 'முகவரி')}: ',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18)),
                children: [
                  TextSpan(
                    text: fullAddr,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDonationDetailsCard(bool isMobile) {
    return _buildCard(
      title: _t('Donation Details', 'நன்கொடை விவரங்கள்'),
      icon: Icons.volunteer_activism_outlined,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Donation Amount (₹) *', 'நன்கொடை தொகை (₹) *')),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            focusNode: _amountFocus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
            decoration: InputDecoration(
              prefixText: '₹ ',
              hintText: _t('Enter any amount you wish to donate', 'நீங்கள் விரும்பும் தொகையை உள்ளிடவும்'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return _t('Amount is required', 'தொகை அவசியம்');
              final amt = double.tryParse(v.trim());
              if (amt == null || amt <= 0) return _t('Enter a valid amount greater than 0', '0-ஐ விட அதிகமான சரியான தொகையை உள்ளிடவும்');
              return null;
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [500, 1000, 2000, 5000].map((preset) {
              return InkWell(
                onTap: () => setState(() => _amountController.text = preset.toString()),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBF7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE6D5C3)),
                  ),
                  child: Text('₹$preset', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5D1712))),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel(_t('Purpose / Remarks', 'நோக்கம் / குறிப்பு')),
          const SizedBox(height: 6),
          CustomDropdownSearch(
            label: '',
            dropdownItems: _purposes,
            value: _selectedPurpose,
            height: 45,
            showSearch: false,
            onChanged: (val) {
              if (val != null) setState(() => _selectedPurpose = val);
            },
          ),
          if (_selectedPurpose == 'Other') ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _otherPurposeController,
              maxLength: 120,
              decoration: InputDecoration(
                counterText: '',
                hintText: _t('Enter donation purpose', 'நன்கொடை நோக்கத்தை உள்ளிடவும்'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 15, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(
                '${_t('Date', 'தேதி')}: ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard(bool isMobile) {
    return _buildCard(
      title: _t('Payment Method', 'கட்டண முறை'),
      icon: Icons.payments_outlined,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                _methodRadio('Bank', Icons.account_balance_outlined),
                _methodRadio('Cheque', Icons.receipt_outlined),
                _methodRadio('UPI', Icons.qr_code_scanner),
                _methodRadio('Cash', Icons.payments_outlined),
              ],
            ),
          ),
          if (_paymentMethod == 'Bank') ...[
            const SizedBox(height: 16),
            _buildBeneficiaryBankDetailsCard(isMobile),
            const SizedBox(height: 14),
            _buildFieldLabel(_t('Choose Bank *', 'வங்கியைத் தேர்ந்தெடுக்கவும் *')),
            const SizedBox(height: 6),
            CustomDropdownSearch(
              label: '',
              hint: _t('Select Bank', 'வங்கியைத் தேர்ந்தெடுக்கவும்'),
              dropdownItems: _banks,
              value: _selectedBank,
              height: 45,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              onChanged: (v) => setState(() {
                _selectedBank = v;
                _showOtherBank = v == 'Other Bank';
              }),
            ),
            if (_showOtherBank) ...[
              const SizedBox(height: 12),
              _buildFieldLabel(_t('Other Bank Name *', 'மற்ற வங்கி பெயர் *')),
              const SizedBox(height: 6),
              TextFormField(
                controller: _otherBankController,
                focusNode: _otherBankFocus,
                decoration: InputDecoration(
                  hintText: 'Enter bank name',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ],
            const SizedBox(height: 12),
            _buildFieldLabel(_t('Transfer Type *', 'பரிமாற்ற வகை *')),
            const SizedBox(height: 6),
            CustomDropdownSearch(
              label: '',
              hint: _t('Select NEFT / RTGS / IMPS', 'NEFT / RTGS / IMPS தேர்ந்தெடுக்கவும்'),
              dropdownItems: const ['NEFT', 'RTGS', 'IMPS'],
              value: _bankTransferType,
              height: 45,
              showSearch: false,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              onChanged: (v) => setState(() => _bankTransferType = v),
            ),
            const SizedBox(height: 12),
            _buildFieldLabel(_t('Transaction ID / UTR Number *', 'பரிவர்த்தனை எண் / UTR *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _refNoController,
              focusNode: _refNoFocus,
              maxLength: 50,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'e.g. UTR123456789',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (!RegExp(r'^[a-zA-Z0-9_\-]+$').hasMatch(v.trim())) return 'Invalid characters';
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildFieldLabel(_t('Sender / Account Holder Name *', 'அனுப்புநர் பெயர் *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _senderNameController,
              focusNode: _senderNameFocus,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Minimum 2 characters required' : null,
            ),
          ] else if (_paymentMethod == 'Cheque') ...[
            const SizedBox(height: 16),
            _buildChequePayableCard(),
            const SizedBox(height: 14),
            _buildFieldLabel(_t('Choose Bank *', 'வங்கியைத் தேர்ந்தெடுக்கவும் *')),
            const SizedBox(height: 6),
            CustomDropdownSearch(
              label: '',
              hint: _t('Select Bank', 'வங்கியைத் தேர்ந்தெடுக்கவும்'),
              dropdownItems: _banks,
              value: _selectedBank,
              height: 45,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              onChanged: (v) => setState(() {
                _selectedBank = v;
                _showOtherBank = v == 'Other Bank';
              }),
            ),
            const SizedBox(height: 12),
            _buildFieldLabel(_t('Cheque Number *', 'காசோலை எண் *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _chequeNoController,
              focusNode: _chequeNoFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            _buildFieldLabel(_t('Cheque Amount (₹) *', 'காசோலை தொகை (₹) *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _chequeAmountController,
              focusNode: _chequeAmountFocus,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                final chq = double.tryParse(v.trim());
                final don = double.tryParse(_amountController.text.trim());
                if (chq == null || chq <= 0) return 'Invalid amount';
                if (don != null && (chq - don).abs() > 0.009) return 'Must match Donation Amount';
                return null;
              },
            ),
          ] else if (_paymentMethod == 'UPI') ...[
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: QrImageView(
                      data: 'upi://pay?pa=KADAIKULANARPANIMANDRAM@iob&pn=Poondurai%20Kaadaikulam%20Narpanimandram&cu=INR',
                      version: QrVersions.auto,
                      size: isMobile ? 170.0 : 200.0,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'UPI ID:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'KADAIKULANARPANIMANDRAM@iob',
                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF5D1712)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18, color: Color(0xFF5D1712)),
                          tooltip: _t('Copy UPI ID', 'UPI ID நகலெடுக்கவும்'),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            Clipboard.setData(const ClipboardData(text: 'KADAIKULANARPANIMANDRAM@iob'));
                            showStatusDialog(
                              context,
                              title: _t('Success', 'வெற்றி'),
                              message: _t('UPI ID copied to clipboard.', 'UPI ID நகலெடுக்கப்பட்டது.'),
                              type: DialogType.success,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Poondurai Kadaikula Makkal Narpani Mandram',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildFieldLabel(_t('UPI Transaction ID *', 'UPI பரிவர்த்தனை எண் *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _upiIdController,
              focusNode: _upiIdFocus,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
          ] else if (_paymentMethod == 'Cash') ...[
            const SizedBox(height: 16),
            _buildFieldLabel(_t('Receipt Number *', 'ரசீது எண் *')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _cashReceiptNoController,
              focusNode: _cashReceiptNoFocus,
              maxLength: 50,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_\-/ ]'))],
              decoration: InputDecoration(
                counterText: '',
                hintText: _t('Enter manual receipt number', 'ரசீது எண்ணை உள்ளிடவும்'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (!RegExp(r'^[a-zA-Z0-9_\-/ ]+$').hasMatch(v.trim())) return 'Invalid characters';
                return null;
              },
            ),
          ],
          if (_paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque') ...[
            const SizedBox(height: 16),
            _buildFieldLabel(_t('Upload Payment Proof *', 'கட்டண ஆதாரத்தை பதிவேற்றவும் *')),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickImage,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Icon(_receiptImage != null ? Icons.check_circle : Icons.cloud_upload_outlined,
                        color: _receiptImage != null ? Colors.green.shade700 : const Color(0xFF5D1712)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _receiptImage != null ? _receiptImage!.name : _t('Tap to upload PDF / JPG / PNG / WEBP', 'PDF / JPG / PNG / WEBP பதிவேற்ற தட்டவும்'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _methodRadio(String value, IconData icon) {
    final bool isSelected = _paymentMethod == value;
    return InkWell(
      onTap: () => _handlePaymentMethodChange(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5D1712).withValues(alpha: 0.06) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? const Color(0xFF5D1712) : const Color(0xFFE2E8F0), width: isSelected ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18, color: isSelected ? const Color(0xFF5D1712) : const Color(0xFF64748B)),
            const SizedBox(width: 6),
            Icon(icon, size: 17, color: isSelected ? const Color(0xFF5D1712) : const Color(0xFF64748B)),
            const SizedBox(width: 6),
            Text(value, style: TextStyle(fontSize: 13.5, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: const Color(0xFF2D1B18))),
          ],
        ),
      ),
    );
  }

  Widget _buildBeneficiaryBankDetailsCard(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 12 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE6D5C3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Beneficiary Bank Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
          SizedBox(height: 6),
          Text('Bank: Indian Overseas Bank (IOB)', style: TextStyle(fontSize: 12.5, color: Color(0xFF2D1B18))),
          Text('Account Name: Poondurai Kadaikula Makkal Narpani Mandram', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18))),
          Text('A/c No.: 231602000022222   |   IFSC: IOBA0002316', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18))),
          Text('UPI ID: kadaikulanarpanimandram@iob', style: TextStyle(fontSize: 12.5, color: Color(0xFF5D1712))),
        ],
      ),
    );
  }

  Widget _buildChequePayableCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE6D5C3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cheque Payable Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
          SizedBox(height: 4),
          Text('Payable To: Poondurai Kadaikula Makkal Narpani Mandram', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18))),
          Text('Bank: Indian Overseas Bank (IOB) • A/c: 231602000022222', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildReceiverCard(bool isMobile) {
    final List<String> receiverTypes = _isAccountReceiverMethod
        ? ['Poondurai Kaadaikulam', 'Village Account']
        : ['Poondurai Kaadaikulam Office', 'Manager', 'Coordinator', 'Other'];
    final String effectiveReceiverType = receiverTypes.contains(_receiverType) ? _receiverType : receiverTypes.first;

    final Widget typeField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(_isAccountReceiverMethod ? _t('Receiver Account *', 'பெறும் கணக்கு *') : _t('Receiver Type *', 'பெறுநர் வகை *')),
        const SizedBox(height: 6),
        CustomDropdownSearch(
          label: '',
          dropdownItems: receiverTypes,
          value: effectiveReceiverType,
          height: 45,
          showSearch: false,
          onChanged: _onReceiverTypeChanged,
        ),
      ],
    );

    Widget detailField;
    if (effectiveReceiverType == 'Poondurai Kaadaikulam' || effectiveReceiverType == 'Poondurai Kaadaikulam Office') {
      detailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(effectiveReceiverType == 'Poondurai Kaadaikulam' ? _t('Selected Account', 'தேர்ந்தெடுக்கப்பட்ட கணக்கு') : _t('Selected Office', 'தேர்ந்தெடுக்கப்பட்ட அலுவலகம்')),
          const SizedBox(height: 6),
          Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE6D5C3)),
            ),
            child: Row(
              children: [
                Icon(effectiveReceiverType == 'Poondurai Kaadaikulam' ? Icons.account_balance : Icons.business_rounded, size: 18, color: const Color(0xFF5D1712)),
                const SizedBox(width: 10),
                Expanded(child: Text(effectiveReceiverType, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18)))),
              ],
            ),
          ),
        ],
      );
    } else if (effectiveReceiverType == 'Village Account') {
      detailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Village Account Name *', 'கிராம கணக்கு பெயர் *')),
          const SizedBox(height: 6),
          TextFormField(
            controller: _receiverController,
            focusNode: _receiverFocus,
            maxLength: 80,
            decoration: InputDecoration(
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Minimum 3 characters required' : null,
          ),
        ],
      );
    } else if (effectiveReceiverType == 'Manager' || effectiveReceiverType == 'Coordinator') {
      final names = effectiveReceiverType == 'Manager'
          ? _managersList
              .map((e) => (e['Name'] ?? e['name'] ?? '').toString().trim())
              .where((n) => n.isNotEmpty)
              .toSet()
              .toList()
          : _getVillageCoordinatorNames();
      detailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Select $effectiveReceiverType *'),
          const SizedBox(height: 6),
          if (_isLoadingReceivers)
            const SizedBox(height: 45, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (effectiveReceiverType == 'Coordinator' && names.isEmpty)
            FormField<String>(
              validator: (_) => _t(
                'No coordinator assigned for your village',
                'உங்கள் கிராமத்திற்கு ஒருங்கிணைப்பாளர் நியமிக்கப்படவில்லை',
              ),
              builder: (state) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: state.hasError ? Colors.red.shade400 : const Color(0xFFFFE082),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 18, color: Colors.orange.shade800),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _t(
                              'No coordinator is assigned for your village. Please choose another receiver type.',
                              'உங்கள் கிராமத்திற்கு ஒருங்கிணைப்பாளர் நியமிக்கப்படவில்லை. வேறு பெறுநர் வகையைத் தேர்ந்தெடுக்கவும்.',
                            ),
                            style: TextStyle(fontSize: 12, color: Colors.orange.shade900, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.hasError) ...[
                    const SizedBox(height: 6),
                    Text(state.errorText!, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
                  ],
                ],
              ),
            )
          else
            CustomDropdownSearch(
              label: '',
              hint: 'Choose $effectiveReceiverType',
              dropdownItems: names,
              value: names.contains(_receiverController.text) ? _receiverController.text : null,
              height: 45,
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              onChanged: (v) {
                if (v != null) setState(() => _receiverController.text = v);
              },
            ),
        ],
      );
    } else {
      detailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Person Received the Money *', 'பணம் பெற்றவர் *')),
          const SizedBox(height: 6),
          TextFormField(
            controller: _receiverController,
            focusNode: _receiverFocus,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Minimum 3 characters required' : null,
          ),
        ],
      );
    }

    return _buildCard(
      title: _t('Receiver Info', 'பெறுநர் தகவல்'),
      icon: Icons.person_add_alt_1_outlined,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            typeField,
            const SizedBox(height: 12),
            detailField,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: typeField),
                const SizedBox(width: 16),
                Expanded(flex: 3, child: detailField),
              ],
            ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => setState(() => _isConfirmed = !_isConfirmed),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _isConfirmed ? Colors.green.withValues(alpha: 0.05) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _isConfirmed ? Colors.green.withValues(alpha: 0.3) : const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: _isConfirmed,
                    onChanged: (v) => setState(() => _isConfirmed = v ?? false),
                    activeColor: Colors.green,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _t('Confirm Details', 'விவரங்களை உறுதிப்படுத்துகிறேன்'),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
