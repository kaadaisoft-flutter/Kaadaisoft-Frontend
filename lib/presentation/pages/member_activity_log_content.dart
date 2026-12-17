import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../widgets/loading_spinner.dart';
import '../widgets/custom_dropdown_search.dart';

class MemberActivityLogContent extends StatefulWidget {
  const MemberActivityLogContent({super.key});

  @override
  State<MemberActivityLogContent> createState() => _MemberActivityLogContentState();
}

class _MemberActivityLogContentState extends State<MemberActivityLogContent> {
  static const Color _primaryBrown = Color(0xFF5D1712);
  static const Color _darkBrown = Color(0xFF33201C);
  static const Color _gold = Color(0xFFC49A3C);

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _logs = [];
  Map<String, dynamic> _summary = {
    'total': 0,
    'added': 0,
    'edited': 0,
    'by_manager': 0,
    'by_coordinator': 0,
  };

  String _roleFilter = 'all'; // 'all', 'manager', 'coordinator'
  String _actionFilter = 'all'; // 'all', 'Added', 'Edited'
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchLogs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/member-activity-logs').replace(
        queryParameters: {
          'actor_role': _roleFilter,
          'action': _actionFilter,
          'search': _searchController.text.trim(),
          'limit': '150',
        },
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final list = (body['data'] as List?) ?? [];
        if (mounted) {
          setState(() {
            _logs = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
            if (body['summary'] is Map) {
              _summary = Map<String, dynamic>.from(body['summary'] as Map);
            }
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _error = 'Failed to load activity logs (${res.statusCode})';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error loading activity logs: $e';
          _isLoading = false;
        });
      }
    }
  }

  String _formatDateTime(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty) return '-';
    final dt = DateTime.tryParse(s);
    if (dt == null) return s;
    final local = dt.toLocal();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final ampm = local.hour >= 12 ? 'PM' : 'AM';
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}, $hour12:$min $ampm';
  }

  Widget _buildStatCard(String label, dynamic value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${value ?? 0}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _darkBrown),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _buildDropdownBox({
    required String value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return CustomDropdownSearch(
      label: '',
      dropdownMap: items,
      value: value,
      height: 44,
      showSearch: false,
      borderColor: const Color(0xFFCBD5E1),
      focusedBorderColor: _primaryBrown,
      onChanged: onChanged,
    );
  }

  Widget _buildSearchInput() {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: _searchController,
        onSubmitted: (_) => _fetchLogs(),
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13.5, color: _darkBrown),
        decoration: InputDecoration(
          hintText: 'Search member, actor, or ID...',
          hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade500),
          prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF64748B)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    _fetchLogs();
                  },
                )
              : null,
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _primaryBrown, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return SizedBox(
      height: 44,
      child: ElevatedButton.icon(
        onPressed: _fetchLogs,
        icon: const Icon(Icons.search, size: 17),
        label: const Text('Search', style: TextStyle(fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _darkBrown,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildStatGrid(double maxWidth) {
    final cards = [
      ('Total Actions', _summary['total'], Icons.history, _primaryBrown),
      ('Members Added', _summary['added'], Icons.person_add_alt_1, Colors.green.shade700),
      ('Members Edited', _summary['edited'], Icons.edit_note, Colors.orange.shade800),
      ('By Manager', _summary['by_manager'], Icons.admin_panel_settings, Colors.purple.shade700),
      ('By Coordinator', _summary['by_coordinator'], Icons.badge_outlined, Colors.blue.shade700),
    ];

    if (maxWidth >= 900) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(
              child: _buildStatCard(cards[i].$1, cards[i].$2, cards[i].$3, cards[i].$4),
            ),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    final cols = maxWidth >= 600 ? 3 : 2;
    final cardWidth = (maxWidth - (12 * (cols - 1))) / cols;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: cards
          .map(
            (c) => SizedBox(
              width: cardWidth,
              child: _buildStatCard(c.$1, c.$2, c.$3, c.$4),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final isMobile = maxWidth < 760;

        final refreshButton = SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            onPressed: _fetchLogs,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Refresh', style: TextStyle(fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBrown,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        );

        final roleDropdown = _buildDropdownBox(
          value: _roleFilter,
          items: const {
            'all': 'Role: All',
            'manager': 'Role: Manager',
            'coordinator': 'Role: Coordinator',
          },
          onChanged: (v) {
            if (v != null) {
              setState(() => _roleFilter = v);
              _fetchLogs();
            }
          },
        );

        final actionDropdown = _buildDropdownBox(
          value: _actionFilter,
          items: const {
            'all': 'Action: All',
            'Added': 'Action: Added',
            'Edited': 'Action: Edited',
          },
          onChanged: (v) {
            if (v != null) {
              setState(() => _actionFilter = v);
              _fetchLogs();
            }
          },
        );

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              if (isMobile)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Member Activity Log',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _darkBrown),
                          ),
                        ),
                        refreshButton,
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tracks every member added or edited by a Manager or Coordinator.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Member Activity Log',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _darkBrown),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tracks every member added or edited by a Manager or Coordinator.',
                            style: TextStyle(fontSize: 13.5, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    refreshButton,
                  ],
                ),
              const SizedBox(height: 18),

              // Summary Cards
              _buildStatGrid(maxWidth),
              const SizedBox(height: 16),

              // Filter Bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSearchInput(),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: roleDropdown),
                              const SizedBox(width: 10),
                              Expanded(child: actionDropdown),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildSearchButton(),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(flex: 3, child: _buildSearchInput()),
                          const SizedBox(width: 12),
                          SizedBox(width: 175, child: roleDropdown),
                          const SizedBox(width: 12),
                          SizedBox(width: 175, child: actionDropdown),
                          const SizedBox(width: 12),
                          _buildSearchButton(),
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // Activity List
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: LoadingSpinner(message: 'Loading activity logs...'),
                )
              else if (_error != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(_error!, style: TextStyle(color: Colors.red.shade800)),
                )
              else if (_logs.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.history_toggle_off, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      const Text(
                        'No Manager or Coordinator activity logs found yet.',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _darkBrown),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'New member additions and edits by Managers or Coordinators will appear here.',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final log = _logs[index];
                    final action = (log['action'] ?? '').toString();
                    final isAdded = action.toLowerCase() == 'added';
                    final Color accentColor = isAdded ? Colors.green.shade700 : Colors.orange.shade800;
                    final roleLabel = (log['actor_role_label'] ?? 'Manager').toString();
                    final isCoord = roleLabel.toLowerCase() == 'coordinator';
                    final actorName = (log['actor_name'] ?? roleLabel).toString();
                    final actorFmid = (log['actor_fmid'] ?? '').toString().trim();
                    final targetName = (log['target_member_name'] ?? 'Member').toString();
                    final targetFmid = (log['target_member_fmid'] ?? '').toString().trim();
                    final summary = (log['summary'] ?? '').toString().trim();
                    final changedFields = log['changed_fields'] is Map
                        ? Map<String, dynamic>.from(log['changed_fields'] as Map)
                        : <String, dynamic>{};

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border(left: BorderSide(color: accentColor, width: 4)),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                      if (isMobile)
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                _buildBadge(isAdded ? 'Added' : 'Edited', accentColor),
                                                _buildBadge(
                                                  roleLabel,
                                                  isCoord ? Colors.blue.shade700 : Colors.purple.shade700,
                                                ),
                                                Text(
                                                  actorFmid.isNotEmpty ? '$actorName ($actorFmid)' : actorName,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: _darkBrown,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(Icons.schedule, size: 14, color: Colors.grey.shade500),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _formatDateTime(log['created_at']),
                                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                                ),
                                              ],
                                            ),
                                          ],
                                        )
                                      else
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            Expanded(
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 6,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  _buildBadge(isAdded ? 'Added' : 'Edited', accentColor),
                                                  _buildBadge(
                                                    roleLabel,
                                                    isCoord ? Colors.blue.shade700 : Colors.purple.shade700,
                                                  ),
                                                  Text(
                                                    actorFmid.isNotEmpty ? '$actorName ($actorFmid)' : actorName,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                      color: _darkBrown,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.schedule, size: 14, color: Colors.grey.shade500),
                                                const SizedBox(width: 5),
                                                Text(
                                                  _formatDateTime(log['created_at']),
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: Colors.grey.shade600,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      const SizedBox(height: 10),
                                      RichText(
                                        text: TextSpan(
                                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
                                          children: [
                                            TextSpan(text: isAdded ? 'Added member ' : 'Edited member '),
                                            TextSpan(
                                              text: targetFmid.isNotEmpty ? '$targetName ($targetFmid)' : targetName,
                                              style: const TextStyle(fontWeight: FontWeight.bold, color: _primaryBrown),
                                            ),
                                            if (summary.isNotEmpty) TextSpan(text: ' — $summary'),
                                          ],
                                        ),
                                      ),
                                      if (changedFields.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: changedFields.entries.map((entry) {
                                            final diff = entry.value is Map
                                                ? Map<String, dynamic>.from(entry.value as Map)
                                                : <String, dynamic>{};
                                            final oldVal = (diff['old'] ?? '—').toString();
                                            final newVal = (diff['new'] ?? '—').toString();
                                            return Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF8FAFC),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                              ),
                                              child: RichText(
                                                text: TextSpan(
                                                  style: const TextStyle(fontSize: 12, color: _darkBrown),
                                                  children: [
                                                    TextSpan(
                                                      text: '${entry.key}: ',
                                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                                    ),
                                                    TextSpan(
                                                      text: oldVal,
                                                      style: TextStyle(color: Colors.grey.shade600),
                                                    ),
                                                    const TextSpan(
                                                      text: ' → ',
                                                      style: TextStyle(color: Color(0xFF64748B)),
                                                    ),
                                                    TextSpan(
                                                      text: newVal,
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        color: Colors.green.shade800,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
