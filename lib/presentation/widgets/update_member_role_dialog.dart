import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import 'custom_dialog.dart';
import 'custom_dropdown_search.dart';

class UpdateMemberRoleDialog extends StatefulWidget {
  final dynamic targetMemberId;
  final String familyId;
  final String memberName;
  final String mobile;
  final int currentRole;
  final dynamic requesterId;
  final int requesterRole;

  const UpdateMemberRoleDialog({
    super.key,
    required this.targetMemberId,
    required this.familyId,
    required this.memberName,
    required this.mobile,
    required this.currentRole,
    required this.requesterId,
    required this.requesterRole,
  });

  /// Opens the dialog and returns the newly saved role (`1`, `2`, or `3`), or `null` if cancelled.
  static Future<int?> show(
    BuildContext context, {
    required dynamic targetMemberId,
    required String familyId,
    required String memberName,
    required String mobile,
    required int currentRole,
    required dynamic requesterId,
    required int requesterRole,
  }) {
    return showDialog<int?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateMemberRoleDialog(
        targetMemberId: targetMemberId,
        familyId: familyId,
        memberName: memberName,
        mobile: mobile,
        currentRole: currentRole,
        requesterId: requesterId,
        requesterRole: requesterRole,
      ),
    );
  }

  @override
  State<UpdateMemberRoleDialog> createState() => _UpdateMemberRoleDialogState();
}

class _UpdateMemberRoleDialogState extends State<UpdateMemberRoleDialog> {
  static const Color _darkBrown = Color(0xFF33201C);
  static const Color _primaryBrown = Color(0xFF5D1712);
  static const Color _gold = Color(0xFFC49A3C);
  static const Color _managerPurple = Color(0xFF6A1B9A);

  late int _normalizedInitialRole;
  late int _selectedRole;
  bool _isSaving = false;
  final ScrollController _scrollController = ScrollController();

  // Coordinator village assignment state
  bool _isLoadingExistingVillages = false;
  List<Map<String, dynamic>> _existingVillages = [];
  final List<Map<String, dynamic>> _removedVillages = [];

  List<String> _districts = [];
  List<String> _taluks = [];
  List<String> _panchayats = [];
  List<Map<String, dynamic>> _availableVillages = [];

  String? _selectedDistrict;
  String? _selectedTaluk;
  String? _selectedPanchayat;
  final List<String> _selectedNewVillages = [];

  bool _isLoadingDistricts = false;
  bool _isLoadingTaluks = false;
  bool _isLoadingPanchayats = false;
  bool _isLoadingVillages = false;

