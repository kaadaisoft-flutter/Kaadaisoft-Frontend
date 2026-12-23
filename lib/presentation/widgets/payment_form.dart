import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import 'custom_dialog.dart';
import '../../utils/bank_list.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'custom_dropdown_search.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
class PaymentForm extends StatefulWidget {
  final Map<String, dynamic> memberData;
  final VoidCallback onPaymentSuccess;
  final int? initialYear;
  final int? initialEventId;

  const PaymentForm({
    super.key,
    required this.memberData,
    required this.onPaymentSuccess,
    this.initialYear,
    this.initialEventId,
  });

  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  final _formKey = GlobalKey<FormState>();

  bool get _isTa => Localizations.localeOf(context).languageCode == 'ta';
  AppLocalizations? get _loc => AppLocalizations.of(context);
  String _t(String en, String ta) => _isTa ? ta : en;
  
  // Controllers
  final _amountController = TextEditingController();
  final _receiverController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _refNoController = TextEditingController();
  final _chequeNoController = TextEditingController();
  final _chequeAmountController = TextEditingController();
  final _upiIdController = TextEditingController();
  final _cashReceiptNoController = TextEditingController();
  final _senderNameController = TextEditingController();

  // Focus Nodes
  final _eventFocus = FocusNode();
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
  List<int> _years = [];
  List<dynamic> _events = [];
  int? _selectedYear;
  int? _selectedEventId;
  String? _paymentMethod;
  String? _bankTransferType;
  DateTime _bankTransferDate = DateTime.now();
  bool _isConfirmed = false;
  bool _isLoading = false;
  bool _isSummaryLoading = false;
  bool _autoValidate = false;
  String? _selectedBank;
  bool _showOtherBank = false;
  final _otherBankController = TextEditingController();

  // Summary Data
  int _totalAmount = 0;
  int _alreadyPaid = 0;
  int _balance = 0; // The fixed balance from backend
  int _displayedBalance = 0; // Dynamic balance shown in UI
  bool _hasPendingPayment = false;
  int _pendingAmount = 0;
  int _remainingPayable = 0;

  int get _maxPayable => _hasPendingPayment ? _remainingPayable : _balance;

  // Receipt image
  PlatformFile? _receiptImage;

  // Receiver Info State
  String _receiverType = 'Manager';
  bool get _isAccountReceiverMethod =>
      _paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque';
  List<dynamic> _coordinatorsList = [];
  List<dynamic> _managersList = [];
  bool _isLoadingCoordinators = false;

  @override
  void initState() {
    super.initState();
    _senderNameController.text = (widget.memberData['Name'] ?? '').toString().trim();
    _amountController.addListener(_updateDisplayedBalance);
    _amountFocus.addListener(() {
      if (_amountFocus.hasFocus && _amountController.text == '0') {
        _amountController.clear();
      }
    });
    _fetchYears();
    _fetchReceivers();
  }

  void _updateDisplayedBalance() {
    if (_displayedBalance != _balance) {
      setState(() => _displayedBalance = _balance);
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_updateDisplayedBalance);
    _amountController.dispose();
    _receiverController.dispose();
    _bankNameController.dispose();
    _refNoController.dispose();
    _chequeNoController.dispose();
    _chequeAmountController.dispose();
    _upiIdController.dispose();
    _cashReceiptNoController.dispose();
    _otherBankController.dispose();
    _senderNameController.dispose();
    _eventFocus.dispose();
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

  Future<void> _pickImage() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );

