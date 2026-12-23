import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import '../widgets/custom_dialog.dart';
import '../widgets/custom_dropdown_search.dart';
import '../../l10n/app_localizations.dart';

class PaymentRequestsContent extends StatefulWidget {
  final VoidCallback? onBackToDashboard;

  const PaymentRequestsContent({super.key, this.onBackToDashboard});

  @override
  State<PaymentRequestsContent> createState() => _PaymentRequestsContentState();
}

class _PaymentRequestsContentState extends State<PaymentRequestsContent> {
  bool _isLoading = true;
  List<dynamic> _requests = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse(ApiConfig.getPaymentRequests));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            _requests = data['data'];
          });
        }
      } else {
        debugPrint('Failed to load payment requests: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error fetching payment requests: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _approveRequest(int id) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Approval'),
        content: const Text('Are you sure you want to approve this payment request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Approve', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final response = await http.post(Uri.parse(ApiConfig.approvePaymentRequest(id)));
      if (response.statusCode == 200) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Success',
            message: 'Payment Request Approved',
            type: DialogType.success,
          );
        }
        _fetchRequests();
      }
    } catch (e) {
      debugPrint('Error approving: $e');
    }
  }

  Future<void> _rejectRequest(int id) async {
    const List<String> rejectReasons = [
      'Payment not received',
      'Incorrect payment amount',
      'Invalid or unclear payment receipt',
      'Transaction ID / Reference mismatch',
      'Duplicate payment submission',
      'Cheque bounced / invalid cheque details',
      'Others',
    ];
    String? selectedReason;
    final reasonCtrl = TextEditingController();
    String? errorText;
    final String? rejectReason = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.cancel_outlined, color: Colors.red, size: 22),
              SizedBox(width: 8),
              Text(
                'Confirm Rejection',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Are you sure you want to reject this payment request?',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                const Text.rich(
                  TextSpan(
                    text: 'Reject Reason ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                    children: [
                      TextSpan(text: '*', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                CustomDropdownSearch(
                  label: '',
                  hint: 'Select a reject reason',
                  dropdownItems: rejectReasons,
                  value: selectedReason,
                  height: 45,
                  onChanged: (val) {
                    setDialogState(() {
                      selectedReason = val;
                      errorText = null;
                    });
                  },
                ),
                if (selectedReason != 'Others' && errorText != null) ...[
                  const SizedBox(height: 6),
                  Text(errorText!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
                if (selectedReason == 'Others') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      label: const Text.rich(
                        TextSpan(
                          text: 'Custom Reject Reason ',
                          children: [
                            TextSpan(text: '*', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                      hintText: 'Enter reason for rejection',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      errorText: errorText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedReason == null || selectedReason!.isEmpty) {
                  setDialogState(() => errorText = 'Please select a reject reason');
                  return;
                }
                final String finalReason = selectedReason == 'Others' ? reasonCtrl.text.trim() : selectedReason!;
                if (finalReason.isEmpty) {
                  setDialogState(() => errorText = 'Please enter a reject reason');
                  return;
                }
                Navigator.pop(dialogCtx, finalReason);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Reject', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (rejectReason == null || rejectReason.isEmpty) return;

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.rejectPaymentRequest(id)),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'reject_reason': rejectReason}),
      );
      if (response.statusCode == 200) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Success',
            message: 'Payment Request Rejected',
            type: DialogType.success,
          );
        }
        _fetchRequests();
      }
    } catch (e) {
      debugPrint('Error rejecting: $e');
    }
  }

  void _viewReceipt(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No receipt image available.')),
      );
      return;
    }
    
    // Convert backend local path to URL
    String imageUrl = imagePath.replaceAll('\\', '/');
    if (!imageUrl.startsWith('/')) {
      imageUrl = '/$imageUrl';
    }
    imageUrl = '${ApiConfig.baseUrl}/assets$imageUrl';

    final bool isPdf = imageUrl.toLowerCase().endsWith('.pdf');
    final String fileName = imageUrl.split('/').last;

    if (isPdf) {
      showDialog(
        context: context,
        builder: (dialogCtx) => Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: SizedBox(
            width: 380,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                  ),
                  const Icon(Icons.picture_as_pdf, color: Colors.red, size: 64),
                  const SizedBox(height: 12),
                  const Text(
                    'PDF Payment Receipt',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    fileName,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (kIsWeb) ...[
                        ElevatedButton.icon(
                          onPressed: () async {
                            try {
                              final res = await http.get(Uri.parse(imageUrl));
                              if (res.statusCode == 200) {
                                openFileBytesInNewTab(res.bodyBytes, mimeType: 'application/pdf');
                              } else if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Failed to load PDF receipt.')),
                                );
                              }
                            } catch (_) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Failed to load PDF receipt.')),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: const Text('Open PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5D1712),
                            foregroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final res = await http.get(Uri.parse(imageUrl));
                            if (res.statusCode == 200) {
                              downloadFileBytes(res.bodyBytes, fileName, mimeType: 'application/pdf');
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Failed to download PDF receipt.')),
                              );
                            }
                          } catch (_) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Failed to download PDF receipt.')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.download, size: 18),
                        label: const Text('Download PDF'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text('Could not load image.'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (widget.onBackToDashboard != null) ...[
              InkWell(
                onTap: widget.onBackToDashboard,
                child: Text(AppLocalizations.of(context)?.dashboard ?? 'Dashboard', style: const TextStyle(color: Color(0xFF5D1712), fontSize: 14, fontWeight: FontWeight.w500)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text('/', style: TextStyle(color: Colors.grey, fontSize: 14)),
              ),
            ],
            Text(
              AppLocalizations.of(context)?.paymentRequests ?? 'Payment Requests',
              style: const TextStyle(
                color: Color(0xFF5D1712),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Table Section
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 2020, // Total width of all columns
                  child: Column(
                    children: [
                      Container(
                        color: const Color(0xFF2D1B18),
                        height: 48,
                        child: Row(
                          children: [
                            _buildHeaderCell(AppLocalizations.of(context)?.memberIdHeader ?? 'MEMBER ID', 140),
                            _buildHeaderCell(AppLocalizations.of(context)?.nameHeader?.toUpperCase() ?? 'NAME', 180),
                            _buildHeaderCell(AppLocalizations.of(context)?.actionsHeader?.toUpperCase() ?? 'ACTIONS', 180),
                            _buildHeaderCell(AppLocalizations.of(context)?.eventLabel?.toUpperCase() ?? 'EVENT', 180),
                            _buildHeaderCell(AppLocalizations.of(context)?.totalAmountHeader?.toUpperCase() ?? 'TOTAL AMOUNT', 120),
                            _buildHeaderCell(AppLocalizations.of(context)?.paidAmountHeader?.toUpperCase() ?? 'PAID AMOUNT', 120),
                            _buildHeaderCell('BALANCE AMOUNT', 140),
                            _buildHeaderCell(AppLocalizations.of(context)?.methodHeader?.toUpperCase() ?? 'METHOD', 120),
                            _buildHeaderCell('TRANSACTION ID', 180),
                            _buildHeaderCell(AppLocalizations.of(context)?.dateHeader?.toUpperCase() ?? 'DATE', 120),
                            _buildHeaderCell('STATUS', 120),
                            _buildHeaderCell('RECEIVER NAME', 180),
                            _buildHeaderCell('COLLECTED BY', 180, hasDivider: false),
                          ],
                        ),
                      ),
                      _isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(48.0),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : _requests.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(48.0),
                                  child: Center(child: Text(AppLocalizations.of(context)?.noPendingPaymentRequests ?? 'No pending payment requests.', style: const TextStyle(color: Colors.black54))),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _requests.length,
                                  separatorBuilder: (_, __) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final req = _requests[index];
                                    return _buildFullDataRow(index, req);
                                  },
                                ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCell(String label, double width, {bool hasDivider = true}) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        border: hasDivider ? const Border(right: BorderSide(color: Colors.white24, width: 1)) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildFullDataRow(int index, dynamic req) {
    return Container(
      height: 46,
      color: index % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
      child: Row(
        children: [
          _buildDataCell(req['Familymembershipid']?.toString() ?? '-', 140, isBlue: true),
          _buildDataCell(req['membername'] ?? req['Membername'] ?? '-', 180, isBold: true),
          _buildDataCell('', 180, child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _viewReceipt(req['receipt_image_path']),
                icon: Icon(
                  (req['receipt_image_path']?.toString().toLowerCase() ?? '').endsWith('.pdf')
                      ? Icons.picture_as_pdf
                      : Icons.receipt_long,
                  size: 18,
                ),
                color: (req['receipt_image_path']?.toString().toLowerCase() ?? '').endsWith('.pdf')
                    ? Colors.red
                    : Colors.blue,
                tooltip: 'View Receipt',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              IconButton(
                onPressed: () => _approveRequest(req['Id']),
                icon: const Icon(Icons.check_circle, size: 18),
                color: Colors.green,
                tooltip: 'Approve',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              IconButton(
                onPressed: () => _rejectRequest(req['Id']),
                icon: const Icon(Icons.cancel, size: 18),
                color: Colors.red,
                tooltip: 'Reject',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            ],
          )),
          _buildDataCell(req['EventName'] ?? req['eventname'] ?? '-', 180),
          _buildDataCell('₹${req['TaxAmount'] ?? req['Taxamount'] ?? req['taxamount'] ?? 0}', 120),
          _buildDataCell('₹${req['paidamount'] ?? 0}', 120),
          _buildDataCell('₹${req['balanceamount'] ?? req['dues'] ?? 0}', 140),
          _buildDataCell(
            (req['paymenttype'] == 'Bank' && (req['transfer_type'] ?? '').toString().trim().isNotEmpty)
                ? 'Bank (${req['transfer_type']})'
                : (req['paymenttype'] ?? '-'),
            120,
          ),
          _buildDataCell(req['transactionid'] ?? req['checkqueno'] ?? req['upitransactionid'] ?? req['cash_receipt_number'] ?? '-', 180),
          _buildDataCell(req['paymentdate'] ?? req['receiptdate'] ?? '-', 120),
          _buildDataCell(req['status'] ?? 'Pending', 120),
          _buildDataCell(req['receivedby'] ?? '-', 180),
          _buildDataCell(req['name'] ?? '-', 180, hasDivider: false),
        ],
      ),
    );
  }

  Widget _buildDataCell(String text, double width, {bool isBlue = false, bool isBold = false, bool hasDivider = true, Widget? child}) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        border: hasDivider ? Border(right: BorderSide(color: Colors.grey.shade200, width: 1)) : null,
      ),
      alignment: Alignment.center,
      child: child ?? Text(
        text,
        style: TextStyle(
          color: isBlue ? const Color(0xFF5D1712) : Colors.black87,
          fontWeight: isBlue || isBold ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