  @override
  void initState() {
    super.initState();
    _normalizedInitialRole = (widget.currentRole == 1 || widget.currentRole == 4)
        ? 1
        : (widget.currentRole == 2 ? 2 : 3);
    _selectedRole = _normalizedInitialRole;

    _fetchDistricts();
    if (widget.familyId.trim().isNotEmpty && widget.familyId != 'N/A') {
      _fetchExistingVillages();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _fetchExistingVillages() async {
    setState(() => _isLoadingExistingVillages = true);
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/coordinator-villages/${Uri.encodeComponent(widget.familyId.trim())}'),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['data'] as List?) ?? [];
        if (mounted) {
          setState(() {
            _existingVillages = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingExistingVillages = false);
    }
  }

  Future<void> _fetchDistricts() async {
    setState(() => _isLoadingDistricts = true);
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _districts = List<String>.from(data['data'] ?? []);
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingDistricts = false);
    }
  }

  Future<void> _fetchTaluks(String district) async {
    setState(() {
      _isLoadingTaluks = true;
      _taluks = [];
      _panchayats = [];
      _availableVillages = [];
      _selectedTaluk = null;
      _selectedPanchayat = null;
      _selectedNewVillages.clear();
    });
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/${Uri.encodeComponent(district)}'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _taluks = List<String>.from(data['data'] ?? []);
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingTaluks = false);
    }
  }

  Future<void> _fetchPanchayats(String taluk) async {
    setState(() {
      _isLoadingPanchayats = true;
      _panchayats = [];
      _availableVillages = [];
      _selectedPanchayat = null;
      _selectedNewVillages.clear();
    });
    try {
      final distQuery = (_selectedDistrict != null && _selectedDistrict!.isNotEmpty)
          ? '?district=${Uri.encodeComponent(_selectedDistrict!)}'
          : '';
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/panchayats/${Uri.encodeComponent(taluk)}$distQuery'),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _panchayats = List<String>.from(data['data'] ?? []);
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingPanchayats = false);
    }
  }

  Future<void> _fetchVillagesForPanchayat(String panchayat) async {
    if (_selectedDistrict == null || _selectedTaluk == null) return;
    setState(() {
      _isLoadingVillages = true;
      _availableVillages = [];
      _selectedNewVillages.clear();
    });
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/api/villages-assign/${Uri.encodeComponent(panchayat)}'
        '?district=${Uri.encodeComponent(_selectedDistrict!)}&taluk=${Uri.encodeComponent(_selectedTaluk!)}',
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['data'] as List?) ?? [];
        if (mounted) {
          setState(() {
            _availableVillages = list.map((v) {
              final vName = (v['village_name'] ?? v['Village'] ?? '').toString().trim();
              final alreadyMine = _existingVillages.any((ev) =>
                  (ev['village_name']?.toString().trim().toLowerCase() ?? '') == vName.toLowerCase() &&
                  (ev['panchayat_name']?.toString().trim().toLowerCase() ?? '') == panchayat.trim().toLowerCase());
              final rawFull = v['is_full'];
              final bool fullFlag = rawFull == 1 || rawFull == true || rawFull?.toString() == '1';
              return {
                'name': vName,
                'is_full': fullFlag && !alreadyMine,
                'already_mine': alreadyMine,
              };
            }).where((v) => (v['name'] as String).isNotEmpty).toList();
          });
          _scrollToBottomSoon();
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingVillages = false);
    }
  }

  Future<void> _promptAddNewVillage(bool isTa) async {
    if (_selectedDistrict == null || _selectedTaluk == null || _selectedPanchayat == null) return;
    final ctrl = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          isTa ? 'புதிய கிராமத்தைச் சேர்க்க' : 'Add New Village',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBrown),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_selectedDistrict!} > ${_selectedTaluk!} > ${_selectedPanchayat!}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: isTa ? 'கிராமத்தின் பெயர்' : 'Village Name',
                hintText: isTa ? 'கிராமத்தின் பெயரை உள்ளிடவும்' : 'Enter village name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isTa ? 'ரத்து செய்' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              try {
                final res = await http.post(
                  Uri.parse('${ApiConfig.baseUrl}/api/add-village'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({
                    'district': _selectedDistrict,
                    'taluk': _selectedTaluk,
                    'panchayat': _selectedPanchayat,
                    'village_name': name,
                  }),
                );
                if (res.statusCode == 200 && ctx.mounted) {
                  Navigator.pop(ctx, true);
                }
              } catch (_) {}
            },
            child: Text(isTa ? 'சேர்' : 'Add'),
          ),
        ],
      ),
    );
    if (added == true && _selectedPanchayat != null) {
      await _fetchVillagesForPanchayat(_selectedPanchayat!);
    }
  }

  int get _totalCoordinatorVillages => _existingVillages.length + _selectedNewVillages.length;

  bool get _hasEffectiveChange {
    if (_selectedRole != _normalizedInitialRole) return true;
    if (_selectedRole == 2 && (_removedVillages.isNotEmpty || _selectedNewVillages.isNotEmpty)) {
      return true;
    }
    return false;
  }

  String _roleLabel(int role, bool isTa) {
    if (role == 1 || role == 4) return isTa ? 'மேலாளர்' : 'Manager';
    if (role == 2) return isTa ? 'ஒருங்கிணைப்பாளர்' : 'Coordinator';
    return isTa ? 'உறுப்பினர்' : 'Member';
  }

  Color _roleColor(int role) {
    if (role == 1 || role == 4) return _managerPurple;
    if (role == 2) return Colors.orange.shade800;
    return _primaryBrown;
  }

  Future<void> _submitRoleUpdate(bool isTa) async {
    if (_selectedRole == 2 && _totalCoordinatorVillages < 1) {
      showStatusDialog(
        context,
        title: isTa ? 'கிராமம் தேவை' : 'Village Required',
        message: isTa
            ? 'ஒருங்கிணைப்பாளர் பதவிக்கு குறைந்தது 1 கிராமமாவது தேர்ந்தெடுக்கவும்.'
            : 'Please select at least 1 village (maximum 4) for the Coordinator role.',
        type: DialogType.warning,
      );
      return;
    }

    // Extra confirmation when granting or revoking Manager privileges
    if (_selectedRole == 1 || _normalizedInitialRole == 1) {
      final targetRoleText = _roleLabel(_selectedRole, isTa);
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.shield_outlined, color: _roleColor(_selectedRole)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isTa ? 'பதவி மாற்றத்தை உறுதிப்படுத்துக' : 'Confirm Role Update',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _darkBrown),
                ),
              ),
            ],
          ),
          content: Text(
            _selectedRole == 1
                ? (isTa
                    ? '"${widget.memberName}" அவர்களை மேலாளராக (Manager) மாற்ற விரும்புகிறீர்களா? இவருக்கு முழு நிர்வாக அணுகல் வழங்கப்படும்.'
                    : 'Are you sure you want to promote "${widget.memberName}" to Manager? This grants full administrative permissions across the platform.')
                : (isTa
                    ? '"${widget.memberName}" அவர்களின் மேலாளர் (Manager) அணுகலை நீக்கி "$targetRoleText" ஆக மாற்ற விரும்புகிறீர்களா?'
                    : 'Are you sure you want to change "${widget.memberName}" from Manager to $targetRoleText?'),
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isTa ? 'ரத்து செய்' : 'Cancel', style: const TextStyle(color: Colors.black54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _roleColor(_selectedRole),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isTa ? 'உறுதிப்படுத்து' : 'Confirm'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'target_member_id': widget.targetMemberId,
        'new_role': _selectedRole,
        'requester_id': widget.requesterId,
        'requester_role': widget.requesterRole,
      };

      if (_selectedRole == 2) {
        payload['district'] = _selectedDistrict;
        payload['taluk'] = _selectedTaluk;
        payload['panchayat'] = _selectedPanchayat;
        payload['villages'] = _selectedNewVillages;
        payload['removed_villages'] = _removedVillages;
      }

      final res = await http.post(
        Uri.parse(ApiConfig.updateMemberRole),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final body = jsonDecode(res.body);
      if (!mounted) return;

      if (res.statusCode == 200 && body['status'] == 'success') {
        final newRoleLabel = _roleLabel(_selectedRole, isTa);
        await showStatusDialog(
          context,
          title: isTa ? 'வெற்றி' : 'Role Updated',
          message: isTa
              ? '"${widget.memberName}" அவர்களின் பதவி "$newRoleLabel" ஆக வெற்றிகரமாக மாற்றப்பட்டது.'
              : '"${widget.memberName}" has been updated to $newRoleLabel successfully.',
          type: DialogType.success,
        );
        if (mounted) {
          Navigator.pop(context, _selectedRole);
        }
      } else {
        final errDetail = body['detail']?.toString() ??
            (isTa ? 'பதவியை மாற்ற முடியவில்லை.' : 'Failed to update member role.');
        showStatusDialog(
          context,
          title: isTa ? 'பிழை' : 'Error',
          message: errDetail,
          type: DialogType.error,
        );
      }
    } catch (e) {
      if (mounted) {
        showStatusDialog(
          context,
          title: isTa ? 'பிழை' : 'Connection Error',
          message: e.toString(),
          type: DialogType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTa = Localizations.localeOf(context).languageCode == 'ta';
    final isSelf = widget.requesterId != null &&
        widget.targetMemberId != null &&
        widget.requesterId.toString() == widget.targetMemberId.toString();

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: const BoxDecoration(
                color: _darkBrown,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _gold.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.manage_accounts_outlined, color: _gold, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTa ? 'உறுப்பினர் பதவியை மாற்று' : 'Update Member Role',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.memberName} • ${widget.familyId}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    onPressed: _isSaving ? null : () => Navigator.pop(context, null),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Member summary strip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.memberName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                    color: _darkBrown,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ID: ${widget.familyId}${widget.mobile.isNotEmpty ? "  •  ${widget.mobile}" : ""}',
                                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _roleColor(_normalizedInitialRole).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _roleColor(_normalizedInitialRole).withOpacity(0.4)),
                            ),
                            child: Text(
                              _roleLabel(_normalizedInitialRole, isTa).toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _roleColor(_normalizedInitialRole),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (isSelf) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.amber.shade900, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                isTa
                                    ? 'நீங்கள் தற்போது உள்நுழைந்துள்ள உங்கள் சொந்த மேலாளர் கணக்கின் பதவியை மாற்ற முடியாது.'
                                    : 'You cannot downgrade your own currently logged-in Manager account.',
                                style: TextStyle(fontSize: 12.5, color: Colors.amber.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    Text(
                      isTa ? 'புதிய பதவியைத் தேர்ந்தெடுக்கவும்:' : 'Select Role:',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: _darkBrown),
                    ),
                    const SizedBox(height: 10),

                    // 1. Manager Role Option
                    _buildRoleOptionCard(
                      roleValue: 1,
                      title: isTa ? 'மேலாளர் (Manager)' : 'Manager',
                      subtitle: isTa
                          ? 'அனைத்து மாவட்டங்கள், ஒப்புதல்கள், கட்டணங்கள் மற்றும் அறிக்கைகளுக்கான முழு நிர்வாக அணுகல்.'
                          : 'Full administrative access to members, approvals, events, payments, and reports.',
                      icon: Icons.admin_panel_settings_outlined,
                      accentColor: _managerPurple,
                      enabled: true,
                    ),
                    const SizedBox(height: 10),

                    // 2. Coordinator Role Option
                    _buildRoleOptionCard(
                      roleValue: 2,
                      title: isTa ? 'கிராமக் குழு ஒருங்கிணைப்பாளர் (Coordinator)' : 'Village Committee Coordinator',
                      subtitle: isTa
                          ? 'ஒதுக்கப்பட்ட 1 முதல் 4 கிராமங்களின் உறுப்பினர்கள் மற்றும் விண்ணப்பங்களை நிர்வகிக்கும் அணுகல்.'
                          : 'Manage member applications and updates for 1 to 4 assigned villages.',
                      icon: Icons.assignment_ind_outlined,
                      accentColor: Colors.orange.shade800,
                      enabled: !isSelf,
                    ),
                    const SizedBox(height: 10),

                    // 3. Member Role Option
                    _buildRoleOptionCard(
                      roleValue: 3,
                      title: isTa ? 'உறுப்பினர் (Member)' : 'Member',
                      subtitle: isTa
                          ? 'வழக்கமான சமூக உறுப்பினர் அணுகல்.'
                          : 'Standard community member access.',
                      icon: Icons.person_outline,
                      accentColor: _primaryBrown,
                      enabled: !isSelf,
                    ),

                    // Notice if leaving Coordinator role with assigned villages
                    if (_selectedRole != 2 && _existingVillages.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                isTa
                                    ? 'இவருக்கு ஒதுக்கப்பட்ட ${_existingVillages.length} கிராம ஒருங்கிணைப்பாளர் பொறுப்புகள் தானாகவே நீக்கப்படும்.'
                                    : 'Changing role will automatically unassign their ${_existingVillages.length} existing coordinator village(s).',
                                style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Inline Village Selector when Coordinator (Role = 2) is selected
                    if (_selectedRole == 2) ...[
                      const SizedBox(height: 18),
                      _buildCoordinatorVillageSelector(isTa),
                    ],
                  ],
                ),
              ),
            ),
          ),

            // Footer Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context, null),
                    child: Text(
                      isTa ? 'ரத்து செய்' : 'Cancel',
                      style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _roleColor(_selectedRole),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: (_isSaving || !_hasEffectiveChange || isSelf)
                        ? null
                        : () => _submitRoleUpdate(isTa),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(
                      isTa ? 'பதவியைப் புதுப்பி' : 'Update Role',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleOptionCard({
    required int roleValue,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required bool enabled,
  }) {
    final bool isSelected = _selectedRole == roleValue;
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: InkWell(
        onTap: enabled
            ? () {
                setState(() => _selectedRole = roleValue);
                if (roleValue == 2) _scrollToBottomSoon();
              }
            : null,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? accentColor.withOpacity(0.06) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? accentColor : Colors.grey.shade300,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? accentColor : _darkBrown,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.35),
                    ),
                  ],
                ),
              ),
              Radio<int>(
                value: roleValue,
                groupValue: _selectedRole,
                activeColor: accentColor,
                onChanged: enabled
                    ? (v) {
                        setState(() => _selectedRole = v!);
                        if (v == 2) _scrollToBottomSoon();
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoordinatorVillageSelector(bool isTa) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.shade50.withOpacity(0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isTa ? 'ஒதுக்கப்பட்ட கிராமங்கள் (1 - 4)' : 'Assigned Villages (1 - 4)',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: _darkBrown),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_totalCoordinatorVillages / 4',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_isLoadingExistingVillages)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else ...[
            if (_existingVillages.isNotEmpty) ...[
              Text(
                isTa ? 'தற்போதைய கிராமங்கள்:' : 'Current Villages:',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _existingVillages.map((ev) {
                  final vName = ev['village_name']?.toString() ?? '';
                  final pName = ev['panchayat_name']?.toString() ?? '';
                  return Chip(
                    backgroundColor: Colors.white,
                    side: BorderSide(color: Colors.orange.shade300),
                    label: Text(
                      pName.isNotEmpty ? '$vName ($pName)' : vName,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                    deleteIcon: const Icon(Icons.close, size: 15, color: Colors.red),
                    onDeleted: () {
                      setState(() {
                        _existingVillages.remove(ev);
                        _removedVillages.add(ev);
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],
            if (_selectedNewVillages.isNotEmpty) ...[
              Text(
                isTa ? 'தேர்ந்தெடுக்கப்பட்ட கிராமங்கள்:' : 'Selected Villages:',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _selectedNewVillages.map((vName) {
                  final pName = _selectedPanchayat ?? '';
                  return Chip(
                    backgroundColor: Colors.orange.shade50,
                    side: BorderSide(color: Colors.orange.shade600),
                    label: Text(
                      pName.isNotEmpty ? '$vName ($pName)' : vName,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange.shade900),
                    ),
                    deleteIcon: const Icon(Icons.close, size: 15, color: Colors.red),
                    onDeleted: () {
                      setState(() {
                        _selectedNewVillages.remove(vName);
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
          ],

          if (_totalCoordinatorVillages >= 4) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.shade100.withOpacity(0.6),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 15, color: Colors.orange.shade900),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isTa
                          ? 'அதிகபட்சம் 4 கிராமங்கள் தேர்ந்தெடுக்கப்பட்டுள்ளன. மற்றொன்றைத் தேர்ந்தெடுக்க மேலே உள்ள (✕) பொத்தானை அழுத்தி ஒன்றை நீக்கவும்.'
                          : 'Maximum 4 villages selected. Click (✕) on a village above or uncheck below to remove one.',
                      style: TextStyle(fontSize: 11.5, color: Colors.orange.shade900, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],

          ...[
            Text(
              isTa ? 'கிராமத்தைச் சேர்க்க:' : 'Add Villages:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            CustomDropdownSearch(
              label: isTa ? 'மாவட்டம்' : 'District',
              hint: isTa ? 'மாவட்டத்தைத் தேர்ந்தெடுக்கவும்' : 'Choose District',
              dropdownItems: _districts,
              value: _selectedDistrict,
              isLoading: _isLoadingDistricts,
              onChanged: (val) {
                if (val != null && val.isNotEmpty) {
                  setState(() => _selectedDistrict = val);
                  _fetchTaluks(val);
                }
              },
            ),
            const SizedBox(height: 10),
            CustomDropdownSearch(
              label: isTa ? 'வட்டம் (Taluk)' : 'Taluk',
              hint: isTa ? 'வட்டத்தைத் தேர்ந்தெடுக்கவும்' : 'Choose Taluk',
              dropdownItems: _taluks,
              value: _selectedTaluk,
              isLoading: _isLoadingTaluks,
              onChanged: (val) {
                if (val != null && val.isNotEmpty) {
                  setState(() => _selectedTaluk = val);
                  _fetchPanchayats(val);
                }
              },
            ),
            const SizedBox(height: 10),
            CustomDropdownSearch(
              label: isTa ? 'பஞ்சாயத்து' : 'Panchayat',
              hint: isTa ? 'பஞ்சாயத்தைத் தேர்ந்தெடுக்கவும்' : 'Choose Panchayat',
              dropdownItems: _panchayats,
              value: _selectedPanchayat,
              isLoading: _isLoadingPanchayats,
              onChanged: (val) {
                if (val != null && val.isNotEmpty) {
                  setState(() => _selectedPanchayat = val);
                  _fetchVillagesForPanchayat(val);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    text: isTa ? 'கிராமங்கள் (Villages) ' : 'Villages ',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _darkBrown),
                    children: const [
                      TextSpan(text: '*', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
                if (_selectedDistrict != null && _selectedTaluk != null && _selectedPanchayat != null)
                  InkWell(
                    onTap: () => _promptAddNewVillage(isTa),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_circle_outline, size: 15, color: Colors.orange.shade900),
                          const SizedBox(width: 4),
                          Text(
                            isTa ? '+ புதிய கிராமம்' : '+ Add Village',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 110, maxHeight: 200),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: _selectedPanchayat == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                        child: Text(
                          isTa
                              ? 'கிராமங்களைக் காண மாவட்டம், வட்டம் மற்றும் பஞ்சாயத்தைத் தேர்ந்தெடுக்கவும்.'
                              : 'Select District, Taluk, and Panchayat above to view villages.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5, color: Colors.black45),
                        ),
                      ),
                    )
                  : _isLoadingVillages
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            ),
                          ),
                        )
                      : _availableVillages.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isTa
                                          ? '"$_selectedPanchayat" பஞ்சாயத்தில் கிராமங்கள் எதுவும் பதிவு செய்யப்படவில்லை.'
                                          : 'No villages registered under "$_selectedPanchayat".',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () => _promptAddNewVillage(isTa),
                                      icon: const Icon(Icons.add_location_alt_outlined, size: 16),
                                      label: Text(
                                        isTa ? 'கிராமத்தைச் சேர்' : 'Add Village Now',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.orange.shade900,
                                        side: BorderSide(color: Colors.orange.shade400),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _availableVillages.map((v) {
                                  final vName = v['name'] as String;
                                  final isFull = v['is_full'] == true;
                                  final alreadyMine = v['already_mine'] == true;
                                  final isChecked = _selectedNewVillages.contains(vName);
                                  final disabled = isFull || alreadyMine || (!isChecked && _totalCoordinatorVillages >= 4);

                                  return InkWell(
                                    onTap: disabled
                                        ? null
                                        : () {
                                            setState(() {
                                              if (isChecked) {
                                                _selectedNewVillages.remove(vName);
                                              } else if (_totalCoordinatorVillages < 4) {
                                                _selectedNewVillages.add(vName);
                                              }
                                            });
                                          },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: (isChecked || alreadyMine)
                                            ? Colors.orange.shade50
                                            : (disabled ? Colors.grey.shade100 : Colors.white),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: (isChecked || alreadyMine)
                                              ? Colors.orange.shade800
                                              : Colors.grey.shade300,
                                          width: (isChecked || alreadyMine) ? 1.5 : 1.0,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: Checkbox(
                                              value: isChecked || alreadyMine,
                                              activeColor: Colors.orange.shade800,
                                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              onChanged: disabled
                                                  ? null
                                                  : (val) {
                                                      setState(() {
                                                        if (val == true && _totalCoordinatorVillages < 4) {
                                                          _selectedNewVillages.add(vName);
                                                        } else {
                                                          _selectedNewVillages.remove(vName);
                                                        }
                                                      });
                                                    },
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isFull ? '$vName (Full)' : vName,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: (isChecked || alreadyMine) ? FontWeight.w600 : FontWeight.normal,
                                              color: disabled ? Colors.grey : _darkBrown,
                                              decoration: isFull ? TextDecoration.lineThrough : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
            ),
          ],
        ],
      ),
    );
  }
}