      if (result != null) {
        final file = result.files.first;
        final ext = (file.extension ?? (file.name.contains('.') ? file.name.split('.').last : '')).toLowerCase().trim();
        if (!['pdf', 'jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
          if (mounted) {
            showStatusDialog(
              context,
              title: 'Invalid File Format',
              message: 'Unsupported file format "${file.name}". Only PDF, JPG, JPEG, PNG, and WEBP files are allowed.',
              type: DialogType.error,
            );
          }
          return;
        }
        setState(() {
          _receiptImage = file;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _fetchReceivers() async {
    setState(() => _isLoadingCoordinators = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserName = (prefs.getString('userName') ?? '').trim();

      final results = await Future.wait([
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/managers')),
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/coordinators')),
      ]);

      final mgrResponse = results[0];
      if (mgrResponse.statusCode == 200) {
        final mgrData = jsonDecode(mgrResponse.body);
        if (mgrData['data'] != null) {
          _managersList = List<dynamic>.from(mgrData['data']);
        }
      }

      final coordResponse = results[1];
      if (coordResponse.statusCode == 200) {
        final data = jsonDecode(coordResponse.body);
        if (data['data'] != null) {
          _coordinatorsList = List<dynamic>.from(data['data']);
        }
      }

      if (mounted) {
        setState(() {
          if (_receiverType == 'Manager' && _receiverController.text.isEmpty) {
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
        });
      }
    } catch (e) {
      debugPrint('Error fetching receivers: $e');
    } finally {
      if (mounted) setState(() => _isLoadingCoordinators = false);
    }
  }

  void _onReceiverTypeChanged(String? type) async {
    if (type == null) return;
    setState(() {
      _receiverType = type;
      _receiverController.clear();
    });
    if (type == 'Poondurai Kaadaikulam') {
      setState(() {
        _receiverController.text = 'Poondurai Kaadaikulam';
      });
    } else if (type == 'Poondurai Kaadaikulam Office') {
      setState(() {
        _receiverController.text = 'Poondurai Kaadaikulam Office';
      });
    } else if (type == 'Village Account') {
      final village = (widget.memberData['Village'] ?? '').toString().trim();
      setState(() {
        _receiverController.text =
            village.isNotEmpty ? 'Village Account - $village' : 'Village Account';
      });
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

  Future<void> _fetchYears() async {
    try {
      final response = await http.get(Uri.parse(ApiConfig.eventYears));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _years = List<int>.from(data['data']);
          if (widget.initialYear != null && _years.contains(widget.initialYear)) {
            _selectedYear = widget.initialYear;
            _fetchEvents(_selectedYear!);
          } else {
            _selectedYear = null; 
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching years: $e');
    }
  }

  Future<void> _fetchEvents(int year) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.eventsByYear}/$year'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rawEvents = List<dynamic>.from(data['data'] ?? []);
        final filteredEvents = rawEvents.where((e) {
          final name = (e['EventName'] ?? e['eventname'] ?? '').toString().trim();
          final reg = RegExp(r'\b(19\d{2}|20\d{2}|21\d{2})\b');
          final match = reg.firstMatch(name) ?? RegExp(r'(\d{4})').firstMatch(name);
          if (match != null) {
            final evYear = int.tryParse(match.group(1)!);
            if (evYear != null && evYear != year) {
              return false;
            }
          }
          return true;
        }).toList();

        setState(() {
          _events = filteredEvents;
          if (widget.initialEventId != null && _events.any((e) => e['Id'] == widget.initialEventId)) {
            _selectedEventId = widget.initialEventId;
            _fetchSummary(_selectedEventId!);
          } else {
            _selectedEventId = null;
            _totalAmount = 0;
            _alreadyPaid = 0;
            _balance = 0;
            _amountController.clear();
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching events: $e');
    }
  }

  Future<void> _fetchSummary(int eventId) async {
    setState(() => _isSummaryLoading = true);
    try {
      final memberId = widget.memberData['Familymembershipid'];
      final response = await http.get(Uri.parse('${ApiConfig.paymentSummary}/$memberId/$eventId'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _totalAmount = data['total_amount'] ?? 0;
          _alreadyPaid = data['already_paid'] ?? 0;
          _balance = data['balance'] ?? 0;
          _displayedBalance = _balance;
          _hasPendingPayment = data['has_pending'] == true;
          _pendingAmount = data['pending_amount'] ?? 0;
          _remainingPayable = data['remaining_payable'] ?? (_balance - _pendingAmount).clamp(0, _balance);
          _amountController.text = "0";
        });
      }
    } catch (e) {
      debugPrint('Error fetching summary: $e');
    } finally {
      setState(() => _isSummaryLoading = false);
    }
  }

  Future<void> _saveReceipt() async {
    if (_isLoading) return;
    if (_isAccountReceiverMethod &&
        _receiverType == 'Poondurai Kaadaikulam' &&
        _receiverController.text.trim().isEmpty) {
      _receiverController.text = 'Poondurai Kaadaikulam';
    } else if (!_isAccountReceiverMethod &&
        _receiverType == 'Poondurai Kaadaikulam Office' &&
        _receiverController.text.trim().isEmpty) {
      _receiverController.text = 'Poondurai Kaadaikulam Office';
    }
    setState(() {
      _isLoading = true;
      _autoValidate = true;
    });
    bool isValid = _formKey.currentState!.validate();
    if (!isValid) {
      FocusNode? firstErrorNode;
      if (_selectedEventId == null) {
        firstErrorNode = _eventFocus;
      } else if (_amountController.text.isEmpty || (int.tryParse(_amountController.text) ?? 0) <= 0 || (int.tryParse(_amountController.text) ?? 0) > _maxPayable) {
        firstErrorNode = _amountFocus;
      } else if ((_paymentMethod == 'Bank' || _paymentMethod == 'Cheque') && (_selectedBank == null || _selectedBank!.isEmpty)) {
        firstErrorNode = _bankFocus;
      } else if ((_paymentMethod == 'Bank' || _paymentMethod == 'Cheque') && _showOtherBank && _otherBankController.text.trim().isEmpty) {
        firstErrorNode = _otherBankFocus;
      } else if (_paymentMethod == 'UPI' && _upiIdController.text.trim().isEmpty) {
        firstErrorNode = _upiIdFocus;
      } else if (_paymentMethod == 'Bank' && (_refNoController.text.trim().isEmpty || !RegExp(r'^[a-zA-Z0-9_\-]+$').hasMatch(_refNoController.text.trim()))) {
        firstErrorNode = _refNoFocus;
      } else if (_paymentMethod == 'Bank' && _senderNameController.text.trim().length < 2) {
        firstErrorNode = _senderNameFocus;
      } else if (_paymentMethod == 'Cheque' && _chequeNoController.text.trim().isEmpty) {
        firstErrorNode = _chequeNoFocus;
      } else if (_paymentMethod == 'Cash' && (_cashReceiptNoController.text.trim().isEmpty || !RegExp(r'^[a-zA-Z0-9_\-/ ]+$').hasMatch(_cashReceiptNoController.text.trim()))) {
        firstErrorNode = _cashReceiptNoFocus;
      } else if (_receiverController.text.trim().isEmpty ||
          (_receiverType == 'Other' &&
              !RegExp(r"^[\p{L}\s.'-]+$", unicode: true)
                  .hasMatch(_receiverController.text.trim()))) {
        firstErrorNode = _receiverFocus;
      }

      if (firstErrorNode != null && firstErrorNode.context != null) {
        Scrollable.ensureVisible(
          firstErrorNode.context!,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
          alignment: 0.5,
        );
        firstErrorNode.requestFocus();
      }
      setState(() => _isLoading = false);
      return;
    }

    if (_paymentMethod == null || _paymentMethod!.isEmpty) {
      showStatusDialog(context, title: 'Payment Method Required', message: 'Please select a payment method before saving.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    if (_hasPendingPayment && _remainingPayable <= 0) {
      showStatusDialog(
        context,
        title: 'Payment Pending Approval',
        message: 'The full remaining balance for this event is already pending verification. You cannot submit another payment until it is reviewed.',
        type: DialogType.warning,
      );
      setState(() => _isLoading = false);
      return;
    }

    if ((_paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque') && _receiptImage == null) {
      final label = _paymentMethod == 'Cheque'
          ? 'valid cheque image'
          : (_paymentMethod == 'Bank' ? 'payment receipt or deposit slip' : 'payment receipt');
      showStatusDialog(context, title: 'Receipt Required', message: 'Please upload a $label for $_paymentMethod transactions.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    if (!_isConfirmed) {
      showStatusDialog(context, title: 'Confirmation Required', message: 'Please confirm the details before saving.', type: DialogType.warning);
      setState(() => _isLoading = false);
      return;
    }

    try {
      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.saveReceipt));
      request.fields['member_id'] = widget.memberData['Familymembershipid'].toString();
      request.fields['event_id'] = _selectedEventId.toString();
      request.fields['paid_amount'] = _amountController.text;
      request.fields['payment_method'] = _paymentMethod!;
      request.fields['received_by'] = _receiverController.text.trim();
      request.fields['payment_date'] = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      final prefs = await SharedPreferences.getInstance();
      request.fields['creator_role'] = prefs.getInt('userRole')?.toString() ?? '';
      
      if (_paymentMethod == 'Bank' || _paymentMethod == 'Cheque') {
          request.fields['bank_name'] = _selectedBank == 'Other Bank' ? _otherBankController.text : _selectedBank!;
      }
      if (_paymentMethod == 'Bank') {
        final transferDateStr = DateFormat('yyyy-MM-dd').format(_bankTransferDate);
        request.fields['transaction_id'] = _refNoController.text.trim();
        request.fields['transfer_type'] = _bankTransferType ?? '';
        request.fields['transfer_date'] = transferDateStr;
        request.fields['sender_name'] = _senderNameController.text.trim();
        request.fields['payment_date'] = transferDateStr;
      }
      if (_paymentMethod == 'Cheque') request.fields['check_no'] = _chequeNoController.text;
      if (_paymentMethod == 'UPI') request.fields['upi_id'] = _upiIdController.text;
      if (_paymentMethod == 'Cash') request.fields['receipt_number'] = _cashReceiptNoController.text.trim();

      if (_receiptImage != null) {
        if (_receiptImage!.bytes != null) {
          request.files.add(http.MultipartFile.fromBytes('receipt_image', _receiptImage!.bytes!, filename: _receiptImage!.name));
        } else if (_receiptImage!.path != null) {
          request.files.add(await http.MultipartFile.fromPath('receipt_image', _receiptImage!.path!));
        }
      }

      var streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        if (mounted) {
          await showStatusDialog(
            context,
            title: 'Success',
            message: 'Payment receipt saved successfully.',
            type: DialogType.success,
          );
          if (mounted) {
            Navigator.pop(context);
            widget.onPaymentSuccess();
          }
        }
      } else {
        final decoded = jsonDecode(response.body);
        final detail = decoded['detail'];
        String error = detail is List ? detail.first['msg'].toString() : (detail?.toString() ?? 'Failed to save receipt');
        
        if (error.contains('value too long for type character varying')) {
          final match = RegExp(r'varying\((\d+)\)').firstMatch(error);
          if (match != null) {
            error = 'Maximum ${match.group(1)} characters are allowed.';
          } else {
            error = 'Input exceeds maximum allowed length.';
          }
        }
        
        if (mounted) showStatusDialog(context, title: 'Error', message: error, type: DialogType.error);
      }
    } catch (e) {
      debugPrint('Save Receipt Error: $e');
      if (mounted) showStatusDialog(context, title: 'Connection Error', message: 'Unable to save receipt. \n$e', type: DialogType.error);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showBankSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final query = searchQuery.trim().toLowerCase();
            final filteredBanks = bankList.where((bank) => 
              bank.toLowerCase().contains(query)
            ).toList();

            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: 400,
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance, color: Color(0xFF5D1712)),
                        const SizedBox(width: 12),
                        const Text('Choose bank', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
                        const Spacer(),
                        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search bank...',
                        hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                        suffixIcon: const Icon(Icons.search, color: Color(0xFF5D1712)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF5D1712), width: 1.5),
                        ),
                      ),
                      onChanged: (val) {
                        setDialogState(() => searchQuery = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: filteredBanks.isEmpty 
                        ? const Center(
                            child: Text('No banks found', style: TextStyle(color: Colors.black54)),
                          )
                        : ListView.separated(
                            itemCount: filteredBanks.length,
                            separatorBuilder: (context, index) => Divider(color: Colors.grey.shade200, height: 1),
                            itemBuilder: (context, index) {
                              final bank = filteredBanks[index];
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedBank = bank;
                                      _showOtherBank = bank == 'Other Bank';
                                    });
                                    Navigator.pop(context);
                                  },
                                  hoverColor: const Color(0xFF5D1712).withOpacity(0.05),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                                    child: Text(
                                      bank, 
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Form(
        key: _formKey,
        autovalidateMode: _autoValidate ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(isMobile ? 16 : 32, isMobile ? 14 : 28, isMobile ? 12 : 28, 0),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long, color: Color(0xFF5D1712), size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _loc?.myPaymentDetails ?? 'My Payment Details',
                      style: TextStyle(
                        fontSize: isMobile ? 18 : 22, 
                        fontWeight: FontWeight.bold, 
                        color: const Color(0xFF2D1B18)
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 32),
              child: Divider(height: isMobile ? 18 : 32),
            ),

            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(isMobile ? 14 : 32, 0, isMobile ? 14 : 32, isMobile ? 20 : 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

              if (isMobile) 
                Column(children: [
                  _buildMemberInfoCard(isMobile),
                  const SizedBox(height: 14),
                  _buildEventInfoCard(isMobile),
                  const SizedBox(height: 14),
                  _buildSummaryCard(isMobile),
                ])
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildMemberInfoCard(isMobile)),
                    const SizedBox(width: 16),
                    Expanded(flex: 3, child: _buildEventInfoCard(isMobile)),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: _buildSummaryCard(isMobile)),
                  ],
                ),

              SizedBox(height: isMobile ? 14 : 24),
              _buildPaymentMethodCard(isMobile),
              if (_paymentMethod != null && _paymentMethod!.isNotEmpty) ...[
                SizedBox(height: isMobile ? 14 : 24),
                _buildReceiverCard(isMobile),
              ],
              SizedBox(height: isMobile ? 20 : 32),
              
              Center(
                child: SizedBox(
                  width: isMobile ? double.infinity : 300,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveReceipt,
                    icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check_circle_outline),
                    label: Text(
                      _isLoading
                          ? (_loc?.savingBtn ?? 'Saving...')
                          : (_loc?.saveReceiptBtn ?? 'Save Receipt'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5D1712),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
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

  Widget _buildCard({required String title, required IconData icon, required Widget child, bool isMobile = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF5D1712)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF5D1712)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 14 : 20),
          child,
        ],
      ),
    );
  }

  Widget _buildMemberInfoCard(bool isMobile) {
    final pincode = (widget.memberData['Pincode'] ?? '').toString().trim();
    final addressParts = [
      (widget.memberData['Street'] ?? '').toString().trim(),
      (widget.memberData['Village'] ?? '').toString().trim(),
      (widget.memberData['Taluk'] ?? '').toString().trim(),
      (widget.memberData['District'] ?? '').toString().trim(),
      pincode.isNotEmpty ? 'Tamil Nadu - $pincode' : 'Tamil Nadu',
    ].where((s) => s.isNotEmpty).toList();
    final address = addressParts.join(', ');

    return _buildCard(
      title: _loc?.myInfo ?? 'My Info',
      icon: Icons.person_outline,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow(_loc?.nameLabelShort ?? 'Name:', widget.memberData['Name']?.toString() ?? 'N/A', isBold: true),
          const SizedBox(height: 10),
          _infoRow(_loc?.idLabelShort ?? 'ID:', widget.memberData['Familymembershipid']?.toString() ?? 'N/A', color: const Color(0xFF5D1712), isBold: true),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_loc?.addressLabelShort ?? 'Address:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF64748B))),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.location_on, size: 14, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(address, style: const TextStyle(fontSize: 12, color: Color(0xFF2D1B18), height: 1.4))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? color, bool isBold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF64748B))),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 14, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? const Color(0xFF2D1B18)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildEventInfoCard(bool isMobile) {
    final bool isEventLocked = widget.initialEventId != null;
    String lockedEventName = 'Loading...';
    if (isEventLocked) {
      final targetId = _selectedEventId ?? widget.initialEventId;
      final matched = _events.where((e) => e['Id'] == targetId);
      if (matched.isNotEmpty) {
        lockedEventName = matched.first['EventName']?.toString() ?? '';
      }
    }

    return _buildCard(
      title: _loc?.eventInfo ?? 'Event Info',
      icon: Icons.event_note_outlined,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t('Event Year', 'விசேஷ ஆண்டு'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
          const SizedBox(height: 6),
          if (isEventLocked && widget.initialYear != null)
            Container(
              height: 45,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '${_selectedYear ?? widget.initialYear}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF475569)),
              ),
            )
          else
            CustomDropdownSearch(
              label: '',
              hint: 'Choose Year',
              dropdownItems: _years.map((y) => y.toString()).toList(),
              value: _selectedYear?.toString(),
              height: 45,
              onChanged: (val) {
                setState(() {
                  final intVal = val == null ? null : int.tryParse(val);
                  _selectedYear = intVal;
                  if (intVal != null) {
                    _fetchEvents(intVal);
                  } else {
                    _events = [];
                    _selectedEventId = null;
                    _totalAmount = 0;
                    _alreadyPaid = 0;
                    _balance = 0;
                    _displayedBalance = 0;
                    _pendingAmount = 0;
                    _remainingPayable = 0;
                    _hasPendingPayment = false;
                  }
                });
              },
            ),
          const SizedBox(height: 16),
          Text(_t('Event', 'விசேஷம்'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
          const SizedBox(height: 6),
          if (isEventLocked)
            Container(
              height: 45,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                lockedEventName,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF475569)),
                overflow: TextOverflow.ellipsis,
              ),
            )
          else
            Focus(
              focusNode: _eventFocus,
              child: CustomDropdownSearch(
                label: '',
                hint: 'Choose Event',
                dropdownMap: {
                  for (var e in _events) e['Id'].toString(): e['EventName'].toString(),
                },
                value: _selectedEventId?.toString(),
                height: 45,
                validator: (v) => v == null ? 'Required' : null,
                onChanged: (val) {
                  final intVal = val == null ? null : int.tryParse(val);
                  setState(() => _selectedEventId = intVal);
                  if (intVal != null) _fetchSummary(intVal);
                },
              ),
            ),
          if (_hasPendingPayment) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFB74D)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFE65100), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _remainingPayable <= 0
                          ? 'The full remaining balance for this event is currently pending verification. You cannot submit another payment until it is reviewed.'
                          : '₹$_pendingAmount is currently under verification. You can still submit up to ₹$_remainingPayable for the remaining balance.',
                      style: const TextStyle(fontSize: 12, color: Color(0xFFE65100), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _buildFieldLabel(_loc?.payAmountLabel ?? 'Pay Amount *'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            focusNode: _amountFocus,
            maxLength: 7,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              TextInputFormatter.withFunction((oldValue, newValue) {
                if (newValue.text.isEmpty) return newValue;
                final val = int.tryParse(newValue.text) ?? 0;
                if (val > _maxPayable) return oldValue;
                return newValue;
              }),
            ],
            decoration: InputDecoration(
              counterText: '',
              prefixText: '₹ ',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              isDense: true,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Required';
              final amt = int.tryParse(v) ?? 0;
              if (amt <= 0) return 'Must be greater than 0';
              if (amt > _maxPayable) return 'Cannot exceed remaining payable (₹ $_maxPayable)';
              return null;
            },
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${_loc?.dateLabel ?? 'Date: '}${DateFormat('dd MMM yyyy').format(DateTime.now())}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF2D1B18))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(bool isMobile) {
    return _buildCard(
      title: _loc?.rsSummary ?? 'Rs Summary',
      icon: Icons.summarize_outlined,
      isMobile: isMobile,
      child: _isSummaryLoading 
        ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2)))
        : isMobile
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _summaryRow(_loc?.totalAmountLabel ?? 'Total Amount', _totalAmount, Colors.black87)),
                      const SizedBox(width: 12),
                      Expanded(child: _summaryRow(_loc?.alreadyPaidLabel ?? 'Already Paid', _alreadyPaid, Colors.green)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_pendingAmount > 0)
                    Row(
                      children: [
                        Expanded(child: _summaryRow(_t('Pending Verification', 'சரிபார்ப்பு நிலுவையில்'), _pendingAmount, const Color(0xFFE65100))),
                        const SizedBox(width: 12),
                        Expanded(child: _summaryRow(_t('Balance Amount', 'மீதத் தொகை'), _balance, Colors.red, isBold: true, isBalance: true)),
                      ],
                    )
                  else
                    _summaryRow(_t('Balance Amount', 'மீதத் தொகை'), _balance, Colors.red, isBold: true, isBalance: true),
                ],
              )
            : Column(
                children: [
                  _summaryRow(_loc?.totalAmountLabel ?? 'Total Amount', _totalAmount, Colors.black87),
                  const Divider(height: 24),
                  _summaryRow(_loc?.alreadyPaidLabel ?? 'Already Paid', _alreadyPaid, Colors.green),
                  if (_pendingAmount > 0) ...[
                    const Divider(height: 24),
                    _summaryRow(_t('Pending Verification', 'சரிபார்ப்பு நிலுவையில்'), _pendingAmount, const Color(0xFFE65100)),
                  ],
                  const Divider(height: 24),
                  _summaryRow(_t('Balance Amount', 'மீதத் தொகை'), _balance, Colors.red, isBold: true, isBalance: true),
                ],
              ),
    );
  }

  Widget _summaryRow(String label, int amount, Color color, {bool isBold = false, bool isBalance = false}) {
    bool isInvalid = isBalance && amount < 0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isInvalid ? Colors.red.shade50 : const Color(0xFFF8FAFC), 
            borderRadius: BorderRadius.circular(8), 
            border: Border.all(color: isInvalid ? Colors.red.shade300 : const Color(0xFFE2E8F0))
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              isInvalid ? 'Invalid Amount' : '₹ $amount', 
              style: TextStyle(
                fontSize: 15, 
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600, 
                color: isInvalid ? Colors.red.shade900 : color
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(bool isMobile) {
    return _buildCard(
      title: _loc?.paymentMethodLabel ?? 'Payment Method',
      icon: Icons.payments_outlined,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _methodRadio('Bank', Icons.account_balance, expand: true)),
                    const SizedBox(width: 10),
                    Expanded(child: _methodRadio('Cheque', Icons.article_outlined, expand: true)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _methodRadio('UPI', Icons.qr_code_scanner, expand: true)),
                    const SizedBox(width: 10),
                    Expanded(child: _methodRadio('Cash', Icons.money, expand: true)),
                  ],
                ),
              ],
            )
          else
            Center(
              child: Wrap(
                spacing: 24,
                runSpacing: 16,
                children: [
                  _methodRadio('Bank', Icons.account_balance),
                  _methodRadio('Cheque', Icons.article_outlined),
                  _methodRadio('UPI', Icons.qr_code_scanner),
                  _methodRadio('Cash', Icons.money),
                ],
              ),
            ),
          if (_autoValidate && _paymentMethod == null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Center(
                child: Text(
                  _t('Please select a payment method', 'தயவுசெய்து கட்டண முறையைத் தேர்ந்தெடுக்கவும்'),
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            ),
          if (_paymentMethod != null && _paymentMethod != 'Cash') ...[
            const SizedBox(height: 24),
            if (_paymentMethod == 'Bank' || _paymentMethod == 'Cheque') ...[
              if (_paymentMethod == 'Cheque') ...[
                _buildChequeBeneficiaryDetailsCard(isMobile),
                const SizedBox(height: 16),
              ],
              if (_paymentMethod == 'Bank') ...[
                _buildBeneficiaryBankDetailsCard(isMobile),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel(_t('Transfer Type *', 'பரிமாற்ற வகை *')),
                    const SizedBox(height: 6),
                    CustomDropdownSearch(
                      label: '',
                      hint: 'Select transfer type (NEFT / RTGS / IMPS)',
                      dropdownItems: const ['NEFT', 'RTGS', 'IMPS'],
                      value: _bankTransferType,
                      height: 45,
                      showSearch: false,
                      validator: (v) => (v == null || v.isEmpty) ? 'Please select transfer type' : null,
                      onChanged: (val) => setState(() => _bankTransferType = val),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel(_loc?.chooseBankLabel ?? 'Choose Bank *'),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _showBankSearchDialog,
                    child: IgnorePointer(
                      child: TextFormField(
                        focusNode: _bankFocus,
                        controller: TextEditingController(text: _selectedBank ?? ''),
                        decoration: InputDecoration(
                          hintText: _loc?.chooseBankTitle ?? 'Choose bank',
                          hintStyle: const TextStyle(fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          isDense: true,
                          suffixIcon: const Icon(Icons.arrow_drop_down),
                        ),
                        validator: (v) => (_selectedBank == null || _selectedBank!.isEmpty) ? 'Required' : null,
                      ),
                    ),
                  ),
                ],
              ),
              if (_showOtherBank) ...[
                const SizedBox(height: 16),
                _textField(_loc?.otherBankNameLabel ?? 'Other Bank Name *', _otherBankController, focusNode: _otherBankFocus),
              ],
              const SizedBox(height: 16),
            ],
            
            if (_paymentMethod == 'UPI') ...[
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
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: "upi://pay?pa=KADAIKULANARPANIMANDRAM@iob&pn=Poondurai%20Kaadaikulam%20Narpanimandram&cu=INR",
                        version: QrVersions.auto,
                        size: isMobile ? 170.0 : 200.0,
                      ),
                    ),
                    const SizedBox(height: 16),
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
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: const Text(
                                'KADAIKULANARPANIMANDRAM@iob',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF5D1712)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 18, color: Color(0xFF5D1712)),
                            tooltip: 'Copy UPI ID',
                            padding: const EdgeInsets.all(4),
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              Clipboard.setData(const ClipboardData(text: 'KADAIKULANARPANIMANDRAM@iob'));
                              showStatusDialog(
                                context,
                                title: 'Success',
                                message: 'UPI ID copied to clipboard.',
                                type: DialogType.success,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: _textField(
                        _loc?.upiTransactionIdLabel ?? 'UPI Transaction ID *',
                        _upiIdController,
                        focusNode: _upiIdFocus,
                        maxLength: 12,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (v.length != 12) return 'Must be exactly 12 digits';
                          if (!RegExp(r'^[0-9]+$').hasMatch(v)) return 'Must contain only digits';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_paymentMethod == 'Bank') ...[
              _textField(
                _t('Transaction ID / UTR Number *', 'பரிவர்த்தனை ஐடி / UTR எண் *'),
                _refNoController,
                focusNode: _refNoFocus,
                maxLength: 30,
                hintText: 'Enter Transaction ID / UTR Number',
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_\-]'))],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Transaction ID / UTR Number is required';
                  if (v.trim().length < 3) return 'Must be at least 3 characters';
                  if (v.trim().length > 30) return 'Maximum 30 characters allowed';
                  if (!RegExp(r'^[a-zA-Z0-9_\-]+$').hasMatch(v.trim())) {
                    return 'Cannot contain invalid special characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (isMobile) ...[
                _buildBankTransferDateField(),
                const SizedBox(height: 16),
                _buildSenderNameField(),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildBankTransferDateField()),
                    const SizedBox(width: 16),
                    Expanded(child: _buildSenderNameField()),
                  ],
                ),
            ],

            if (_paymentMethod == 'Cheque') ...[
              if (isMobile) ...[
                _textField(
                  _loc?.chequeNumberLabel ?? 'Cheque Number *',
                  _chequeNoController,
                  focusNode: _chequeNoFocus,
                  maxLength: 30,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (v.length > 30) return 'Maximum 30 characters allowed';
                    if (!RegExp(r'^[0-9]+$').hasMatch(v)) return 'Must contain only digits';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _textField(
                  _t('Cheque Amount (₹) *', 'காசோலை தொகை (₹) *'),
                  _chequeAmountController,
                  focusNode: _chequeAmountFocus,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    final chequeAmt = double.tryParse(v.trim());
                    if (chequeAmt == null || chequeAmt <= 0) return 'Enter a valid cheque amount';
                    final payAmt = double.tryParse(_amountController.text.trim());
                    if (payAmt != null && (chequeAmt - payAmt).abs() > 0.009) {
                      return 'Cheque amount must match Pay Amount (₹${_amountController.text.trim()})';
                    }
                    return null;
                  },
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _textField(
                        _loc?.chequeNumberLabel ?? 'Cheque Number *',
                        _chequeNoController,
                        focusNode: _chequeNoFocus,
                        maxLength: 30,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (v.length > 30) return 'Maximum 30 characters allowed';
                          if (!RegExp(r'^[0-9]+$').hasMatch(v)) return 'Must contain only digits';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _textField(
                        _t('Cheque Amount (₹) *', 'காசோலை தொகை (₹) *'),
                        _chequeAmountController,
                        focusNode: _chequeAmountFocus,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final chequeAmt = double.tryParse(v.trim());
                          if (chequeAmt == null || chequeAmt <= 0) return 'Enter a valid cheque amount';
                          final payAmt = double.tryParse(_amountController.text.trim());
                          if (payAmt != null && (chequeAmt - payAmt).abs() > 0.009) {
                            return 'Cheque amount must match Pay Amount (₹${_amountController.text.trim()})';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
            ],
          ],
          if (_paymentMethod == 'Cash') ...[
            const SizedBox(height: 16),
            _textField(
              _t('Receipt Number *', 'ரசீது எண் *'),
              _cashReceiptNoController,
              focusNode: _cashReceiptNoFocus,
              maxLength: 50,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_\-/ ]')),
              ],
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (v.trim().length > 50) return 'Maximum 50 characters allowed';
                if (!RegExp(r'^[a-zA-Z0-9_\-/ ]+$').hasMatch(v.trim())) {
                  return 'Contains invalid characters';
                }
                return null;
              },
            ),
          ],
          if (_paymentMethod == 'Bank' || _paymentMethod == 'UPI' || _paymentMethod == 'Cheque')
            _buildImagePicker(),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    String titleText = _t('Upload Receipt ', 'ரசீதை பதிவேற்றவும் ');
    String subtitleText = _t('Tap to upload receipt (PDF, JPG, JPEG, PNG, WEBP)', 'ரசீதைப் பதிவேற்ற தட்டவும் (PDF, JPG, JPEG, PNG, WEBP)');
    bool isRequired = true;

    if (_paymentMethod == 'Cheque') {
      titleText = _t('Upload Cheque Image ', 'காசோலை படத்தை பதிவேற்றவும் ');
      subtitleText = _t('Tap to upload valid cheque image (PDF, JPG, JPEG, PNG, WEBP)', 'செல்லுபடியாகும் காசோலை படத்தைப் பதிவேற்ற தட்டவும் (PDF, JPG, JPEG, PNG, WEBP)');
      isRequired = true;
    } else if (_paymentMethod == 'UPI') {
      titleText = _t('Upload UPI Payment Receipt ', 'UPI கட்டண ரசீதை பதிவேற்றவும் ');
      subtitleText = _t('Tap to upload payment receipt (PDF, JPG, JPEG, PNG, WEBP)', 'கட்டண ரசீதைப் பதிவேற்ற தட்டவும் (PDF, JPG, JPEG, PNG, WEBP)');
      isRequired = true;
    } else if (_paymentMethod == 'Bank') {
      titleText = _t('Upload Payment Receipt / Deposit Slip ', 'கட்டண ரசீது / வைப்பு சீட்டை பதிவேற்றவும் ');
      subtitleText = _t('Tap to upload payment receipt or deposit slip (PDF, JPG, JPEG, PNG, WEBP)', 'கட்டண ரசீது அல்லது வைப்பு சீட்டைப் பதிவேற்ற தட்டவும் (PDF, JPG, JPEG, PNG, WEBP)');
      isRequired = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            text: titleText,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            children: isRequired
                ? const [
                    TextSpan(
                      text: '*',
                      style: TextStyle(color: Colors.red),
                    ),
                  ]
                : const [
                    TextSpan(
                      text: '(Optional)',
                      style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.normal),
                    ),
                  ],
          ),
        ),
        const SizedBox(height: 6),
        if (_receiptImage != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                if (_receiptImage!.name.toLowerCase().endsWith('.pdf'))
                  const Icon(Icons.picture_as_pdf, color: Colors.red, size: 32)
                else if (_receiptImage!.bytes != null)
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.memory(_receiptImage!.bytes!, width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.image, color: Color(0xFF5D1712))))
                else if (kIsWeb)
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.network(_receiptImage!.path ?? '', width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.image, color: Color(0xFF5D1712))))
                else
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.file(File(_receiptImage!.path!), width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.image, color: Color(0xFF5D1712)))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_receiptImage!.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                ),
                IconButton(
                  icon: const Icon(Icons.visibility, color: Color(0xFF5D1712), size: 20),
                  onPressed: _showImagePreview,
                  tooltip: 'Preview Image',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red, size: 20),
                  onPressed: () => setState(() => _receiptImage = null),
                  tooltip: 'Remove Image',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          )
        else
          InkWell(
            onTap: _pickImage,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
              ),
              child: Column(
                children: [
                  const Icon(Icons.cloud_upload_outlined, color: Color(0xFF64748B), size: 32),
                  const SizedBox(height: 8),
                  Text(
                    subtitleText,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _showImagePreview() {
    if (_receiptImage == null) return;
    if (_receiptImage!.name.toLowerCase().endsWith('.pdf')) {
      if (kIsWeb && _receiptImage!.bytes != null) {
        openFileBytesInNewTab(_receiptImage!.bytes!, mimeType: 'application/pdf');
        return;
      }
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('PDF Payment Receipt'),
          content: Row(
            children: [
              const Icon(Icons.picture_as_pdf, color: Colors.red, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(_receiptImage!.name)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              InteractiveViewer(
                child: Center(
                  child: (_receiptImage!.bytes != null)
                      ? Image.memory(
                          _receiptImage!.bytes!,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                        )
                      : (kIsWeb
                          ? Image.network(
                              _receiptImage!.path ?? '',
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                            )
                          : Image.file(
                              File(_receiptImage!.path!),
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                            )),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.black87),
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.8)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handlePaymentMethodChange(String method) {
    if (_paymentMethod != method) {
      final bool willBeAccountMethod =
          method == 'Bank' || method == 'UPI' || method == 'Cheque';
      setState(() {
        _paymentMethod = method;
        _bankTransferType = null;
        _bankTransferDate = DateTime.now();
        if (_senderNameController.text.trim().isEmpty) {
          _senderNameController.text = (widget.memberData['Name'] ?? '').toString().trim();
        }
        _refNoController.clear();
        _chequeNoController.clear();
        _upiIdController.clear();
        _cashReceiptNoController.clear();
        _otherBankController.clear();
        _selectedBank = null;
        _receiptImage = null;
        if (willBeAccountMethod &&
            _receiverType != 'Poondurai Kaadaikulam' &&
            _receiverType != 'Village Account') {
          _receiverType = 'Poondurai Kaadaikulam';
          _receiverController.text = 'Poondurai Kaadaikulam';
        } else if (!willBeAccountMethod) {
          _receiverType = 'Poondurai Kaadaikulam Office';
          _receiverController.text = 'Poondurai Kaadaikulam Office';
        }
      });
    }
  }

  Widget _buildBankTransferDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Transfer Date *'),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _bankTransferDate,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null && mounted) {
              setState(() => _bankTransferDate = picked);
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade500),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF5D1712)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    DateFormat('dd MMM yyyy').format(_bankTransferDate),
                    style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSenderNameField() {
    return _textField(
      'Sender Name *',
      _senderNameController,
      focusNode: _senderNameFocus,
      maxLength: 100,
      hintText: 'Enter account holder / sender name',
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Sender name is required';
        if (v.trim().length < 2) return 'Minimum 2 characters required';
        return null;
      },
    );
  }

  Widget _methodRadio(String value, IconData icon, {bool expand = false}) {
    bool isSelected = _paymentMethod == value;
    String displayLabel = value;
    if (value == 'Bank') displayLabel = _loc?.bankMethod ?? 'Bank';
    else if (value == 'Cheque') displayLabel = _loc?.chequeMethod ?? 'Cheque';
    else if (value == 'UPI') displayLabel = _loc?.upiMethod ?? 'UPI';
    else if (value == 'Cash') displayLabel = _loc?.cashMethod ?? 'Cash';
    return InkWell(
      onTap: () => _handlePaymentMethodChange(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: expand ? 8 : 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5D1712).withValues(alpha: 0.06) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF5D1712) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Radio<String>(
              value: value,
              groupValue: _paymentMethod,
              onChanged: (v) => _handlePaymentMethodChange(v!),
              activeColor: const Color(0xFF5D1712),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 4),
            Icon(icon, size: 18, color: isSelected ? const Color(0xFF5D1712) : const Color(0xFF64748B)),
            const SizedBox(width: 6),
            if (expand)
              Expanded(
                child: Text(
                  displayLabel,
                  style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? const Color(0xFF2D1B18) : const Color(0xFF64748B)),
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Text(
                displayLabel,
                style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? const Color(0xFF2D1B18) : const Color(0xFF64748B)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    final hasStar = label.contains('*');
    final baseLabel = label.replaceAll('*', '').trim();
    if (!hasStar) {
      return Text(
        baseLabel,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
      );
    }
    return Text.rich(
      TextSpan(
        text: '$baseLabel ',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        children: const [
          TextSpan(text: '*', style: TextStyle(color: Colors.red)),
        ],
      ),
    );
  }

  Widget _textField(String label, TextEditingController controller, {FocusNode? focusNode, int? maxLength, String? hintText, String? Function(String?)? validator, List<TextInputFormatter>? inputFormatters, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          maxLength: maxLength,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            counterText: '',
            hintText: hintText,
            hintStyle: hintText != null ? const TextStyle(fontSize: 13) : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            isDense: true,
          ),
          validator: validator ?? (v) {
            if (v == null || v.trim().isEmpty) return 'Required';
            if (maxLength != null && v.length > maxLength) return 'Maximum $maxLength characters allowed';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildReceiverCard(bool isMobile) {
    final List<String> receiverTypes = _isAccountReceiverMethod
        ? ['Poondurai Kaadaikulam', 'Village Account']
        : ['Poondurai Kaadaikulam Office', 'Manager', 'Coordinator', 'Other'];
    final String effectiveReceiverType =
        receiverTypes.contains(_receiverType) ? _receiverType : receiverTypes.first;

    Widget receiverTypeDropdown = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(
          _isAccountReceiverMethod
              ? _t('Receiver Account *', 'பெறும் கணக்கு *')
              : _t('Receiver Type *', 'பெறுநர் வகை *'),
        ),
        const SizedBox(height: 6),
        CustomDropdownSearch(
          label: '',
          hint: _isAccountReceiverMethod
              ? _t('Select receiver account', 'பெறும் கணக்கைத் தேர்ந்தெடுக்கவும்')
              : _t('Select receiver type', 'பெறுநர் வகையைத் தேர்ந்தெடுக்கவும்'),
          dropdownItems: receiverTypes,
          value: effectiveReceiverType,
          height: 45,
          showSearch: false,
          onChanged: _onReceiverTypeChanged,
        ),
      ],
    );

    Widget receiverDetailField;
    if (effectiveReceiverType == 'Poondurai Kaadaikulam') {
      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Selected Account', 'தேர்ந்தெடுக்கப்பட்ட கணக்கு')),
          const SizedBox(height: 6),
          Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE6D5C3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.account_balance, size: 18, color: Color(0xFF5D1712)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Poondurai Kaadaikulam',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D1B18),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (effectiveReceiverType == 'Poondurai Kaadaikulam Office') {
      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Selected Office', 'தேர்ந்தெடுக்கப்பட்ட அலுவலகம்')),
          const SizedBox(height: 6),
          Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE6D5C3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.business_rounded, size: 18, color: Color(0xFF5D1712)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Poondurai Kaadaikulam Office',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D1B18),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (effectiveReceiverType == 'Village Account') {
      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Village Account Name *', 'கிராம கணக்கு பெயர் *')),
          const SizedBox(height: 6),
          TextFormField(
            controller: _receiverController,
            focusNode: _receiverFocus,
            maxLength: 80,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\d\s.\-/()]", unicode: true)),
            ],
            decoration: InputDecoration(
              counterText: '',
              hintText: _t('Enter village account name', 'கிராம கணக்கு பெயரை உள்ளிடவும்'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Required';
              if (v.trim().length < 3) return 'Minimum 3 characters required';
              return null;
            },
          ),
        ],
      );
    } else if (effectiveReceiverType == 'Coordinator') {
      List<String> coordinatorNames = _coordinatorsList
          .map((c) => c['Name']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
      
      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Select Coordinator *', 'ஒருங்கிணைப்பாளரைத் தேர்ந்தெடுக்கவும் *')),
          const SizedBox(height: 6),
          _isLoadingCoordinators
              ? const SizedBox(height: 45, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
              : CustomDropdownSearch(
                  label: '',
                  hint: 'Choose Coordinator',
                  dropdownItems: coordinatorNames,
                  value: coordinatorNames.contains(_receiverController.text) ? _receiverController.text : null,
                  height: 45,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _receiverController.text = val;
                      });
                    }
                  },
                ),
        ],
      );
    } else if (effectiveReceiverType == 'Manager') {
      List<String> managerNames = _managersList
          .map((m) => m['Name']?.toString().trim() ?? '')
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();

      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Select Manager *', 'மேலாளரைத் தேர்ந்தெடுக்கவும் *')),
          const SizedBox(height: 6),
          _isLoadingCoordinators
              ? const SizedBox(height: 45, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
              : CustomDropdownSearch(
                  label: '',
                  hint: 'Choose Manager',
                  dropdownItems: managerNames,
                  value: managerNames.contains(_receiverController.text) ? _receiverController.text : null,
                  height: 45,
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _receiverController.text = val;
                      });
                    }
                  },
                ),
        ],
      );
    } else {
      receiverDetailField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(_t('Person Received the Money *', 'பணம் பெற்றவர் *')),
          const SizedBox(height: 6),
          TextFormField(
            controller: _receiverController,
            focusNode: _receiverFocus,
            maxLength: 50,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\s.'-]", unicode: true))],
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Enter name of receiver',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Required';
              if (v.trim().length < 3) return 'Minimum 3 characters required';
              if (v.trim().length > 50) return 'Maximum 50 characters allowed';
              if (!RegExp(r"^[\p{L}\s.'-]+$", unicode: true).hasMatch(v.trim())) {
                return 'Name cannot contain special characters or numbers';
              }
              return null;
            },
          ),
        ],
      );
    }

    Widget confirmCheckbox = InkWell(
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
              onChanged: (v) => setState(() => _isConfirmed = v!),
              activeColor: Colors.green,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(_t('Confirm Details', 'விவரங்களை உறுதிப்படுத்துகிறேன்'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF059669)))),
          ],
        ),
      ),
    );

    return _buildCard(
      title: _t('Receiver Info', 'பெறுநர் தகவல்'),
      icon: Icons.person_add_alt_1_outlined,
      isMobile: isMobile,
      child: isMobile 
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              receiverTypeDropdown,
              const SizedBox(height: 16),
              receiverDetailField,
              const SizedBox(height: 16),
              confirmCheckbox,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: receiverTypeDropdown),
                  const SizedBox(width: 16),
                  Expanded(flex: 3, child: receiverDetailField),
                ],
              ),
              const SizedBox(height: 16),
              confirmCheckbox,
            ],
          ),
    );
  }

  Widget _buildBeneficiaryBankDetailsCard(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D5C3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance, size: 18, color: Color(0xFF5D1712)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _t('Beneficiary Bank Details', 'பயனாளி வங்கி விவரங்கள்'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D1712),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified, size: 13, color: Colors.green.shade700),
                    const SizedBox(width: 4),
                    Text(
                      _t('Verified', 'சரிபார்க்கப்பட்டது'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _t(
              'Please transfer the payment to the official account below and enter your transaction details.',
              'கீழே உள்ள அதிகாரப்பூர்வ கணக்கிற்கு கட்டணத்தை மாற்றி, உங்கள் பரிவர்த்தனை விவரங்களை உள்ளிடவும்.',
            ),
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE6D5C3)),
          const SizedBox(height: 10),
          _buildBankDetailRow(_t('Bank Name', 'வங்கி பெயர்'), 'Indian Overseas Bank (IOB)', isMobile: isMobile),
          _buildBankDetailRow(_t('Account Holder Name', 'கணக்கு வைத்திருப்பவர் பெயர்'), 'Poondurai Kadaikula Makkal Narpani Mandram', copyable: true, isMobile: isMobile),
          _buildBankDetailRow(_t('Account Number', 'கணக்கு எண்'), '231602000022222', copyable: true, isMobile: isMobile, isMono: true),
          _buildBankDetailRow(_t('IFSC Code', 'IFSC குறியீடு'), 'IOBA0002316', copyable: true, isMobile: isMobile, isMono: true),
          _buildBankDetailRow(_t('UPI ID', 'UPI ஐடி'), 'kadaikulanarpanimandram@iob', copyable: true, isMobile: isMobile, isLast: true),
        ],
      ),
    );
  }

  Widget _buildChequeBeneficiaryDetailsCard(bool isMobile) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _amountController,
      builder: (context, amountValue, _) {
        final rawAmt = amountValue.text.trim();
        final chequeAmtText = rawAmt.isNotEmpty ? '₹$rawAmt' : 'Enter Pay Amount above';
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 14 : 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE6D5C3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.article_outlined, size: 18, color: Color(0xFF5D1712)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _t('Beneficiary & Cheque Payable Details', 'பயனாளி & காசோலை செலுத்தும் விவரங்கள்'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF5D1712),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 13, color: Colors.green.shade700),
                        const SizedBox(width: 4),
                        Text(
                          _t('Verified', 'சரிபார்க்கப்பட்டது'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _t(
                  'Please issue an Account Payee (crossed) cheque in favor of the exact Cheque Payable Name below for your Pay Amount.',
                  'கீழே உள்ள காசோலை செலுத்த வேண்டிய பெயரில் உங்கள் செலுத்தும் தொகைக்கு Account Payee காசோலையை வழங்கவும்.',
                ),
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE6D5C3)),
              const SizedBox(height: 10),
              _buildBankDetailRow(_t('Cheque Payable Name', 'காசோலை செலுத்த வேண்டிய பெயர்'), 'Poondurai Kadaikula Makkal Narpani Mandram', copyable: true, isMobile: isMobile),
              _buildBankDetailRow(_t('Account Holder Name', 'கணக்கு வைத்திருப்பவர் பெயர்'), 'Poondurai Kadaikula Makkal Narpani Mandram', copyable: true, isMobile: isMobile),
              _buildBankDetailRow(_t('Bank Name', 'வங்கி பெயர்'), 'Indian Overseas Bank (IOB)', isMobile: isMobile),
              _buildBankDetailRow(_t('Account Number', 'கணக்கு எண்'), '231602000022222', copyable: true, isMobile: isMobile, isMono: true),
              _buildBankDetailRow(_t('IFSC Code', 'IFSC குறியீடு'), 'IOBA0002316', copyable: true, isMobile: isMobile, isMono: true),
              _buildBankDetailRow(_t('Cheque Amount to Write', 'காசோலையில் எழுத வேண்டிய தொகை'), chequeAmtText, isMobile: isMobile, isLast: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBankDetailRow(
    String label,
    String value, {
    bool copyable = false,
    bool isMono = false,
    bool isLast = false,
    required bool isMobile,
  }) {
    final valueWidget = SelectableText(
      value,
      style: TextStyle(
        fontSize: isMobile ? 13 : 13.5,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF1E293B),
        fontFamily: isMono ? 'monospace' : null,
      ),
    );

    final copyButton = copyable
        ? IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF5D1712)),
            tooltip: 'Copy $label',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$label copied to clipboard'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          )
        : null;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(child: valueWidget),
                    if (copyButton != null) copyButton,
                  ],
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 155,
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                ),
                Expanded(child: valueWidget),
                if (copyButton != null) copyButton,
              ],
            ),
    );
  }
}
