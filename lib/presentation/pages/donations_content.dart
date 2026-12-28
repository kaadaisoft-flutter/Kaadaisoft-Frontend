import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../widgets/loading_spinner.dart';
import '../widgets/donation_form.dart';

class DonationsContent extends StatefulWidget {
  final dynamic userId;
  final int? role;

  const DonationsContent({super.key, this.userId, this.role});

  @override
  State<DonationsContent> createState() => _DonationsContentState();
}

class _DonationsContentState extends State<DonationsContent> {
  static const Color _primaryBrown = Color(0xFF5D1712);
  static const Color _darkBrown = Color(0xFF2D1B18);

  bool _isLoading = true;
  String _error = '';
  Map<String, dynamic> _memberData = {};
  List<dynamic> _donations = [];
  double _approvedTotal = 0;
  double _pendingTotal = 0;

  @override
  void initState() {
    super.initState();
    _fetchDonations();
  }

  Future<void> _fetchDonations() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });
    try {
      final res = await http.get(Uri.parse(ApiConfig.myDonations(widget.userId)));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final summary = (body['summary'] is Map) ? Map<String, dynamic>.from(body['summary']) : <String, dynamic>{};
        if (mounted) {
          setState(() {
            _memberData = body['member'] is Map ? Map<String, dynamic>.from(body['member']) : {};
            _donations = List<dynamic>.from(body['data'] ?? []);
            _approvedTotal = double.tryParse((summary['approved_total'] ?? 0).toString()) ?? 0;
            _pendingTotal = double.tryParse((summary['pending_total'] ?? 0).toString()) ?? 0;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() { _error = 'Failed to load donations (${res.statusCode})'; _isLoading = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _error = 'Connection error: $e'; _isLoading = false; });
    }
  }

  void _openDonationDialog() {
    final isMobile = MediaQuery.of(context).size.width < 800;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: isMobile ? 12 : 20),
        child: Container(
          width: 960,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
          child: DonationForm(
            memberData: _memberData,
            onDonationSuccess: _fetchDonations,
          ),
        ),
      ),
    );
  }

  String _formatPaymentDetails(Map<String, dynamic> d) {
    final method = (d['payment_method'] ?? '-').toString();
    final bank = (d['bank_name'] ?? '').toString().trim();
    final tType = (d['transfer_type'] ?? '').toString().trim();
    final txn = (d['transaction_id'] ?? '').toString().trim();
    final chq = (d['check_no'] ?? '').toString().trim();
    final upi = (d['upi_id'] ?? '').toString().trim();
    final cashRn = (d['cash_receipt_number'] ?? '').toString().trim();

    final parts = <String>[method.toUpperCase()];
    if (tType.isNotEmpty) parts.add('($tType)');
    if (bank.isNotEmpty) parts.add('• $bank');
    if (txn.isNotEmpty) parts.add('• UTR: $txn');
    if (chq.isNotEmpty) parts.add('• Chq: $chq');
    if (upi.isNotEmpty) parts.add('• UPI: $upi');
    if (cashRn.isNotEmpty) parts.add('• Receipt: $cashRn');
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final isTa = Localizations.localeOf(context).languageCode == 'ta';
    final isMobile = MediaQuery.of(context).size.width < 800;

    if (_isLoading) return const LoadingSpinner(message: 'Loading donations...');
    if (_error.isNotEmpty) {
      return Center(child: Text(_error, style: const TextStyle(color: Colors.red)));
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTa ? 'எனது நன்கொடைகள்' : 'My Donations',
                    style: TextStyle(fontSize: isMobile ? 20 : 24, fontWeight: FontWeight.bold, color: _darkBrown),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isTa ? 'சமூக நலனுக்கு உங்கள் விருப்பத் தொகையை நன்கொடையாக வழங்கலாம்.' : 'Contribute voluntarily to community causes and track approval status.',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _openDonationDialog,
                icon: const Icon(Icons.add, size: 18),
                label: Text(isTa ? 'நன்கொடை அளிக்கவும்' : 'Make a Donation', style: const TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBrown,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (isMobile)
            Column(
              children: [
                _statCard(isTa ? 'அங்கீகரிக்கப்பட்ட நன்கொடைகள்' : 'Approved Donations', '₹${_approvedTotal.toStringAsFixed(0)}', Icons.verified_outlined, Colors.green.shade700),
                const SizedBox(height: 10),
                _statCard(isTa ? 'ஒப்புதலுக்கு நிலுவையில்' : 'Pending Approval', '₹${_pendingTotal.toStringAsFixed(0)}', Icons.hourglass_top_rounded, Colors.orange.shade800),
                const SizedBox(height: 10),
                _statCard(isTa ? 'மொத்த நன்கொடைகள்' : 'Total Donations', '${_donations.length}', Icons.volunteer_activism_outlined, _primaryBrown),
              ],
            )
          else
            Row(
              children: [
                Expanded(child: _statCard(isTa ? 'அங்கீகரிக்கப்பட்ட நன்கொடைகள்' : 'Approved Donations', '₹${_approvedTotal.toStringAsFixed(0)}', Icons.verified_outlined, Colors.green.shade700)),
                const SizedBox(width: 14),
                Expanded(child: _statCard(isTa ? 'ஒப்புதலுக்கு நிலுவையில்' : 'Pending Approval', '₹${_pendingTotal.toStringAsFixed(0)}', Icons.hourglass_top_rounded, Colors.orange.shade800)),
                const SizedBox(width: 14),
                Expanded(child: _statCard(isTa ? 'மொத்த நன்கொடைகள்' : 'Total Donations', '${_donations.length}', Icons.volunteer_activism_outlined, _primaryBrown)),
              ],
            ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black12),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 20, vertical: 14),
                  decoration: const BoxDecoration(
                    color: _darkBrown,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.volunteer_activism, color: Colors.white70, size: 18),
                          const SizedBox(width: 8),
                          Text(isTa ? 'நன்கொடை வரலாறு' : 'My Donation History', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                        child: Text('${_donations.length} record(s)', style: const TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                if (_donations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(36),
                    child: Center(
                      child: Text(
                        isTa ? 'நன்கொடை பதிவுகள் இல்லை.' : 'No donations yet. Click "Make a Donation" to contribute.',
                        style: const TextStyle(color: Colors.black45),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 10 : 16),
                    child: Column(
                      children: _donations.map((raw) => _buildDonationCard(Map<String, dynamic>.from(raw as Map), isMobile)).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonationCard(Map<String, dynamic> d, bool isMobile) {
    final statusLower = (d['approval_status'] ?? 'Pending').toString().toLowerCase().trim();
    final isApproved = statusLower == 'approved';
    final isRejected = statusLower == 'rejected';
    final Color accent = isApproved ? Colors.green.shade700 : (isRejected ? Colors.red.shade700 : Colors.orange.shade800);
    final Color bg = isApproved ? Colors.green.shade50 : (isRejected ? Colors.red.shade50 : Colors.orange.shade50);
    final String badgeText = isApproved ? 'APPROVED' : (isRejected ? 'REJECTED' : 'UNDER REVIEW');
    final amt = double.tryParse((d['amount'] ?? 0).toString()) ?? 0;
    final purpose = (d['purpose'] ?? 'General Fund').toString();
    final date = (d['payment_date'] ?? '-').toString();
    final receiver = (d['received_by'] ?? '-').toString();
    final rejectReason = (d['reject_reason'] ?? '').toString().trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: accent, width: 4))),
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _primaryBrown.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(purpose.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _primaryBrown)),
                        ),
                        const SizedBox(height: 6),
                        Text('₹${amt.toStringAsFixed(0)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: accent)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withValues(alpha: 0.35))),
                    child: Text(badgeText, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('$date • ${_formatPaymentDetails(d)} • Receiver: $receiver', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              if (isRejected && rejectReason.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Rejection Reason: $rejectReason', style: TextStyle(fontSize: 12, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
