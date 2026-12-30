import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/loading_spinner.dart';
import '../../utils/api_config.dart';
import '../widgets/pagination_widget.dart';
import '../../utils/notification_helper.dart';
import '../../l10n/app_localizations.dart';

class UpdateRequestsContent extends StatefulWidget {
  final VoidCallback? onBackToDashboard;
  final Function(int)? onCountUpdated;
  final String? globalSearchQuery;
  final dynamic userId;
  final int userRole;
  const UpdateRequestsContent({super.key, this.onBackToDashboard, this.onCountUpdated, this.globalSearchQuery, this.userId, this.userRole = 3});

  @override
  State<UpdateRequestsContent> createState() => _UpdateRequestsContentState();
}

class _UpdateRequestsContentState extends State<UpdateRequestsContent> {
  List<dynamic> _requests = [];
  bool _isLoading = true;
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchRequests() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/update-requests?user_id=${widget.userId}&role=${widget.userRole}'));
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['status'] == 'success') {
          setState(() {
            _requests = result['data'];
            _isLoading = false;
          });
          if (widget.onCountUpdated != null) {
            widget.onCountUpdated!(_requests.length);
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching update requests: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pagination logic
    int totalPages = (_requests.length / _itemsPerPage).ceil();
    if (totalPages == 0) totalPages = 1;

    int startIndex = (_currentPage - 1) * _itemsPerPage;
    int endIndex = startIndex + _itemsPerPage;
    if (endIndex > _requests.length) endIndex = _requests.length;

    List<dynamic> currentPageData = _requests.isNotEmpty 
        ? _requests.sublist(startIndex, endIndex) 
        : [];

    final isMobile = MediaQuery.of(context).size.width < 700;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumb & Title
          Row(
            children: [
              InkWell(
                onTap: widget.onBackToDashboard,
                child: Text(AppLocalizations.of(context)?.dashboard ?? 'Dashboard', style: const TextStyle(color: Color(0xFF5D1712), fontSize: 14, fontWeight: FontWeight.w500)),
              ),
              Text(" / ${AppLocalizations.of(context)?.memberUpdateRequestsTitle ?? 'Member Update Requests'}", style: const TextStyle(color: Colors.black45, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: const Row(
              children: [
                Icon(Icons.edit_note, size: 18, color: Color(0xFFB45309)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Existing Member Profile Update Requests • Changes requested by already registered members',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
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
              child: Column(
                children: [
                  RawScrollbar(
                    controller: _horizontalScrollController,
                    thumbVisibility: true,
                    thickness: 5,
                    radius: const Radius.circular(8),
                    thumbColor: const Color(0xFF5D1712).withOpacity(0.4),
                    trackVisibility: true,
                    trackColor: const Color(0x0F5D1712),
                    trackRadius: const Radius.circular(8),
                    padding: const EdgeInsets.only(bottom: 2),
                    child: SingleChildScrollView(
                      controller: _horizontalScrollController,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: 1410, // 1260 + 150 for Request Type column
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                          children: [
                            Container(
                              color: const Color(0xFF2D1B18),
                              height: 48,
                              child: Row(
                                children: [
                                  _buildHeaderCell(AppLocalizations.of(context)?.sNo.toUpperCase() ?? 'S.NO', 60),
                                  _buildHeaderCell('REQUEST TYPE', 150),
                                  _buildHeaderCell(AppLocalizations.of(context)?.memberNameHeader ?? 'MEMBER NAME', 180),
                                   _buildHeaderCell(AppLocalizations.of(context)?.actionHeader.toUpperCase() ?? 'ACTION', 180),
                                  _buildHeaderCell(AppLocalizations.of(context)?.familyHeadHeader ?? 'FAMILY HEAD', 180),
                                  _buildHeaderCell(AppLocalizations.of(context)?.memberIdHeader ?? 'MEMBER ID', 140),
                                  _buildHeaderCell(AppLocalizations.of(context)?.districtHeader ?? 'DISTRICT', 130),
                                  _buildHeaderCell(AppLocalizations.of(context)?.talukHeader ?? 'TALUK', 130),
                                  _buildHeaderCell(AppLocalizations.of(context)?.panchayatHeader ?? 'PANCHAYAT', 130),
                                   _buildHeaderCell(AppLocalizations.of(context)?.villageUpperHeader ?? 'VILLAGE', 130, hasDivider: false),
                                ],
                              ),
                            ),
                            _isLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(48.0),
                                    child: Center(child: LoadingSpinner(message: 'Loading requests...')),
                                  )
                                  : _requests.isEmpty
                                      ? Padding(
                                          padding: const EdgeInsets.all(48.0),
                                          child: Center(child: Text(AppLocalizations.of(context)?.noPendingUpdateRequests ?? 'No pending update requests.', style: const TextStyle(color: Colors.black54))),
                                        )
                                    : Column(
                                        children: [
                                          for (int index = 0; index < currentPageData.length; index++) ...[
                                            if (index > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                                            _buildFullDataRow(index, currentPageData[index], startIndex),
                                          ],
                                        ],
                                      ),
                          ],
                        ),
                        ),
                      ),
                    ),
                  ),
                  ],
                ),
              ),
            ),
          // Pagination
          if (!_isLoading && _requests.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.black12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Showing page $_currentPage of $totalPages', style: const TextStyle(color: Colors.black45, fontSize: 12)),
                    PaginationWidget(
                      currentPage: _currentPage,
                      totalPages: totalPages,
                      onPageChanged: (page) => setState(() => _currentPage = page),
                    ),
                ],
              ),
            ),
        ],
      ),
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

  Widget _buildFullDataRow(int index, dynamic req, int startIndex) {
    return Container(
      height: 46,
      color: index % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
      child: Row(
        children: [
          _buildDataCell((startIndex + index + 1).toString(), 60),
          _buildDataCell(
            '',
            150,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFE082)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_note, size: 14, color: Color(0xFFB45309)),
                  SizedBox(width: 4),
                  Text(
                    'Profile Update',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                  ),
                ],
              ),
            ),
          ),
          _buildDataCell(req['Name'] ?? '-', 180, isBold: true),
          _buildDataCell('', 180, child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showRequestDetails(req),
                icon: const Icon(Icons.visibility, size: 18),
                color: const Color(0xFF5D1712),
                tooltip: 'View Details',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              IconButton(
                onPressed: () => _handleApprove(
                  req['request_id'] ?? req['Id'] ?? req['id'] ?? 0,
                  req['Name'] ?? req['head_name'],
                ),
                icon: const Icon(Icons.check_circle, size: 18),
                color: Colors.green,
                tooltip: 'Approve',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              IconButton(
                onPressed: () => _handleReject(
                  req['request_id'] ?? req['Id'] ?? req['id'] ?? 0,
                  req['Name'] ?? req['head_name'],
                ),
                icon: const Icon(Icons.cancel, size: 18),
                color: Colors.red,
                tooltip: 'Reject',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            ],
          )),
          _buildDataCell(req['head_name'] ?? '-', 180),
          _buildDataCell(req['Familymembershipid'] ?? '-', 140, isBlue: true),
          _buildDataCell(req['District'] ?? '-', 130),
          _buildDataCell(req['Taluk'] ?? '-', 130),
          _buildDataCell(req['Panchayat'] ?? '-', 130),
          _buildDataCell(req['Village'] ?? '-', 130, hasDivider: false),
        ],
      ),
    );
  }

  Future<void> _handleApprove(int requestId, [String? memberName]) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Approve Update Request',
          style: TextStyle(color: Color(0xFF5D1712), fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Text(
          memberName != null && memberName.isNotEmpty
              ? 'Are you sure you want to approve the update request for $memberName?'
              : 'Are you sure you want to approve this member update request?',
          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              AppLocalizations.of(context)?.cancelDialogBtn ?? 'Cancel',
              style: const TextStyle(color: Colors.black54),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.approveUpdateRequest(requestId)),
      );
      if (response.statusCode == 200) {
        if (mounted) {
          NotificationHelper.showSuccess(context, 'Request approved successfully');
          _fetchRequests();
        }
      } else {
        if (mounted) {
          NotificationHelper.showError(context, 'Failed to approve request: ${response.body}');
        }
      }
    } catch (e) {
      debugPrint('Error approving request: $e');
    }
  }

  Future<void> _handleReject(int requestId, [String? memberName]) async {
    final TextEditingController reasonController = TextEditingController();
    String selectedReason = 'Incomplete / Incorrect Member Details';
    final List<String> rejectReasons = [
      'Incomplete / Incorrect Member Details',
      'Invalid Document or Proof Attached',
      'Duplicate Request',
      'Unverified Contact Information',
      'Address Mismatch',
      'Other (Specify Reason)',
    ];

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            'Reject Update Request',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memberName != null && memberName.isNotEmpty
                      ? 'Are you sure you want to not approve the update request for $memberName?'
                      : 'Are you sure you want to not approve this member update request?',
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reason for Rejection:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedReason,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: rejectReasons.map((reason) {
                    return DropdownMenuItem<String>(
                      value: reason,
                      child: Text(reason, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() {
                        selectedReason = val;
                      });
                    }
                  },
                ),
                if (selectedReason == 'Other (Specify Reason)') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    maxLines: 3,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Enter specific reason for rejection...',
                      hintStyle: const TextStyle(fontSize: 13, color: Colors.black38),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                AppLocalizations.of(context)?.cancelDialogBtn ?? 'Cancel',
                style: const TextStyle(color: Colors.black54),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final String finalReason = selectedReason == 'Other (Specify Reason)'
        ? (reasonController.text.trim().isNotEmpty ? reasonController.text.trim() : 'Other')
        : selectedReason;

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.rejectUpdateRequest(requestId)),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'reject_reason': finalReason}),
      );
      if (response.statusCode == 200) {
        if (mounted) {
          NotificationHelper.showSuccess(context, 'Request rejected successfully');
          _fetchRequests();
        }
      } else {
        if (mounted) {
          NotificationHelper.showError(context, 'Failed to reject request: ${response.body}');
        }
      }
    } catch (e) {
      debugPrint('Error rejecting request: $e');
    }
  }


  void _showRequestDetails(dynamic req) {
    showDialog(
      context: context,
      builder: (context) {
        final rawExisting = Map<String, dynamic>.from(req);
        final data = Map<String, dynamic>.from(req);
        
        // Extract updated_data
        final updatedDataRaw = data['updated_data'];
        Map<String, dynamic> updatedDataMap = {};
        if (updatedDataRaw != null) {
          if (updatedDataRaw is String) {
            try {
              updatedDataMap = json.decode(updatedDataRaw);
            } catch (e) {
              debugPrint('Error decoding updated_data: $e');
            }
          } else if (updatedDataRaw is Map) {
            updatedDataMap = Map<String, dynamic>.from(updatedDataRaw);
          }
        }

        // Internal system fields to hide
        final systemFields = [
          'id', 'request_id', 'status', 'familymembershipid', 'existfamilyid',
          'memberrole', 'role', 'approvedstatus', 'isshow', 'created_at',
          'password', 'coordinator_id', 'coordinator_two_id', 'aadharnumber',
          'aadhar_hash', 'assigned_areas_count', 'state_id', 'updated_at',
          'fcm_token', 'last_login', 'is_disabled', 'disabled_reason',
          'can_scan_attendance', 'is_privilege', 'temple_id',
          'mobile_country_code', 'whatsapp_country_code', 'user_id',
          'blood_group_donor', 'from_date', 'to_date', 'image',
          'is_profile_published', 'profile_publish_comments',
        ];

        // Remove empty, very large base64 strings, and system fields
        data.removeWhere((k, v) => 
            v == null || 
            v.toString().isEmpty || 
            k.toLowerCase().contains('image') || 
            k.toLowerCase().contains('cert') || 
            k == 'updated_data' ||
            systemFields.contains(k.toLowerCase()) ||
            v.toString().length > 150);
        
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            width: 600,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: const BoxDecoration(
                    color: const Color(0xFF2D1B18),
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Update Request Details', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Member Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF5D1712))),
                        const SizedBox(height: 16),
                        ...data.entries.map((e) {
                          final key = e.key.toLowerCase();
                          final Map<String, String> memberInfoLabels = {
                            'specialization': 'SPECIALIZATION',
                            'qualifications': 'QUALIFICATIONS',
                            'workplace': 'CURRENT WORKPLACE',
                            'experience_years': 'EXPERIENCE (YEARS)',
                            'bio_summary': 'BIO / SUMMARY',
                          };
                          final formattedKey = memberInfoLabels[key] ?? e.key.replaceAll(RegExp(r'(?<=[a-z])[A-Z]'), r' $0').replaceAll('_', ' ').toUpperCase();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    formattedKey,
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54, fontSize: 13),
                                  ),
                                ),
                                const Text(':', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    e.value.toString(),
                                    style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        
                        if (updatedDataMap.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),
                          const Text('Requested Updates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange)),
                          const SizedBox(height: 4),
                          const Text(
                            'Review the current value and requested new value for each changed field:',
                            style: TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                          const SizedBox(height: 14),
                          ...updatedDataMap.entries.map((e) {
                            final key = e.key.toLowerCase();
                            const hiddenUpdateKeys = {
                              'user_id',
                              'role',
                              'mobile_country_code',
                              'whatsapp_country_code',
                              'actor_id',
                              'actor_role',
                              'actor_name',
                              'data_verified',
                              'data_verified_by',
                              'data_verified_at',
                              'exist_family_id',
                              'is_show',
                              'isshow',
                              'request_id',
                              'status',
                              'created_at',
                              'updated_at',
                              'fcm_token',
                            };
                            if (hiddenUpdateKeys.contains(key)) {
                              return const SizedBox.shrink();
                            }
                            // Skip base64 or excessively large dumps
                            if (e.value.toString().startsWith('data:image') || e.value.toString().length > 3000) {
                              return const SizedBox.shrink();
                            }
                            final isImageField = key == 'member_image' || key == 'community_cert';
                            const Map<String, String> friendlyLabels = {
                              'name': 'Name',
                              'phone': 'Mobile Number',
                              'whatsapp': 'WhatsApp Number',
                              'email': 'Email Address',
                              'dob': 'Date of Birth',
                              'gender': 'Gender',
                              'blood_group': 'Blood Group',
                              'married': 'Marital Status',
                              'alive_status': 'Alive Status',
                              'relationship': 'Relationship',
                              'valuvu': 'Valuvu',
                              'thottam': 'Thottam',
                              'kulam': 'Kulam',
                              'education': 'Education',
                              'profession': 'Profession',
                              'business': 'Business',
                              'business_website': 'Business Website',
                              'district': 'Native District',
                              'taluk': 'Native Taluk',
                              'panchayat': 'Native Panchayat',
                              'village': 'Native Village',
                              'street': 'Door No & Street Name',
                              'door_no': 'Door Number',
                              'pincode': 'Native PIN Code',
                              'cur_address_type': 'Current Address Type',
                              'cur_state': 'Current State',
                              'cur_district': 'Current District',
                              'cur_taluk': 'Current Taluk',
                              'cur_panchayat': 'Current Panchayat',
                              'cur_village': 'Current Village',
                              'cur_street': 'Current Street',
                              'cur_door_no': 'Current Door No',
                              'cur_pincode': 'Current PIN Code',
                              'nri_country': 'NRI Country',
                              'nri_state': 'NRI State',
                              'nri_city': 'NRI City',
                              'nri_zip': 'NRI Postal Code',
                              'nri_full_address': 'NRI Full Address',
                              'husband_name': 'Husband Name',
                              'husband_dob': 'Husband DOB',
                              'husband_mobile': 'Husband Mobile',
                              'husband_kulam': 'Husband Kulam',
                              'member_image': 'Passport Photo',
                              'community_cert': 'Community Certificate',
                              'specialization': 'Medical Specialization',
                              'qualifications': 'Education & Qualifications',
                              'workplace': 'Current Workplace',
                              'experience_years': 'Experience (Years)',
                              'bio_summary': 'Bio / Summary',
                              'is_profile_published': 'Publish in Directory',
                              'profile_publish_comments': 'Comments / Reason',
                            };
                            const Map<String, String> dbColumnMap = {
                              'name': 'Name',
                              'phone': 'Phonenumber',
                              'whatsapp': 'Whatsappnumber',
                              'email': 'Email',
                              'dob': 'Dob',
                              'gender': 'Gender',
                              'blood_group': 'Bloodgroup',
                              'married': 'Married',
                              'alive_status': 'is_dead',
                              'relationship': 'MemberRole',
                              'valuvu': 'Valuvu',
                              'thottam': 'Thottam',
                              'kulam': 'Kulam',
                              'education': 'Education',
                              'profession': 'Profession',
                              'business': 'Business',
                              'business_website': 'BusinessWebsite',
                              'district': 'District',
                              'taluk': 'Taluk',
                              'panchayat': 'Panchayat',
                              'village': 'Village',
                              'street': 'Street',
                              'door_no': 'Doornumber',
                              'pincode': 'Pincode',
                              'cur_address_type': 'Curaddresstype',
                              'cur_state': 'Curstate',
                              'cur_district': 'Curdistrict',
                              'cur_taluk': 'Curtaluk',
                              'cur_panchayat': 'Curpanchayat',
                              'cur_village': 'Curvillage',
                              'cur_street': 'Curstreet',
                              'cur_door_no': 'Curdoorno',
                              'cur_pincode': 'Curpincode',
                              'nri_country': 'Curnricountry',
                              'nri_state': 'Curnristate',
                              'nri_city': 'Curnricity',
                              'nri_zip': 'Curnrizip',
                              'nri_full_address': 'Curnrifulladdress',
                              'husband_name': 'husband_name',
                              'husband_dob': 'husband_dob',
                              'husband_mobile': 'husband_mobile',
                              'husband_kulam': 'husband_kulam',
                              'is_profile_published': 'is_profile_published',
                              'profile_publish_comments': 'profile_publish_comments',
                              'specialization': 'specialization',
                              'qualifications': 'qualifications',
                              'workplace': 'workplace',
                              'experience_years': 'experience_years',
                              'bio_summary': 'bio_summary',
                            };
                            final formattedKey = e.key.replaceAll(RegExp(r'(?<=[a-z])[A-Z]'), r' $0').replaceAll('_', ' ');
                            final labelText = friendlyLabels[key] ??
                                (formattedKey.isNotEmpty
                                    ? formattedKey[0].toUpperCase() + formattedKey.substring(1)
                                    : e.key);

                            String formatFieldVal(dynamic raw) {
                              if (raw == null) return '-';
                              final s = raw.toString().trim();
                              if (s.isEmpty || s.toLowerCase() == 'null') return '-';
                              if (key == 'is_profile_published') {
                                return (s.toLowerCase() == 'true' || s == '1' || s.toLowerCase() == 'yes') ? 'Yes' : 'No';
                              }
                              if (key == 'alive_status') {
                                if (s.toLowerCase() == 'true' || s == '1' || s.toLowerCase() == 'deceased') return 'Deceased';
                                if (s.toLowerCase() == 'false' || s == '0' || s.toLowerCase() == 'alive') return 'Alive';
                              }
                              if (key == 'dob' || key == 'husband_dob') {
                                return s.contains('T') ? s.split('T').first : s;
                              }
                              return s;
                            }

                            final dbCol = dbColumnMap[key];
                            final oldVal = dbCol != null
                                ? formatFieldVal(rawExisting[dbCol] ?? rawExisting[dbCol.toLowerCase()] ?? rawExisting[key])
                                : '-';
                            final displayVal = formatFieldVal(e.value);

                            if (!isImageField && oldVal != '-' && oldVal == displayVal) {
                              return const SizedBox.shrink();
                            }
                            if (isImageField && e.value.toString().isNotEmpty) {
                              final fileVal = e.value.toString();
                              final isPdf = fileVal.toLowerCase().endsWith('.pdf');
                              final fileUrl = '${ApiConfig.baseUrl}/assets/uploads/$fileVal';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      labelText,
                                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54, fontSize: 13),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.orange, width: 2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: isPdf
                                          ? InkWell(
                                              onTap: () async {
                                                final uri = Uri.parse(fileUrl);
                                                if (await canLaunchUrl(uri)) {
                                                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                                                }
                                              },
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.all(12),
                                                color: Colors.grey.shade50,
                                                child: Row(
                                                  children: [
                                                    const Icon(Icons.picture_as_pdf, color: Colors.red, size: 36),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(fileVal, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                          const SizedBox(height: 2),
                                                          const Text('Click to view / download document', style: TextStyle(fontSize: 11, color: Colors.blueAccent)),
                                                        ],
                                                      ),
                                                    ),
                                                    const Icon(Icons.open_in_new, size: 18, color: Colors.grey),
                                                  ],
                                                ),
                                              ),
                                            )
                                          : GestureDetector(
                                              onTap: () {
                                                showDialog(
                                                  context: context,
                                                  builder: (context) => Dialog(
                                                    backgroundColor: Colors.transparent,
                                                    insetPadding: const EdgeInsets.all(16),
                                                    child: Stack(
                                                      alignment: Alignment.center,
                                                      children: [
                                                        InteractiveViewer(
                                                          panEnabled: true,
                                                          minScale: 0.5,
                                                          maxScale: 4,
                                                          child: Image.network(fileUrl, fit: BoxFit.contain),
                                                        ),
                                                        Positioned(
                                                          top: 0,
                                                          right: 0,
                                                          child: IconButton(
                                                            icon: const Icon(Icons.close, color: Colors.white, size: 32),
                                                            onPressed: () => Navigator.pop(context),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(6),
                                                child: Image.network(
                                                  fileUrl,
                                                  height: 160,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (ctx, err, st) => Container(
                                                    height: 80,
                                                    color: Colors.grey.shade100,
                                                    child: Center(
                                                      child: Text('Image: ${e.value}', style: const TextStyle(color: Colors.orange, fontSize: 12)),
                                                    ),
                                                  ),
                                                  loadingBuilder: (ctx, child, progress) {
                                                    if (progress == null) return child;
                                                    return const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()));
                                                  },
                                                ),
                                              ),
                                            ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(isPdf ? 'New document uploaded' : 'New image uploaded', style: TextStyle(color: Colors.orange.shade700, fontSize: 11, fontStyle: FontStyle.italic)),
                                  ],
                                ),
                              );
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBF7),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE6D5C3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    labelText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF5D1712),
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'Current: $oldVal',
                                          style: const TextStyle(
                                            color: Color(0xFF475569),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.arrow_forward, size: 15, color: Color(0xFF64748B)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFA7F3D0)),
                                        ),
                                        child: Text(
                                          'New: $displayVal',
                                          style: const TextStyle(
                                            color: Color(0xFF047857),
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D1712),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        child: const Text('CLOSE', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
