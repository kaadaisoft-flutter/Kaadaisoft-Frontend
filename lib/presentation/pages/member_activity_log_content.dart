import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../widgets/loading_spinner.dart';
import '../widgets/custom_dropdown_search.dart';
import '../widgets/pagination_widget.dart';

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
    'verified': 0,
    'by_manager': 0,
    'by_coordinator': 0,
  };

  String _roleFilter = 'all'; // 'all', 'manager', 'coordinator'
  String _actionFilter = 'all'; // 'all', 'Added', 'Edited', 'Verified', 'Unverified'
  String _verifiedByFilter = 'all';
  List<Map<String, String>> _verifiers = [];
  int _currentPage = 1;
  int _totalItems = 0;
  static const int _itemsPerPage = 10;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchLogs({bool resetPage = false}) async {
    if (resetPage) {
      _currentPage = 1;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/member-activity-logs').replace(
        queryParameters: {
          'actor_role': _roleFilter,
          'action': _actionFilter,
          'verified_by': _verifiedByFilter,
          'search': _searchController.text.trim(),
          'limit': '$_itemsPerPage',
          'offset': '${(_currentPage - 1) * _itemsPerPage}',
        },
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final list = (body['data'] as List?) ?? [];
        final totalCount = int.tryParse((body['total'] ?? list.length).toString()) ?? list.length;
        final rawVerifiers = (body['verifiers'] as List?) ?? [];
        final parsedVerifiers = rawVerifiers
            .whereType<Map>()
            .map((e) => {
                  'name': (e['name'] ?? '').toString().trim(),
                  'role_label': (e['role_label'] ?? 'Manager').toString().trim(),
                })
            .where((e) => e['name']!.isNotEmpty)
            .toList();
        if (mounted) {
          setState(() {
            _logs = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
            _totalItems = totalCount;
            _verifiers = parsedVerifiers;
            if (_verifiedByFilter != 'all' &&
                !_verifiers.any((v) => v['name'] == _verifiedByFilter)) {
              _verifiedByFilter = 'all';
            }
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
        onSubmitted: (_) => _fetchLogs(resetPage: true),
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13.5, color: _darkBrown),
        decoration: InputDecoration(
          hintText: 'Search member, manager/coordinator, or ID...',
          hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade500),
          prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF64748B)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    _fetchLogs(resetPage: true);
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

  bool get _hasActiveFilters =>
      _roleFilter != 'all' ||
      _actionFilter != 'all' ||
      _verifiedByFilter != 'all' ||
      _searchController.text.trim().isNotEmpty;

  void _clearFilters() {
    setState(() {
      _roleFilter = 'all';
      _actionFilter = 'all';
      _verifiedByFilter = 'all';
      _searchController.clear();
    });
    _fetchLogs(resetPage: true);
  }

  Widget _buildSearchButton() {
    return SizedBox(
      height: 44,
      child: ElevatedButton.icon(
        onPressed: () => _fetchLogs(resetPage: true),
        icon: const Icon(Icons.search, size: 17),
        label: const Text('Search', style: TextStyle(fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _darkBrown,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildClearFilterButton() {
    final active = _hasActiveFilters;
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: active ? _clearFilters : null,
        icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
        label: const Text('Clear Filter', style: TextStyle(fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: active ? _primaryBrown : Colors.grey.shade500,
          side: BorderSide(
            color: active ? _primaryBrown.withValues(alpha: 0.5) : const Color(0xFFCBD5E1),
          ),
          backgroundColor: active ? _primaryBrown.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildStatGrid(double availableWidth) {
    final cards = [
      ('Total Actions', _summary['total'], Icons.history, _primaryBrown),
      ('Members Added', _summary['added'], Icons.person_add_alt_1, Colors.green.shade700),
      ('Members Edited', _summary['edited'], Icons.edit_note, Colors.orange.shade800),
      ('Members Verified', _summary['verified'], Icons.verified_user_outlined, Colors.teal.shade700),
      ('By Manager', _summary['by_manager'], Icons.admin_panel_settings, Colors.purple.shade700),
      ('By Coordinator', _summary['by_coordinator'], Icons.badge_outlined, Colors.blue.shade700),
    ];

    final int cols = availableWidth >= 1050 ? 6 : (availableWidth >= 600 ? 3 : 2);
    final List<Widget> rows = [];
    for (int start = 0; start < cards.length; start += cols) {
      final rowCards = cards.sublist(start, (start + cols).clamp(0, cards.length));
      rows.add(
        Row(
          children: [
            for (int i = 0; i < rowCards.length; i++) ...[
              Expanded(
                child: _buildStatCard(rowCards[i].$1, rowCards[i].$2, rowCards[i].$3, rowCards[i].$4),
              ),
              if (i < rowCards.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      );
      if (start + cols < cards.length) {
        rows.add(const SizedBox(height: 12));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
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
              _fetchLogs(resetPage: true);
            }
          },
        );

        final actionDropdown = _buildDropdownBox(
          value: _actionFilter,
          items: const {
            'all': 'Action: All',
            'Added': 'Action: Added',
            'Edited': 'Action: Edited',
            'Verified': 'Action: Verified',
            'Unverified': 'Action: Unverified',
          },
          onChanged: (v) {
            if (v != null) {
              setState(() => _actionFilter = v);
              _fetchLogs(resetPage: true);
            }
          },
        );

        final Map<String, String> verifiedByItems = {
          'all': 'Verified By: All',
          for (final v in _verifiers)
            v['name']!: v['role_label']!.isNotEmpty
                ? 'Verified By: ${v['name']} (${v['role_label']})'
                : 'Verified By: ${v['name']}',
        };
        if (_verifiedByFilter != 'all' && !verifiedByItems.containsKey(_verifiedByFilter)) {
          verifiedByItems[_verifiedByFilter] = 'Verified By: $_verifiedByFilter';
        }
        final verifiedByDropdown = _buildDropdownBox(
          value: _verifiedByFilter,
          items: verifiedByItems,
          onChanged: (v) {
            if (v != null) {
              setState(() => _verifiedByFilter = v);
              _fetchLogs(resetPage: true);
            }
          },
        );

        return Scrollbar(
          controller: _scrollController,
          thumbVisibility: !isMobile,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(8),
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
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
                      'Tracks every member added, edited, or verified by a Manager or Coordinator.',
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
                            'Tracks every member added, edited, or verified by a Manager or Coordinator.',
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
              _buildStatGrid(maxWidth - (isMobile ? 24.0 : 48.0)),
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
                          verifiedByDropdown,
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: _buildSearchButton()),
                              const SizedBox(width: 10),
                              Expanded(child: _buildClearFilterButton()),
                            ],
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(flex: 3, child: _buildSearchInput()),
                          const SizedBox(width: 10),
                          SizedBox(width: 150, child: roleDropdown),
                          const SizedBox(width: 10),
                          SizedBox(width: 155, child: actionDropdown),
                          const SizedBox(width: 10),
                          SizedBox(width: 185, child: verifiedByDropdown),
                          const SizedBox(width: 10),
                          _buildSearchButton(),
                          const SizedBox(width: 10),
                          _buildClearFilterButton(),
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
              else ...[
                _buildActivityTable(maxWidth - (isMobile ? 24.0 : 48.0)),
                const SizedBox(height: 16),
                _buildPaginationBar(isMobile),
              ],
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildPaginationBar(bool isMobile) {
    if (_totalItems <= 0) return const SizedBox.shrink();
    final int totalPages = (_totalItems / _itemsPerPage).ceil().clamp(1, 999999);
    final int startItem = ((_currentPage - 1) * _itemsPerPage) + 1;
    final int endItem = (_currentPage * _itemsPerPage) > _totalItems ? _totalItems : (_currentPage * _itemsPerPage);
    final summaryText = 'Showing $startItem to $endItem of $_totalItems entries';

    if (isMobile) {
      return Column(
        children: [
          Text(summaryText, style: const TextStyle(fontSize: 13, color: Colors.black54)),
          if (totalPages > 1) ...[
            const SizedBox(height: 10),
            PaginationWidget(
              currentPage: _currentPage,
              totalPages: totalPages,
              onPageChanged: (page) {
                setState(() => _currentPage = page);
                _fetchLogs();
              },
            ),
          ],
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(summaryText, style: const TextStyle(fontSize: 13, color: Colors.black54)),
        if (totalPages > 1)
          PaginationWidget(
            currentPage: _currentPage,
            totalPages: totalPages,
            onPageChanged: (page) {
              setState(() => _currentPage = page);
              _fetchLogs();
            },
          ),
      ],
    );
  }

  Widget _buildTableHeaderCell(String label, double width, {bool center = false}) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          label,
          textAlign: center ? TextAlign.center : TextAlign.left,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildActivityTable(double availableWidth) {
    final double tableWidth = availableWidth > 920 ? availableWidth : 920;

    return Container(
      width: double.infinity,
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
        child: Scrollbar(
          controller: _horizontalScrollController,
          thumbVisibility: true,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(8),
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 46,
                    color: const Color(0xFF2D1B18),
                    child: Row(
                      children: [
                        _buildTableHeaderCell('S.NO', 55, center: true),
                        _buildTableHeaderCell('ACTION', 105, center: true),
                        _buildTableHeaderCell('PERFORMED BY', 185),
                        _buildTableHeaderCell('MEMBER', 175),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'DETAILS / CHANGES',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                        _buildTableHeaderCell('DATE & TIME', 165),
                      ],
                    ),
                  ),
                  for (int index = 0; index < _logs.length; index++) ...[
                    if (index > 0)
                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    _buildActivityTableRow(index, _logs[index]),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityTableRow(int index, Map<String, dynamic> log) {
    final action = (log['action'] ?? '').toString();
    final actionLower = action.toLowerCase();
    final isAdded = actionLower == 'added';
    final isVerified = actionLower == 'verified';
    final isUnverified = actionLower == 'unverified';
    final Color accentColor = isAdded
        ? Colors.green.shade700
        : (isVerified
            ? Colors.teal.shade700
            : (isUnverified ? Colors.red.shade600 : Colors.orange.shade800));
    final String actionLabel = isAdded
        ? 'Added'
        : (isVerified ? 'Verified' : (isUnverified ? 'Unverified' : 'Edited'));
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

    return Material(
      color: index.isOdd ? const Color(0xFFFDFCFB) : Colors.white,
      child: InkWell(
        onTap: () => _showActivityDetailsDialog(log),
        hoverColor: const Color(0xFFFDECEB).withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 55,
                child: Text(
                  '${(_currentPage - 1) * _itemsPerPage + index + 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
              SizedBox(
                width: 105,
                child: Center(child: _buildBadge(actionLabel, accentColor)),
              ),
              SizedBox(
                width: 185,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actorName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _darkBrown,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildBadge(
                            roleLabel,
                            isCoord ? Colors.blue.shade700 : Colors.purple.shade700,
                          ),
                          if (actorFmid.isNotEmpty)
                            Text(
                              actorFmid,
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 175,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        targetName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _primaryBrown,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (targetFmid.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          targetFmid,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (summary.isNotEmpty)
                        Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                        ),
                      if (changedFields.isNotEmpty) ...[
                        if (summary.isNotEmpty) const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _showActivityDetailsDialog(log),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _primaryBrown.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: _primaryBrown.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.visibility_outlined, size: 14, color: _primaryBrown),
                                const SizedBox(width: 5),
                                Text(
                                  'View Changes (${changedFields.length})',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryBrown,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (summary.isEmpty && changedFields.isEmpty)
                        const Text('-', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 165,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    _formatDateTime(log['created_at']),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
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

  void _showActivityDetailsDialog(Map<String, dynamic> log) {
    final action = (log['action'] ?? '').toString();
    final actionLower = action.toLowerCase();
    final isAdded = actionLower == 'added';
    final isVerified = actionLower == 'verified';
    final isUnverified = actionLower == 'unverified';
    final Color accentColor = isAdded
        ? Colors.green.shade700
        : (isVerified
            ? Colors.teal.shade700
            : (isUnverified ? Colors.red.shade600 : Colors.orange.shade800));
    final String actionLabel = isAdded
        ? 'Added'
        : (isVerified ? 'Verified' : (isUnverified ? 'Unverified' : 'Edited'));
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

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2D1B18),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(14),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Activity Details',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _buildBadge(actionLabel, accentColor),
                            _buildBadge(
                              roleLabel,
                              isCoord ? Colors.blue.shade700 : Colors.purple.shade700,
                            ),
                            Text(
                              _formatDateTime(log['created_at']),
                              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _dialogMetaRow(
                                'Performed By',
                                actorFmid.isNotEmpty ? '$actorName ($actorFmid)' : actorName,
                              ),
                              const SizedBox(height: 6),
                              _dialogMetaRow(
                                'Member',
                                targetFmid.isNotEmpty ? '$targetName ($targetFmid)' : targetName,
                              ),
                              if (summary.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _dialogMetaRow('Summary', summary),
                              ],
                            ],
                          ),
                        ),
                        if (changedFields.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Updated Fields (${changedFields.length})',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: _darkBrown,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Column(
                                children: [
                                  Container(
                                    color: const Color(0xFFF1F5F9),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                    child: const Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            'FIELD',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            'OLD VALUE',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            'NEW VALUE',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  for (int i = 0; i < changedFields.length; i++) ...[
                                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                    Builder(
                                      builder: (_) {
                                        final entry = changedFields.entries.elementAt(i);
                                        final diff = entry.value is Map
                                            ? Map<String, dynamic>.from(entry.value as Map)
                                            : <String, dynamic>{};
                                        final oldVal = (diff['old'] ?? '—').toString();
                                        final newVal = (diff['new'] ?? '—').toString();
                                        return Container(
                                          color: i.isOdd ? const Color(0xFFFDFCFB) : Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                flex: 3,
                                                child: Text(
                                                  entry.key,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: _darkBrown,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 4,
                                                child: Text(
                                                  oldVal,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 4,
                                                child: Text(
                                                  newVal,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.green.shade800,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBrown,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dialogMetaRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _darkBrown,
            ),
          ),
        ),
      ],
    );
  }
}
