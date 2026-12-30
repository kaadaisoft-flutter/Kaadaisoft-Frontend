import 'dart:convert';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'my_details_content.dart';
import 'members_content.dart';
import 'events_content.dart';
import 'coordinators_content.dart';
import 'login_page.dart';
import 'received_applications_content.dart';
import 'payments_content.dart';
import 'reports_content.dart';
import 'update_requests_content.dart';
import 'id_card_benefits_content.dart';
import 'member_details_content.dart';
import '../widgets/loading_spinner.dart';
import '../widgets/custom_dialog.dart';
import '../widgets/payment_form.dart';
import '../widgets/receipt_dialog.dart';
import '../../utils/api_config.dart';
import 'payment_requests_content.dart';
import 'donations_content.dart';
import '../../services/fcm_service.dart';
import '../../services/session_manager.dart';
import '../../utils/notification_helper.dart';
import '../../utils/web_utils.dart';
import '../widgets/qr_scanner_dialog.dart';
import 'attendance_content.dart';
import 'professionals_content.dart';
import 'member_activity_log_content.dart';

class AdminDashboard extends StatefulWidget {
  final bool showLoginSuccess;
  final String userName;
  final int userRole;
  final dynamic userId;
  final String? initialViewMemberId;
  const AdminDashboard({
    super.key, 
    this.showLoginSuccess = false,
    this.userName = 'Guest',
    this.userRole = 3, // Default to member
    this.userId,
    this.initialViewMemberId,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Current active menu item
  String _activeItem = 'Dashboard';
  final List<String> _navigationHistory = [];
  AnimationController? _blinkController;
  bool _isSidebarCollapsed = false;
  bool _isDrawerProfileExpanded = false;
  int _pageRefreshCounter = 0;
  bool _isRefreshingPage = false;

  static const List<Map<String, dynamic>> _sidebarSections = [
    {
      'id': 'community',
      'titleEn': 'Community & Directory',
      'titleTa': 'சமூக அடைவு',
      'icon': Icons.people_alt_outlined,
      'items': ['Doctors', 'Lawyers', 'Coordinators', 'Members'],
    },
    {
      'id': 'finance',
      'titleEn': 'Events & Finance',
      'titleTa': 'நிகழ்வுகள் & நிதி',
      'icon': Icons.account_balance_wallet_outlined,
      'items': ['Events', 'Payments', 'Donations', 'Payment Requests', 'Attendance'],
    },
    {
      'id': 'reports',
      'titleEn': 'Reports & Requests',
      'titleTa': 'அறிக்கைகள் & கோரிக்கைகள்',
      'icon': Icons.assignment_outlined,
      'items': ['Reports', 'Received Applications', 'Update Requests', 'Member Activity Log'],
    },
  ];

  final Set<String> _expandedSections = {};

  String? _getSectionIdForTitle(String title) {
    for (var sec in _sidebarSections) {
      final items = sec['items'] as List<String>;
      if (items.contains(title)) {
        return sec['id'] as String;
      }
    }
    return null;
  }

  int _membersCount = 0;
  int _coordinatorsCount = 3;
  int _approvalsCount = 0;
  int _notificationsCount = 0;
  int _seenApprovalsCount = 0;
  int _seenUpdateRequestsCount = 0;
  List<dynamic> _memberNotifications = [];
  int _memberUnreadCount = 0;
  bool _isLoadingStats = true;
  bool _isLoadingPayments = true;
  bool _shouldShowAssignCoordinator = false;
  bool _showMobileSearchBar = false;
  String _paymentFilter = 'UNPAID';
  final ScrollController _dashboardScrollController = ScrollController();
  final TextEditingController _globalSearchController = TextEditingController();
  String _submittedGlobalSearchQuery = '';
  Timer? _statsTimer;
  
  Map<String, dynamic>? _myCoordinator;
  bool _isLoadingCoordinator = true;
  bool _isMemberDisabled = false;
  String? _memberDisabledReason;
  bool _canScanAttendance = false;

  void _navigateTo(String item, {bool clearSearch = true}) {
    if (item == 'Attendance') {
      final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
      if (kIsWeb && widget.userRole != 1 && widget.userRole != 4) {
        showStatusDialog(
          context,
          title: isTa ? 'மொபைல் செயலி அம்சம்' : 'Mobile App Feature',
          message: isTa 
              ? 'வருகைப் பதிவு ஸ்கேனர் மொபைல் செயலியில் மட்டுமே கிடைக்கும்.' 
              : 'The Attendance Scanner is only available on the Mobile APK.',
          type: DialogType.info,
        );
        return;
      }
      if (widget.userRole != 1 && widget.userRole != 4 && !_canScanAttendance) {
        showStatusDialog(
          context,
          title: isTa ? 'அனுமதி மறுக்கப்பட்டது' : 'Access Restricted',
          message: isTa 
              ? 'அனுமதிக்கப்பட்ட நபர்கள் மட்டுமே வருகைப் பதிவு தொகுதியைப் பயன்படுத்த முடியும்.' 
              : 'Only authorized persons can access the Attendance Scanner module.',
          type: DialogType.warning,
        );
        return;
      }
    }

    if (widget.userRole == 3 && _isMemberDisabled && item != 'Dashboard' && item != 'Logout') {
      final messageText = (_memberDisabledReason != null && _memberDisabledReason!.isNotEmpty)
          ? 'Your account has been disabled by the administrator.\nReason: $_memberDisabledReason'
          : 'Your account has been disabled by the administrator. Access to menu sections is restricted.';
      showStatusDialog(
        context,
        title: 'Account Disabled',
        message: messageText,
        type: DialogType.warning,
      );
      return;
    }
    final secId = _getSectionIdForTitle(item);
    setState(() {
      if (_activeItem != '') {
        _navigationHistory.add(_activeItem);
      }
      _activeItem = item;
      if (clearSearch) {
        _globalSearchController.clear();
        _showMobileSearchBar = false;
        _submittedGlobalSearchQuery = '';
      }
      if (secId != null) {
        _expandedSections.clear();
        _expandedSections.add(secId);
      }
    });
    if (clearSearch) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    _saveActiveItem(item);
    if (item == 'Dashboard') {
      _fetchPaymentDetails();
      _fetchStats();
    }
  }

  void _handleSearchSubmit(String query) {
    final trimmedQuery = query.trim();
    final cleanQuery = trimmedQuery.toLowerCase();
    if (cleanQuery.isEmpty) {
      if (query.isNotEmpty) {
        _globalSearchController.clear();
        NotificationHelper.showError(context, 'Please enter a valid search keyword.');
      }
      if (_submittedGlobalSearchQuery.isNotEmpty) {
        setState(() => _submittedGlobalSearchQuery = '');
      }
      return;
    }
    if (query != trimmedQuery) {
      _globalSearchController.value = TextEditingValue(
        text: trimmedQuery,
        selection: TextSelection.collapsed(offset: trimmedQuery.length),
      );
    }

    // Exact-only logout shortcut
    if (const {'logout', 'log out', 'sign out', 'signout', 'வெளியேறு', 'லாக்அவுட்'}.contains(cleanQuery)) {
      _handleLogout();
      return;
    }

    if (_showMobileSearchBar) {
      setState(() => _showMobileSearchBar = false);
    }
    FocusManager.instance.primaryFocus?.unfocus();

    // Compute clean module shortcuts (exact match or 3+ char prefix/exact-alias match)
    final Map<String, List<String>> moduleAliases = {
      'Dashboard': ['dashboard', 'home', 'stats', 'overview', 'summary', 'டாஷ்போர்டு', 'முகப்பு', 'டாஷ்போர்ட்'],
      'ID Card Benefits': ['id card benefits', 'id card', 'benefits', 'membership card', 'அடையாள அட்டை நன்மைகள்', 'அடையாள அட்டை', 'நன்மைகள்'],
      'My Details': ['my details', 'details', 'profile', 'my info', 'family member', 'எனது விவரங்கள்', 'விவரங்கள்', 'சுயவிவரம்', 'குடும்ப உறுப்பினர்'],
      'Coordinators': ['coordinators', 'coordinator', 'village committee', 'ஒருங்கிணைப்பாளர்கள்', 'கிராமக் குழு', 'ஒருங்கிணைப்பாளர்'],
      'Members': ['members', 'member', 'members list', 'family head', 'உறுப்பினர்கள்', 'உறுப்பினர்', 'குடும்ப தலைவர்'],
      'Events': ['events', 'event', 'events list', 'festival', 'நிகழ்வுகள்', 'நிகழ்வு', 'விழாக்கள்'],
      'Payments': ['payments', 'payment', 'receipt', 'receipts', 'transaction', 'பணம் செலுத்துதல்', 'கட்டணம்', 'ரசீது'],
      'Reports': ['reports', 'report', 'analytics', 'அறிக்கைகள்', 'அறிக்கை'],
      'Update Requests': ['update requests', 'update request', 'புதுப்பிப்பு கோரிக்கைகள்', 'புதுப்பிப்பு கோரிக்கை'],
      'Payment Requests': ['payment requests', 'payment request', 'கட்டண கோரிக்கைகள்', 'கட்டண கோரிக்கை'],
      'Received Applications': ['received applications', 'applications', 'பெறப்பட்ட விண்ணப்பங்கள்', 'விண்ணப்பங்கள்'],
      'Doctors': ['doctors', 'doctor', 'medical', 'physician', 'hospital', 'மருத்துவர்கள்', 'மருத்துவர்', 'மருத்துவம்', 'டாக்டர்'],
      'Lawyers': ['lawyers', 'lawyer', 'advocates', 'advocate', 'legal', 'court', 'வழக்கறிஞர்கள்', 'வழக்கறிஞர்', 'சட்டம்', 'வழக்குரைஞர்'],
      'Attendance': ['attendance', 'attendance scanner', 'வருகைப் பதிவு', 'வருகை'],
    };

    final List<Map<String, String>> matchedModules = [];
    final Set<String> seenModules = {};
    for (final item in _menuItems) {
      final title = item['title'].toString();
      if (title == 'Logout') continue;
      final enLower = title.toLowerCase();
      final taLower = _getTranslatedSidebarLabel(context, title).toLowerCase();
      final aliases = moduleAliases[title] ?? const [];
      final bool isMatch = enLower == cleanQuery ||
          taLower == cleanQuery ||
          aliases.contains(cleanQuery) ||
          (cleanQuery.length >= 3 &&
              (enLower.startsWith(cleanQuery) || taLower.startsWith(cleanQuery)));
      if (isMatch && seenModules.add(title)) {
        matchedModules.add({
          'title': _getTranslatedSidebarLabel(context, title),
          'subtitle': 'Open $title section',
          'badge': 'Section',
          'target_module': title,
        });
      }
    }

    _showGlobalSearchResultsDialog(trimmedQuery, matchedModules);
  }

  Future<void> _showGlobalSearchResultsDialog(
    String query,
    List<Map<String, String>> matchedModules,
  ) async {
    final ScrollController searchScrollCtrl = ScrollController();
    final Future<Map<String, dynamic>> searchFuture = () async {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/api/global-search?q=${Uri.encodeComponent(query)}&user_id=${widget.userId}&role=${widget.userRole}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      throw Exception('Failed to search (${res.statusCode})');
    }();

    await showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 10, 14),
          title: Row(
            children: [
              const Icon(Icons.search_rounded, color: Color(0xFF5D1712)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Global Search Results',
                      style: TextStyle(color: Color(0xFF5D1712), fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    Text(
                      'Keyword: "$query"',
                      style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.normal),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65,
              ),
              child: FutureBuilder<Map<String, dynamic>>(
                future: searchFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF5D1712)),
                          SizedBox(height: 12),
                          Text('Searching across Member Details, Events, Payments, Doctors & Lawyers...',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                        ],
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 40, color: Colors.red),
                          const SizedBox(height: 10),
                          const Text('Unable to fetch search results.', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        ],
                      ),
                    );
                  }

                  final data = snapshot.data ?? {};
                  final cats = (data['categories'] as Map<String, dynamic>?) ?? {};
                  final List<dynamic> members = (cats['members'] as List<dynamic>?) ?? [];
                  final List<dynamic> events = (cats['events'] as List<dynamic>?) ?? [];
                  final List<dynamic> payments = (cats['payments'] as List<dynamic>?) ?? [];
                  final List<dynamic> doctors = (cats['doctors'] as List<dynamic>?) ?? [];
                  final List<dynamic> lawyers = (cats['lawyers'] as List<dynamic>?) ?? [];

                  final totalRecords = members.length + events.length + payments.length + doctors.length + lawyers.length;
                  if (totalRecords == 0 && matchedModules.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off_rounded, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text(
                            'No Results Found',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'No matching records found for "$query" across Member Details, Events, Payments, Doctors, or Lawyers.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Please check your spelling or try a different keyword.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: Colors.black45),
                          ),
                        ],
                      ),
                    );
                  }

                  Widget buildCategorySection({
                    required String label,
                    required IconData icon,
                    required Color color,
                    required List<dynamic> items,
                  }) {
                    if (items.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 6),
                          child: Row(
                            children: [
                              Icon(icon, size: 16, color: color),
                              const SizedBox(width: 6),
                              Text(
                                '$label (${items.length})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...items.map((raw) {
                          final item = Map<String, dynamic>.from(raw as Map);
                          final title = (item['title'] ?? '').toString();
                          final subtitle = (item['subtitle'] ?? '').toString();
                          final badge = (item['badge'] ?? label).toString();
                          final targetModule = (item['target_module'] ?? '').toString();
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: targetModule.isEmpty
                                ? null
                                : () {
                                    Navigator.pop(dialogCtx);
                                    _navigateTo(targetModule);
                                  },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: color.withOpacity(0.2)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                title,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1E293B),
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: color.withOpacity(0.12),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                badge,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: color,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            subtitle,
                                            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(Icons.chevron_right_rounded, size: 18, color: color),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }

                  return ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: RawScrollbar(
                      controller: searchScrollCtrl,
                      thumbVisibility: true,
                      trackVisibility: true,
                      thickness: 4,
                      radius: const Radius.circular(8),
                      trackRadius: const Radius.circular(8),
                      thumbColor: const Color(0xFF5D1712).withOpacity(0.45),
                      trackColor: const Color(0xFF5D1712).withOpacity(0.08),
                      crossAxisMargin: 2,
                      child: ListView(
                        controller: searchScrollCtrl,
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(right: 12, top: 2, bottom: 4),
                        children: [
                          buildCategorySection(
                            label: 'Member Details',
                            icon: Icons.person_outline,
                            color: const Color(0xFF5D1712),
                            items: members,
                          ),
                          buildCategorySection(
                            label: 'Events',
                            icon: Icons.event_note_outlined,
                            color: Colors.indigo,
                            items: events,
                          ),
                          buildCategorySection(
                            label: 'Payments',
                            icon: Icons.receipt_long_outlined,
                            color: Colors.green.shade700,
                            items: payments,
                          ),
                          buildCategorySection(
                            label: 'Doctors',
                            icon: Icons.medical_services_outlined,
                            color: Colors.teal.shade700,
                            items: doctors,
                          ),
                          buildCategorySection(
                            label: 'Lawyers',
                            icon: Icons.gavel_outlined,
                            color: Colors.brown.shade700,
                            items: lawyers,
                          ),
                          buildCategorySection(
                            label: 'Sections / Modules',
                            icon: Icons.apps_rounded,
                            color: const Color(0xFF475569),
                            items: matchedModules,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Close', style: TextStyle(color: Color(0xFF5D1712))),
            ),
          ],
        );
      },
    ).whenComplete(() => searchScrollCtrl.dispose());
  }

  Future<bool> _handleBackNavigation() async {
    if (_activeItem == 'Dashboard') {
      _navigationHistory.clear();
      if (!kIsWeb) {
        SystemNavigator.pop();
      }
      return false;
    }

    if (_navigationHistory.isNotEmpty) {
      final prevItem = _navigationHistory.removeLast();
      final secId = _getSectionIdForTitle(prevItem);
      setState(() {
        _activeItem = prevItem;
        _globalSearchController.clear();
        _showMobileSearchBar = false;
        _submittedGlobalSearchQuery = '';
        if (secId != null) {
          _expandedSections.clear();
          _expandedSections.add(secId);
        }
      });
      FocusManager.instance.primaryFocus?.unfocus();
      _saveActiveItem(_activeItem);
      return false; // Prevent system pop
    } else {
      setState(() {
        _activeItem = 'Dashboard';
        _globalSearchController.clear();
        _showMobileSearchBar = false;
        _submittedGlobalSearchQuery = '';
        _expandedSections.clear();
      });
      FocusManager.instance.primaryFocus?.unfocus();
      _saveActiveItem('Dashboard');
      return false; // Prevent system pop
    }
  }


  Future<void> _saveActiveItem(String item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activePage', item);
  }

  Future<void> _loadActiveItem() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPage = prefs.getString('activePage');
    if (savedPage != null && mounted) {
      // Check if the saved page is allowed for this role
      bool isAllowed = _menuItems.any((item) => item['title'] == savedPage);
      if (isAllowed) {
        setState(() {
          _activeItem = savedPage;
          final secId = _getSectionIdForTitle(savedPage);
          if (secId != null) {
            _expandedSections.clear();
            _expandedSections.add(secId);
          }
        });
      }
    }
  }

  Future<void> _loadSeenCounts() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _seenApprovalsCount = prefs.getInt('seenApprovalsCount') ?? 0;
        _seenUpdateRequestsCount = prefs.getInt('seenUpdateRequestsCount') ?? 0;
      });
    }
  }

  Future<void> _saveSeenCounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('seenApprovalsCount', _seenApprovalsCount);
    await prefs.setInt('seenUpdateRequestsCount', _seenUpdateRequestsCount);
  }

  List<dynamic> _pendingPayments = [];
  Timer? _sessionWatchdogTimer;
  VoidCallback? _disposeWebWakeListener;
  bool _isSessionExpiring = false;

  bool _handleHardwareKey(KeyEvent event) {
    SessionManager.recordUserActivity();
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (kIsWeb) {
        _checkWebSessionExpiry();
      }
      if (mounted) {
        _fetchPaymentDetails();
        _fetchStats();
      }
    }
  }

  Future<void> _checkWebSessionExpiry() async {
    if (!kIsWeb || _isSessionExpiring || !mounted) return;
    final expired = await SessionManager.isWebSessionExpired(reloadPrefs: true);
    if (!expired || _isSessionExpiring || !mounted) return;

    _isSessionExpiring = true;
    _statsTimer?.cancel();
    _sessionWatchdogTimer?.cancel();
    await FcmService.clearTokenOnLogout(widget.userId);
    await SessionManager.clearSession();

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginPage(showSessionExpiredMessage: true),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    if (kIsWeb) {
      WidgetsBinding.instance.removeObserver(this);
      HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
      _disposeWebWakeListener?.call();
      _sessionWatchdogTimer?.cancel();
    }
    _globalSearchController.dispose();
    _statsTimer?.cancel();
    _dashboardScrollController.dispose();
    _blinkController?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      WidgetsBinding.instance.addObserver(this);
      HardwareKeyboard.instance.addHandler(_handleHardwareKey);
      _disposeWebWakeListener = registerWebWakeListener(() {
        _checkWebSessionExpiry();
        if (mounted) {
          _fetchPaymentDetails();
          _fetchStats();
        }
      });
      _sessionWatchdogTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _checkWebSessionExpiry(),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkWebSessionExpiry());
    }
    _globalSearchController.addListener(() {
      if (_globalSearchController.text.trim().isEmpty && _submittedGlobalSearchQuery.isNotEmpty) {
        setState(() => _submittedGlobalSearchQuery = '');
      }
    });
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _fetchStats();
    _fetchPaymentDetails();
    _fetchMyCoordinator();
    _checkScannerPermission();
    _loadActiveItem();
    _loadSeenCounts();
    
    // Register or sync FCM token for current logged-in user
    FcmService.updateTokenForUser(widget.userId);
    
    // Set up polling for stats and payment status (every 10 seconds to keep Member dashboard & badges in sync)
    _statsTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) {
        _fetchStats();
        _fetchPaymentDetails();
      }
    });
    
    if (widget.initialViewMemberId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showViewMemberDialog(widget.initialViewMemberId!);
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      FcmService.listenNotificationClicks((data) {
        if (!mounted) return;
        final target = data['target'] ?? data['page'] ?? '';
        
        if (widget.userRole == 3) {
          _showMemberNotificationsDialog();
        } else {
          if (target == 'Update Requests' || target == 'update_request') {
            _navigateTo('Update Requests');
          } else if (target == 'Received Applications' || target == 'application') {
            _navigateTo('Received Applications');
          } else if (target == 'Payments' || target == 'payment') {
            _navigateTo('Payments');
          } else if (target == 'Events' || target == 'event') {
            _navigateTo('Events');
          } else {
            _navigateTo('Update Requests');
          }
        }
      });

      FcmService.listenForegroundMessages((message) {
        if (!mounted) return;
        _fetchStats();
        _fetchMemberNotifications();
        final title = message.notification?.title ?? message.data['title'] ?? 'New Notification';
        final body = message.notification?.body ?? message.data['body'] ?? '';
        final target = message.data['target'] ?? message.data['page'] ?? '';

        NotificationHelper.showPushNotificationBanner(
          context,
          title: title,
          body: body,
          onTap: () {
            if (widget.userRole == 3) {
              _showMemberNotificationsDialog();
            } else {
              if (target == 'Update Requests' || target == 'update_request') {
                _navigateTo('Update Requests');
              } else if (target == 'Received Applications' || target == 'application') {
                _navigateTo('Received Applications');
              } else if (target == 'Payments' || target == 'payment') {
                _navigateTo('Payments');
              } else if (target == 'Events' || target == 'event') {
                _navigateTo('Events');
              } else {
                _navigateTo('Update Requests');
              }
            }
          },
        );
      });
    });
  }

  Future<void> _fetchMemberNotifications() async {
    if (widget.userId == null) return;
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/notifications/${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted && data['status'] == 'success') {
          setState(() {
            _memberNotifications = data['data'] ?? [];
            _memberUnreadCount = data['unread_count'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching member notifications: $e');
    }
  }

  Future<void> _refreshCurrentPage() async {
    if (_isRefreshingPage) return;
    setState(() => _isRefreshingPage = true);
    try {
      if (_activeItem == 'Dashboard') {
        await Future.wait([
          _fetchStats(),
          _fetchPaymentDetails(),
          _fetchMyCoordinator(),
        ]);
      } else {
        setState(() => _pageRefreshCounter++);
        await _fetchStats();
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshingPage = false);
      }
    }
  }

  Future<void> _fetchStats() async {
    if (widget.userRole == 3) {
      await _fetchMemberNotifications();
      if (mounted) setState(() => _isLoadingStats = false);
      return;
    }
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/dashboard-stats?user_id=${widget.userId}&role=${widget.userRole}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _membersCount = data['data']['members'];
            _coordinatorsCount = data['data']['coordinators'];
            _approvalsCount = data['data']['approvals'];
            if (_seenApprovalsCount > _approvalsCount) {
              _seenApprovalsCount = _approvalsCount;
              _saveSeenCounts();
            }
            _isLoadingStats = false;
          });
        }
      }

      // Fetch actual update requests count to ensure accuracy
      _fetchMemberNotifications();
      final updateReqResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/update-requests?user_id=${widget.userId}&role=${widget.userRole}'));
      if (updateReqResponse.statusCode == 200) {
        final updateData = jsonDecode(updateReqResponse.body);
        if (mounted && updateData['status'] == 'success') {
          setState(() {
            _notificationsCount = (updateData['data'] as List).length;
            if (_seenUpdateRequestsCount > _notificationsCount) {
              _seenUpdateRequestsCount = _notificationsCount;
              _saveSeenCounts();
            }
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isLoadingStats = false; });
      }
    }
  }

  Future<void> _fetchMyCoordinator() async {
    if (widget.userRole != 3) {
      if (mounted) setState(() => _isLoadingCoordinator = false);
      return;
    }
    
    try {
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-details/${widget.userId}'));
      if (userResponse.statusCode == 200) {
        final userData = jsonDecode(userResponse.body)['data'];
        if (userData != null && mounted) {
          final bool disabled = userData['is_disabled'] == true ||
              userData['is_disabled'] == 1 ||
              userData['is_disabled']?.toString().toLowerCase() == 'true';
          final String? reason = userData['disabled_reason']?.toString();
          final bool canScan = userData['can_scan_attendance'] == true ||
              userData['can_scan_attendance'] == 1 ||
              userData['can_scan_attendance']?.toString().toLowerCase() == 'true';
          setState(() {
            _isMemberDisabled = disabled;
            _memberDisabledReason = reason;
            _canScanAttendance = canScan || widget.userRole == 1;
            if (disabled && _activeItem != 'Dashboard' && _activeItem != 'Logout') {
              _activeItem = 'Dashboard';
            }
          });
          if (disabled) {
            _saveActiveItem('Dashboard');
          }
        }
        final fid = userData != null ? userData['Familymembershipid'] : null;

        if (fid != null && fid.toString().isNotEmpty) {
          final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/member-coordinator-by-fid/$fid'));
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (mounted) {
              setState(() {
                _myCoordinator = data['coordinator'];
                _isLoadingCoordinator = false;
              });
            }
          } else {
             if (mounted) setState(() => _isLoadingCoordinator = false);
          }
        } else {
           if (mounted) setState(() => _isLoadingCoordinator = false);
        }
      } else {
         if (mounted) setState(() => _isLoadingCoordinator = false);
      }
    } catch (e) {
      print('Error fetching coordinator details: $e');
      if (mounted) setState(() => _isLoadingCoordinator = false);
    }
  }

  Future<void> _fetchPaymentDetails() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/pending-payments/${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            final List<dynamic> paymentsList = List<dynamic>.from(data['data']);
            paymentsList.sort((a, b) => (b['Id'] ?? 0).compareTo(a['Id'] ?? 0));
            _pendingPayments = paymentsList;
            _isLoadingPayments = false;
          });
          if (_isMemberDisabled) {
            _fetchMyCoordinator();
          }
        }
      } else {
        if (mounted) setState(() => _isLoadingPayments = false);
      }
    } catch (e) {
      print('Error fetching payment details: $e');
      if (mounted) setState(() => _isLoadingPayments = false);
    }
  }

  void _showPaymentDialog(int eventId, {int? year}) async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: LoadingSpinner(message: 'Loading Payment Form...')),
    );

    try {
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-details/${widget.userId}'));
      
      if (mounted) Navigator.pop(context); // Close loading

      if (userResponse.statusCode == 200) {
        final userData = jsonDecode(userResponse.body)['data'];
        
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) {
              final isMobile = MediaQuery.of(context).size.width < 800;
              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 20,
                  vertical: isMobile ? 12 : 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 1000,
                    maxHeight: MediaQuery.of(context).size.height * 0.92,
                  ),
                  child: PaymentForm(
                    memberData: userData,
                    initialYear: year,
                    initialEventId: eventId,
                    onPaymentSuccess: () {
                      _fetchPaymentDetails();
                      _fetchStats();
                      _fetchMyCoordinator();
                    },
                  ),
                ),
              );
            },
          );
        }
      } else {
        if (mounted) {
          showStatusDialog(context, title: 'Error', message: 'Failed to load member data', type: DialogType.error);
        }
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading
      showStatusDialog(context, title: 'Error', message: 'Connection error', type: DialogType.error);
    }
  }

  void _showReceiptDialog(int eventId) async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: LoadingSpinner(message: 'Loading Receipt...')),
    );

    try {
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-details/${widget.userId}'));
      if (userResponse.statusCode != 200) throw Exception('Failed to load user details');
      final userData = jsonDecode(userResponse.body)['data'];
      final fid = userData['Familymembershipid'];

      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/member-coordinator-by-fid/$fid'));
      
      if (mounted) Navigator.pop(context); // Close loading

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final receipts = data['receipts'] as List;
        
        final eventReceipts = receipts.where(
          (r) => (r['Eventid'] ?? r['eventid']).toString() == eventId.toString()
        ).toList();

        eventReceipts.sort((a, b) {
          final idA = int.tryParse((a['id'] ?? a['Id'] ?? 0).toString()) ?? 0;
          final idB = int.tryParse((b['id'] ?? b['Id'] ?? 0).toString()) ?? 0;
          return idB.compareTo(idA);
        });

        final eventReceipt = eventReceipts.isNotEmpty ? eventReceipts.first : null;

        if (eventReceipt != null && mounted) {
          showDialog(
            context: context,
            builder: (context) => ReceiptDialog(
              receiptData: eventReceipt,
              memberData: userData,
            ),
          );
        } else if (mounted) {
          showStatusDialog(context, title: 'Info', message: 'No payment receipt available', type: DialogType.info);
        }
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading
      showStatusDialog(context, title: 'Error', message: 'Connection error', type: DialogType.error);
    }
  }

  void _showViewMemberDialog(String memberId) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          width: 1100,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
              Expanded(
                child: MemberDetailsContent(
                  numericId: memberId,
                  familyId: '', // Fetched internally
                  onBack: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openQrScanner() async {
    final scannedMemberId = await QrScannerDialog.show(context);
    if (scannedMemberId != null && scannedMemberId.isNotEmpty && mounted) {
      _showViewMemberDialog(scannedMemberId);
    }
  }

  Future<void> _checkScannerPermission() async {
    if (widget.userRole == 1 || widget.userRole == 4) {
      if (mounted) setState(() => _canScanAttendance = true);
      return;
    }
    if (widget.userId == null) return;
    try {
      final res = await http.get(Uri.parse(ApiConfig.checkScannerPermission(widget.userId)));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _canScanAttendance = data['can_scan_attendance'] == true;
          });
        }
      }
    } catch (_) {}
  }

  List<Map<String, dynamic>> get _menuItems {
    final allItems = <Map<String, dynamic>>[
      {'title': 'Dashboard', 'icon': Icons.bar_chart, 'color': const Color(0xFF0EA5E9)},
      {'title': 'ID Card Benefits', 'icon': Icons.card_membership, 'color': const Color(0xFFC49A3C)},
      {'title': 'My Details', 'icon': Icons.person_outline, 'color': const Color(0xFF10B981)},
      {'title': 'Doctors', 'icon': Icons.medical_services_outlined, 'color': const Color(0xFF047857)},
      {'title': 'Lawyers', 'icon': Icons.gavel_outlined, 'color': const Color(0xFFB45309)},
      {'title': 'Coordinators', 'icon': Icons.shopping_cart_checkout, 'color': const Color(0xFFF59E0B)}, 
      {'title': 'Members', 'icon': Icons.group_outlined, 'color': const Color(0xFF8B5CF6)},
      {'title': 'Events', 'icon': Icons.list_alt, 'color': const Color(0xFFEC4899)},
      {'title': 'Payments', 'icon': Icons.credit_card, 'color': const Color(0xFF14B8A6)},
      {'title': 'Donations', 'icon': Icons.volunteer_activism_outlined, 'color': const Color(0xFFD97706)},
      {'title': 'Attendance', 'icon': Icons.how_to_reg, 'color': const Color(0xFF10B981)},
      {'title': 'Reports', 'icon': Icons.file_copy_outlined, 'color': const Color(0xFFF97316)},
      {'title': 'Update Requests', 'icon': Icons.person_add_alt_1, 'color': const Color(0xFF06B6D4)},
      {'title': 'Member Activity Log', 'icon': Icons.history, 'color': const Color(0xFF7C3AED)},
      {'title': 'Payment Requests', 'icon': Icons.receipt_long, 'color': const Color(0xFF6366F1)},
      {'title': 'Logout', 'icon': Icons.logout, 'color': Colors.red},
    ];

    // Role 3 (Member) view
    if (widget.userRole == 3) {
      return allItems.where((item) => 
        item['title'] == 'Dashboard' || 
        item['title'] == 'My Details' || 
        item['title'] == 'Doctors' || 
        item['title'] == 'Lawyers' || 
        item['title'] == 'Events' || 
        item['title'] == 'Payments' || 
        item['title'] == 'Donations' || 
        item['title'] == 'ID Card Benefits' ||
        (!kIsWeb && _canScanAttendance && item['title'] == 'Attendance') ||
        item['title'] == 'Logout'
      ).toList();
    }

    // Role 2 (Coordinator) view
    if (widget.userRole == 2) {
      return allItems.where((item) => 
        item['title'] != 'Coordinators' && 
        item['title'] != 'Reports' &&
        item['title'] != 'Member Activity Log' &&
        item['title'] != 'Payment Requests' &&
        (kIsWeb || !_canScanAttendance ? item['title'] != 'Attendance' : true)
      ).toList();
    }

    return allItems;
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool currentVisible = false;
    bool newVisible = false;
    bool confirmVisible = false;
    bool isChanging = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppLocalizations.of(context)?.changePassword ?? 'Change Password', style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          content: Container(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Current Password', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: currentPasswordController,
                    obscureText: !currentVisible,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(currentVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                        onPressed: () => setDialogState(() => currentVisible = !currentVisible),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('New Password', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: newPasswordController,
                    obscureText: !newVisible,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(newVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                        onPressed: () => setDialogState(() => newVisible = !newVisible),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Confirm Password', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmPasswordController,
                    obscureText: !confirmVisible,
                    enableInteractiveSelection: false,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(confirmVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                        onPressed: () => setDialogState(() => confirmVisible = !confirmVisible),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isChanging ? null : () async {
                        if (currentPasswordController.text.isEmpty) {
                          showStatusDialog(context, title: 'Error', message: 'Please enter your current password', type: DialogType.error);
                          return;
                        }
                        if (newPasswordController.text.isEmpty) {
                          showStatusDialog(context, title: 'Error', message: 'Please enter a new password', type: DialogType.error);
                          return;
                        }
                        if (newPasswordController.text == currentPasswordController.text) {
                          showStatusDialog(context, title: 'Error', message: 'New password cannot be the same as the current password.', type: DialogType.error);
                          return;
                        }
                        bool isValidPassword(String p) {
                          if (p.length < 8) return false;
                          if (p.contains(' ')) return false;
                          if (!p.contains(RegExp(r'[A-Z]'))) return false;
                          if (!p.contains(RegExp(r'[a-z]'))) return false;
                          if (!p.contains(RegExp(r'[0-9]'))) return false;
                          if (!p.contains(RegExp(r'[^A-Za-z0-9\s]'))) return false;
                          return true;
                        }
                        if (!isValidPassword(newPasswordController.text)) {
                          showStatusDialog(context, title: 'Error', message: 'Password must be at least 8 characters long, contain an uppercase letter, a lowercase letter, a number, a special character, and no spaces.', type: DialogType.error);
                          return;
                        }
                        if (newPasswordController.text != confirmPasswordController.text) {
                          showStatusDialog(context, title: 'Error', message: 'Passwords do not match', type: DialogType.error);
                          return;
                        }
  
                        setDialogState(() => isChanging = true);
                        try {
                          final response = await http.post(
                            Uri.parse('${ApiConfig.baseUrl}/api/change-password'),
                            headers: {'Content-Type': 'application/json'},
                            body: jsonEncode({
                              'user_id': widget.userId,
                              'current_password': currentPasswordController.text,
                              'new_password': newPasswordController.text,
                            }),
                          );
  
                          if (response.statusCode == 200) {
                            if (mounted) Navigator.pop(context);
                            showStatusDialog(context, title: 'Success', message: 'Password changed successfully', type: DialogType.success);
                          } else {
                            final error = jsonDecode(response.body)['detail'] ?? 'Failed to change password';
                            showStatusDialog(context, title: 'Error', message: error, type: DialogType.error);
                          }
                        } catch (e) {
                          showStatusDialog(context, title: 'Error', message: 'Connection error', type: DialogType.error);
                        } finally {
                          setDialogState(() => isChanging = false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5D1712),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: isChanging 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(AppLocalizations.of(context)?.changePassword ?? 'Change Password'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_blinkController == null) {
      _blinkController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 800),
      )..repeat(reverse: true);
    }

    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // White icons
        statusBarBrightness: Brightness.dark,      // For iOS
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBackNavigation();
        },
        child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F9),
        onDrawerChanged: (isOpened) {
          if (isOpened) {
            FocusManager.instance.primaryFocus?.unfocus();
            if (_showMobileSearchBar ||
                _globalSearchController.text.isNotEmpty ||
                _submittedGlobalSearchQuery.isNotEmpty) {
              setState(() {
                _showMobileSearchBar = false;
                _globalSearchController.clear();
                _submittedGlobalSearchQuery = '';
              });
            }
          } else if (_isDrawerProfileExpanded) {
            setState(() => _isDrawerProfileExpanded = false);
          }
        },
        drawer: isDesktop ? null : Drawer(
          child: _buildSidebar(),
        ),
        body: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isDesktop)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      width: _isSidebarCollapsed ? 72 : 280,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2D1B18),
                        border: Border(
                          right: BorderSide(
                            color: Colors.white24,
                            width: 1,
                          ),
                        ),
                      ),
                      child: ClipRect(
                        child: _buildSidebar(),
                      ),
                    ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: double.infinity,
                        child: RefreshIndicator(
                          color: const Color(0xFF5D1712),
                          backgroundColor: Colors.white,
                          notificationPredicate: (notification) => notification.metrics.axis == Axis.vertical,
                          onRefresh: _refreshCurrentPage,
                          child: KeyedSubtree(
                            key: ValueKey('${_activeItem}_$_pageRefreshCounter'),
                            child: _buildMainContent(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final contentPadding = EdgeInsets.all(isMobile ? 12.0 : 24.0);

    if (_activeItem == 'My Details') {
      return MyDetailsContent(
        key: ValueKey('My Details'),
        userId: widget.userId, 
        userRole: widget.userRole
      );
    }

    if (_activeItem == 'Events') {
      return Padding(
        padding: contentPadding,
        child: EventsContent(
          key: ValueKey('Events'),
          role: widget.userRole,
          globalSearchQuery: _submittedGlobalSearchQuery,
        ),
      );
    }

    if (_activeItem == 'Members') {
      return Padding(
        padding: contentPadding,
        child: MembersContent(
          key: ValueKey('Members'),
          userId: widget.userId, 
          role: widget.userRole,
          globalSearchQuery: _submittedGlobalSearchQuery,
          onAssignPressed: () {
            _navigateTo('Coordinators');
          },
        ),
      );
    }

    if (_activeItem == 'Coordinators') {
      final showAssign = _shouldShowAssignCoordinator;
      _shouldShowAssignCoordinator = false;
      return Padding(
        padding: contentPadding,
        child: CoordinatorsContent(
          key: ValueKey('Coordinators'),
          initialShowAssign: showAssign,
          globalSearchQuery: _submittedGlobalSearchQuery,
          role: widget.userRole,
        ),
      );
    }

    if (_activeItem == 'Payments') {
      return PaymentsContent(
        key: ValueKey('Payments'),
        userId: widget.userId, 
        role: widget.userRole,
        globalSearchQuery: _submittedGlobalSearchQuery,
      );
    }
    
    if (_activeItem == 'Reports') {
      return ReportsContent(
        key: ValueKey('Reports'),
        userId: widget.userId, 
        role: widget.userRole,
        globalSearchQuery: _submittedGlobalSearchQuery,
      );
    }

    if (_activeItem == 'Received Applications') {
      return Padding(
        padding: contentPadding,
        child: ReceivedApplicationsContent(
          key: ValueKey('Received Applications'),
          userId: widget.userId,
          role: widget.userRole,
          onBackToDashboard: () {
            _fetchStats();
            _fetchPaymentDetails();
            _navigateTo('Dashboard');
          },
          onStatsUpdated: _fetchStats,
        ),
      );
    }
    
    if (_activeItem == 'Update Requests') {
      return UpdateRequestsContent(
          key: ValueKey('Update Requests'),
          globalSearchQuery: _submittedGlobalSearchQuery,
          userId: widget.userId,
          userRole: widget.userRole,
          onBackToDashboard: () {
            _fetchStats();
            _fetchPaymentDetails();
            _navigateTo('Dashboard');
          },
          onCountUpdated: (count) {
            setState(() {
              _notificationsCount = count;
            });
          },
      );
    }
    
    if (_activeItem == 'Member Activity Log') {
      if (widget.userRole != 1 && widget.userRole != 4) {
        return const Center(
          child: Text(
            'Access Denied: Only Managers can view Member Activity Logs.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
          ),
        );
      }
      return const MemberActivityLogContent(
        key: ValueKey('Member Activity Log'),
      );
    }

    if (_activeItem == 'Donations') {
      return DonationsContent(
        key: const ValueKey('Donations'),
        userId: widget.userId,
        role: widget.userRole,
      );
    }

    if (_activeItem == 'Payment Requests') {
      if (widget.userRole == 2) {
        return const Center(
          child: Text(
            'Access Denied: Only Managers can approve payment requests.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
          ),
        );
      }
      return Padding(
        padding: contentPadding,
        child: PaymentRequestsContent(
          key: const ValueKey('Payment Requests'),
          onBackToDashboard: () {
            _fetchStats();
            _fetchPaymentDetails();
            _navigateTo('Dashboard');
          },
        ),
      );
    }
    
    if (_activeItem == 'ID Card Benefits') {
      return Padding(
        padding: contentPadding,
        child: const IdCardBenefitsContent(
          key: ValueKey('ID Card Benefits'),
        ),
      );
    }

    if (_activeItem == 'Attendance') {
      if (widget.userRole != 1 && !_canScanAttendance) {
        return const Center(
          child: Text(
            'Access Denied: You do not have permission to access the Attendance Scanner module.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
          ),
        );
      }
      return Padding(
        padding: contentPadding,
        child: AttendanceContent(
          key: const ValueKey('Attendance'),
          userId: widget.userId,
          role: widget.userRole,
        ),
      );
    }

    if (_activeItem == 'Doctors') {
      return ProfessionalsContent(
        key: const ValueKey('Doctors'),
        userRole: widget.userRole,
        initialCategory: 'Doctor',
        globalSearchQuery: _submittedGlobalSearchQuery,
      );
    }

    if (_activeItem == 'Lawyers') {
      return ProfessionalsContent(
        key: const ValueKey('Lawyers'),
        userRole: widget.userRole,
        initialCategory: 'Lawyer',
        globalSearchQuery: _submittedGlobalSearchQuery,
      );
    }

    if (_activeItem == 'Doctors & Lawyers') {
      return ProfessionalsContent(
        key: const ValueKey('Doctors & Lawyers'),
        userRole: widget.userRole,
        initialCategory: 'ALL',
        globalSearchQuery: _submittedGlobalSearchQuery,
      );
    }

    // Default: Dashboard Content
    return _buildDashboardContent();
  }

  Widget _buildDashboardContent() {
    if (_isLoadingStats) {
      return const LoadingSpinner(message: 'Updating stats...');
    }

    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.userRole == 3 && _isMemberDisabled)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade300, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.block, color: Colors.red, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your account & ID card have been disabled by the administrator.',
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        if (_memberDisabledReason != null && _memberDisabledReason!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Reason: $_memberDisabledReason',
                            style: TextStyle(color: Colors.red.shade900, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (widget.userRole == 3 && _pendingPayments.any((p) => p['has_pending'] == 1 || p['has_pending'] == true || p['has_pending']?.toString() == '1'))
            Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFB74D), width: 1.5),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top, color: Color(0xFFE65100), size: 28),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment Under Verification',
                          style: TextStyle(color: Color(0xFFE65100), fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your payment details have been submitted and are pending verification. Your payment status and balance will be updated once approved by the manager.',
                          style: TextStyle(color: Color(0xFFBF360C), fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          _buildSummaryCards(),
          const SizedBox(height: 32),

          Center(
            child: Text(
              AppLocalizations.of(context)?.paymentPendingDetails ?? 'My Payment Pending Details',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D1B18),
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: _buildFilterSelector()),
          const SizedBox(height: 20),
          _buildPaymentTable(),
        ],
      ),
    );
  }


  Widget _buildSidebar() {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCollapsed = isDesktop && (constraints.maxWidth < 160 || _isSidebarCollapsed);

        Map<String, dynamic>? dashboardItem;
        Map<String, dynamic>? idCardItem;
        Map<String, dynamic>? myDetailsItem;
        Map<String, dynamic>? logoutItem;

        for (var it in _menuItems) {
          if (it['title'] == 'Dashboard') dashboardItem = it;
          if (it['title'] == 'ID Card Benefits') idCardItem = it;
          if (it['title'] == 'My Details') myDetailsItem = it;
          if (it['title'] == 'Logout') logoutItem = it;
        }

        final standaloneTitles = {'Dashboard', 'ID Card Benefits', 'My Details', 'Logout'};
        final sectionItemTitles = _sidebarSections.expand((s) => s['items'] as List<String>).toSet();
        final otherItems = _menuItems.where((it) => !standaloneTitles.contains(it['title']) && !sectionItemTitles.contains(it['title'])).toList();

        return Container(
          color: const Color(0xFF2D1B18), // Dark sidebar color matching splash screen
          child: SafeArea(
            top: !isDesktop,
            bottom: true,
            child: Column(
              children: [
                if (!isDesktop) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            image: DecorationImage(
                              image: AssetImage('assets/images/poondurai kaadaikulam image.png'),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)?.appTitle ?? 'Poondurai Kaadai Kulam',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white70, size: 24),
                          tooltip: 'Close Menu',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: _buildProfileMenu(inDrawer: true),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: _buildLanguageSwitcher(context, inDrawer: true),
                  ),
                  const SizedBox(height: 8),
                  const Divider(color: Colors.white24, height: 1),
                ],
                // Menu Items List
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.symmetric(vertical: isDesktop ? 10 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (dashboardItem != null) _buildMenuItem(dashboardItem, isCollapsed),
                        if (idCardItem != null) _buildMenuItem(idCardItem, isCollapsed),

                        // Collapsible Categorized Sections
                        ..._sidebarSections.map((sec) => _buildCollapsibleSection(sec, isTa, isDesktop, isCollapsed)),

                        // Any unmapped items (fallback)
                        ...otherItems.map((it) => _buildMenuItem(it, isCollapsed)),

                        if (myDetailsItem != null) _buildMenuItem(myDetailsItem, isCollapsed),

                        if (logoutItem != null) ...[
                          SizedBox(height: isDesktop ? 16 : 24),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 8 : 16),
                            child: const Divider(color: Colors.white24, height: 1),
                          ),
                          SizedBox(height: isDesktop ? 8 : 12),
                          _buildMenuItem(logoutItem, isCollapsed),
                        ],

                        if (isDesktop) ...[
                          const SizedBox(height: 6),
                          _buildSidebarToggleItem(isTa, isCollapsed),
                        ],
                      ],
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

  Widget _buildCollapsibleSection(Map<String, dynamic> sec, bool isTa, bool isDesktop, bool isCollapsed) {
    final List<String> itemTitles = List<String>.from(sec['items']);
    final visibleItems = _menuItems.where((it) => itemTitles.contains(it['title'])).toList();
    if (visibleItems.isEmpty) {
      return const SizedBox.shrink();
    }

    final secId = sec['id'] as String;
    final isExpanded = _expandedSections.contains(secId);
    final hasActiveChild = visibleItems.any((it) => it['title'] == _activeItem);
    final title = isTa ? sec['titleTa'] : sec['titleEn'];
    final icon = sec['icon'] as IconData;
    bool isHovered = false;

    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
        child: StatefulBuilder(
          builder: (context, setSectionState) {
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setSectionState(() => isHovered = true),
              onExit: (_) => setSectionState(() => isHovered = false),
              child: Tooltip(
                message: title,
                preferBelow: false,
                child: InkWell(
                  onTap: () {
                    final RenderBox? button = context.findRenderObject() as RenderBox?;
                    final RenderBox? overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
                    if (button != null && overlay != null) {
                      final RelativeRect position = RelativeRect.fromRect(
                        Rect.fromPoints(
                          button.localToGlobal(Offset(button.size.width + 4, 0), ancestor: overlay),
                          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
                        ),
                        Offset.zero & overlay.size,
                      );
                      showMenu<String>(
                        context: context,
                        position: position,
                        color: const Color(0xFF2D1B18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.white.withOpacity(0.15)),
                        ),
                        items: visibleItems.map((item) {
                          final isItemActive = _activeItem == item['title'];
                          return PopupMenuItem<String>(
                            value: item['title'],
                            child: Row(
                              children: [
                                Icon(
                                  item['icon'],
                                  size: 18,
                                  color: isItemActive ? const Color(0xFF38BDF8) : Colors.white70,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _getTranslatedSidebarLabel(context, item['title']),
                                  style: TextStyle(
                                    color: isItemActive ? Colors.white : Colors.white.withOpacity(0.85),
                                    fontSize: 13,
                                    fontWeight: isItemActive ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ).then((selected) {
                        if (selected != null) {
                          _navigateTo(selected);
                        }
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: hasActiveChild 
                          ? Colors.white.withOpacity(0.08) 
                          : (isHovered ? Colors.white.withOpacity(0.04) : Colors.transparent),
                      borderRadius: BorderRadius.circular(8),
                      border: hasActiveChild 
                          ? Border.all(color: const Color(0xFFC49A3C).withOpacity(0.45)) 
                          : null,
                    ),
                    child: Center(
                      child: Icon(
                        icon, 
                        color: hasActiveChild ? const Color(0xFFC49A3C) : (isHovered ? Colors.white : Colors.white70), 
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 8 : 12, vertical: isDesktop ? 4.5 : 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatefulBuilder(
            builder: (context, setHeaderState) {
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: InkWell(
                  onHover: (hovering) {
                    setHeaderState(() => isHovered = hovering);
                  },
                  onTap: () {
                    setState(() {
                      if (_expandedSections.contains(secId)) {
                        _expandedSections.remove(secId);
                      } else {
                        _expandedSections.clear(); // Accordion mode keeps sidebar compact without scrolling
                        _expandedSections.add(secId);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: hasActiveChild 
                          ? Colors.white.withOpacity(0.06) 
                          : (isHovered ? Colors.white.withOpacity(0.04) : Colors.transparent),
                      borderRadius: BorderRadius.circular(8),
                      border: hasActiveChild 
                          ? Border.all(color: const Color(0xFFC49A3C).withOpacity(0.35)) 
                          : null,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: isDesktop ? 12 : 16, vertical: isDesktop ? 10.0 : 13.0),
                    child: Row(
                      children: [
                        Icon(
                          icon, 
                          color: hasActiveChild ? const Color(0xFFC49A3C) : (isHovered ? Colors.white : Colors.white70), 
                          size: isDesktop ? 18 : 22,
                        ),
                        SizedBox(width: isDesktop ? 10 : 12),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              style: TextStyle(
                                color: hasActiveChild ? Colors.white : (isHovered ? Colors.white : Colors.white.withOpacity(0.85)),
                                fontSize: isTa ? (isDesktop ? 12.5 : 14.0) : (isDesktop ? 13.0 : 14.5),
                                fontWeight: hasActiveChild ? FontWeight.bold : FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                        AnimatedRotation(
                          turns: isExpanded ? 0.25 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.chevron_right, 
                            color: hasActiveChild ? const Color(0xFFC49A3C) : Colors.white54, 
                            size: isDesktop ? 16 : 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (isExpanded)
            Padding(
              padding: EdgeInsets.only(left: isDesktop ? 16 : 20, right: isDesktop ? 4 : 6, top: 2, bottom: 4),
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: Color(0x2EFFFFFF),
                      width: 1.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(left: 6),
                child: Column(
                  children: visibleItems.map((item) => _buildSubMenuItem(item, isDesktop)).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubMenuItem(Map<String, dynamic> item, bool isDesktop) {
    final isActive = _activeItem == item['title'];
    final isMemberDisabledMenu = widget.userRole == 3 && 
        _isMemberDisabled && 
        item['title'] != 'Dashboard' && 
        item['title'] != 'Logout';
    bool isHovered = false;

    final double iconSize = isDesktop ? 16.0 : 18.0;
    final double fontSize = isDesktop ? 13.0 : 14.0;
    final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isDesktop ? 3.0 : 4.0),
      child: StatefulBuilder(
        builder: (context, setSubItemState) {
          final isHighlighted = (isActive || isHovered) && !isMemberDisabledMenu;
          final iconColor = isMemberDisabledMenu
              ? Colors.white30
              : (isHighlighted ? const Color(0xFF38BDF8) : Colors.white70);
          final textColor = isMemberDisabledMenu
              ? Colors.white30
              : (isHighlighted ? Colors.white : Colors.white.withOpacity(0.85));

          return MouseRegion(
            cursor: isMemberDisabledMenu ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
            child: InkWell(
              onHover: (hovering) {
                if (!isMemberDisabledMenu) {
                  setSubItemState(() {
                    isHovered = hovering;
                  });
                }
              },
              onTap: () {
                if (isMemberDisabledMenu) {
                  showStatusDialog(
                    context,
                    title: 'Account Disabled',
                    message: 'Your account has been disabled by the administrator. Access to menu sections is restricted.',
                    type: DialogType.warning,
                  );
                  return;
                }
                if (item['title'] == _activeItem) {
                  _fetchStats();
                  _fetchPaymentDetails();
                  final currentItem = _activeItem;
                  setState(() => _activeItem = '');
                  Future.delayed(Duration.zero, () {
                    if (mounted) setState(() => _activeItem = currentItem);
                  });
                } else {
                  _navigateTo(item['title']);
                }

                if (!isDesktop && mounted) {
                  Navigator.pop(context);
                }
              },
              borderRadius: BorderRadius.circular(6),
              child: Opacity(
                opacity: isMemberDisabledMenu ? 0.45 : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: isActive 
                        ? const Color(0xFF0EA5E9).withOpacity(0.18)
                        : (isHovered ? Colors.white.withOpacity(0.06) : Colors.transparent),
                    borderRadius: BorderRadius.circular(6),
                    border: isActive
                        ? Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.45), width: 1)
                        : null,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 10 : 12, vertical: isDesktop ? 8.5 : 11.0),
                  child: Row(
                    children: [
                      Icon(item['icon'], color: iconColor, size: iconSize),
                      SizedBox(width: isDesktop ? 8 : 10),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _getTranslatedSidebarLabel(context, item['title']),
                            style: TextStyle(
                              color: textColor,
                              fontSize: isTa ? (fontSize - 0.5) : fontSize,
                              fontWeight: isActive ? FontWeight.bold : (isHovered ? FontWeight.w600 : FontWeight.w500),
                            ),
                          ),
                        ),
                      ),
                      if (isActive)
                        Icon(Icons.chevron_right, color: const Color(0xFF38BDF8), size: isDesktop ? 14 : 16),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getTranslatedSidebarLabel(BuildContext context, String title) {
    final loc = AppLocalizations.of(context);
    switch(title) {
      case 'Dashboard': return loc?.dashboard ?? title;
      case 'ID Card Benefits': return loc?.idCardBenefits ?? title;
      case 'My Details': return loc?.myDetails ?? title;
      case 'Coordinators': return loc?.coordinators ?? title;
      case 'Members': return loc?.members ?? title;
      case 'Events': return loc?.events ?? title;
      case 'Payments': return loc?.payments ?? title;
      case 'Donations':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'நன்கொடைகள்' : 'Donations';
      case 'Reports': return loc?.reports ?? title;
      case 'Received Applications':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'புதிய பதிவு கோரிக்கைகள்' : 'New Registrations';
      case 'Update Requests': return loc?.updateRequests ?? title;
      case 'Payment Requests': return loc?.paymentRequests ?? title;
      case 'Doctors':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'மருத்துவர்கள்' : 'Doctors';
      case 'Lawyers':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'வழக்கறிஞர்கள்' : 'Lawyers';
      case 'Doctors & Lawyers':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'மருத்துவர்கள் & வழக்கறிஞர்கள்' : 'Doctors & Lawyers';
      case 'Attendance':
        final isTa = Provider.of<LocaleProvider>(context, listen: false).locale.languageCode == 'ta';
        return isTa ? 'வருகைப் பதிவு' : 'Attendance';
      case 'Logout': return loc?.logout ?? title;
      default: return title;
    }
  }

  Widget _buildMenuItem(Map<String, dynamic> item, bool isCollapsed) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final isActive = _activeItem == item['title'];
    final isLogout = item['title'] == 'Logout';
    final isMemberDisabledMenu = widget.userRole == 3 && 
        _isMemberDisabled && 
        item['title'] != 'Dashboard' && 
        item['title'] != 'Logout';
    bool isHovered = false;

    final double outerVPad = isDesktop ? 4.5 : 6.0;
    final double innerVPad = isDesktop ? 10.0 : 13.0;
    final double iconSize = isDesktop ? 18.0 : 22.0;
    final double fontSize = isDesktop ? 13.5 : 15.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 8 : (isDesktop ? 8 : 12), vertical: outerVPad),
      child: StatefulBuilder(
        builder: (context, setMenuItemState) {
          final isHighlighted = (isActive || isHovered) && !isMemberDisabledMenu;
          final iconColor = isMemberDisabledMenu 
              ? Colors.white30 
              : (isLogout 
                  ? Colors.red 
                  : (isHighlighted ? const Color(0xFF0EA5E9) : Colors.white70));
          final textColor = isMemberDisabledMenu 
              ? Colors.white30 
              : (isHighlighted ? Colors.white : Colors.white70);
          final label = _getTranslatedSidebarLabel(context, item['title']);

          return MouseRegion(
            cursor: isMemberDisabledMenu ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
            child: InkWell(
              onHover: (hovering) {
                if (!isMemberDisabledMenu) {
                  setMenuItemState(() {
                    isHovered = hovering;
                  });
                }
              },
              onTap: () async {
                if (isMemberDisabledMenu) {
                  showStatusDialog(
                    context,
                    title: 'Account Disabled',
                    message: 'Your account has been disabled by the administrator. Access to menu sections is restricted.',
                    type: DialogType.warning,
                  );
                  return;
                }
                if (item['title'] == 'Logout') {
                  _handleLogout();
                  return;
                }
                if (item['title'] == 'Dashboard') {
                  _fetchStats();
                  _fetchPaymentDetails();
                }
                if (item['title'] == _activeItem) {
                  // Force a refresh
                  _fetchStats();
                  _fetchPaymentDetails();
                  final currentItem = _activeItem;
                  setState(() => _activeItem = '');
                  Future.delayed(Duration.zero, () {
                    if (mounted) setState(() => _activeItem = currentItem);
                  });
                } else {
                  _navigateTo(item['title']);
                }
                
                // Close the hamburger menu (drawer) if we're on mobile/tablet
                final isDesktop = MediaQuery.of(context).size.width >= 900;
                if (!isDesktop && mounted) {
                  Navigator.pop(context);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Opacity(
                opacity: isMemberDisabledMenu ? 0.45 : 1.0,
                child: Builder(
                  builder: (context) {
                    Widget content = Tooltip(
                      message: isCollapsed ? label : '',
                      preferBelow: false,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: isHighlighted ? Colors.white.withOpacity(0.08) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: isHighlighted 
                              ? Border.all(color: (isLogout ? Colors.red : const Color(0xFF0EA5E9)).withOpacity(0.4)) 
                              : null,
                        ),
                        padding: EdgeInsets.symmetric(vertical: innerVPad),
                        child: isCollapsed
                            ? Center(
                                child: Icon(item['icon'], color: iconColor, size: iconSize),
                              )
                            : Row(
                                children: [
                                  const SizedBox(width: 12),
                                  Icon(item['icon'], color: iconColor, size: iconSize),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.clip,
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: Localizations.localeOf(context).languageCode == 'ta' ? (fontSize - 0.5) : fontSize,
                                        fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (isHighlighted)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: Icon(Icons.chevron_right, color: isLogout ? Colors.red : const Color(0xFF0EA5E9), size: isDesktop ? 16 : 18),
                                    ),
                                ],
                              ),
                      ),
                    );

                    if (item['title'] == 'ID Card Benefits' && _blinkController != null && !isActive && !isMemberDisabledMenu) {
                      return AnimatedBuilder(
                        animation: _blinkController!,
                        builder: (context, child) {
                          return Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFC49A3C).withOpacity(0.25 * _blinkController!.value),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFC49A3C).withOpacity(0.6 * _blinkController!.value),
                                width: 1.5,
                              ),
                            ),
                            child: child,
                          );
                        },
                        child: content,
                      );
                    }

                    return content;
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSidebarToggleItem(bool isTa, bool isCollapsed) {
    bool isHovered = false;
    final toggleLabel = isCollapsed 
        ? (isTa ? 'மெனுவைக் காட்டு' : 'Expand Menu') 
        : (isTa ? 'மெனுவை மறை' : 'Hide Menu');
    final toggleIcon = isCollapsed ? Icons.menu : Icons.menu_open;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      child: StatefulBuilder(
        builder: (context, setToggleState) {
          return Tooltip(
            message: isCollapsed ? toggleLabel : '',
            preferBelow: false,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setToggleState(() => isHovered = true),
              onExit: (_) => setToggleState(() => isHovered = false),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _isSidebarCollapsed = !_isSidebarCollapsed;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: isHovered ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isHovered ? Colors.white24 : Colors.white12,
                      width: 1,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: isCollapsed
                      ? Center(
                          child: Icon(
                            toggleIcon,
                            color: isHovered ? Colors.white : Colors.white70,
                            size: 18,
                          ),
                        )
                      : Row(
                          children: [
                            const SizedBox(width: 12),
                            Icon(
                              toggleIcon,
                              color: isHovered ? Colors.white : Colors.white70,
                              size: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                toggleLabel,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.clip,
                                style: TextStyle(
                                  color: isHovered ? Colors.white : Colors.white70,
                                  fontSize: isTa ? 13.0 : 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 700;
        
        if (isMobile) {
          final topPadding = MediaQuery.of(context).padding.top;
          return Container(
            color: const Color(0xFF2D1B18),
            padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 12),
            child: Column(
              children: [
                // Top Row: Hamburger, Logo, Title
                // Top Row: Hamburger, Logo, Action Icons, Search
                Row(
                  children: [
                    Builder(
                      builder: (context) => IconButton(
                        icon: const Icon(Icons.menu, color: Colors.white),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        image: DecorationImage(
                          image: AssetImage('assets/images/poondurai kaadaikulam image.png'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.userRole != 3) ...[
                      _buildNotificationIcon(Icons.person_add_alt_1, Colors.orange, _notificationsCount, _seenUpdateRequestsCount, 'Update Requests'),
                      const SizedBox(width: 4),
                      _buildNotificationIcon(Icons.notifications_none, Colors.red, _approvalsCount, _seenApprovalsCount, 'Received Applications'),
                      const SizedBox(width: 4),
                      _buildMemberNotificationIcon(iconColor: const Color(0xFFC49A3C)),
                      const SizedBox(width: 4),
                    ] else ...[
                      _buildMemberNotificationIcon(),
                      const SizedBox(width: 12),
                    ],
                    IconButton(
                      icon: _isRefreshingPage
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh, color: Colors.white),
                      tooltip: 'Refresh',
                      onPressed: _isRefreshingPage ? null : _refreshCurrentPage,
                    ),
                    IconButton(
                      icon: Icon(
                        _showMobileSearchBar ? Icons.close : Icons.search,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _showMobileSearchBar = !_showMobileSearchBar;
                          if (!_showMobileSearchBar) {
                            _globalSearchController.clear();
                            _submittedGlobalSearchQuery = '';
                          }
                        });
                        if (!_showMobileSearchBar) {
                          FocusManager.instance.primaryFocus?.unfocus();
                        }
                      },
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  child: _showMobileSearchBar
                      ? Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _globalSearchController,
                                    onSubmitted: _handleSearchSubmit,
                                    onChanged: (val) => setState(() {}),
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: AppLocalizations.of(context)?.searchPlaceholder ?? 'Search ...',
                                      hintStyle: TextStyle(color: Colors.white54),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.search, color: Colors.white70, size: 20),
                                  onPressed: () => _handleSearchSubmit(_globalSearchController.text),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
        }

        // Desktop View (height: 72, perfectly aligned with sidebar header)
        return Container(
          height: 72,
          decoration: const BoxDecoration(
            color: Color(0xFF2D1B18),
            border: Border(
              bottom: BorderSide(
                color: Colors.white24,
                width: 1,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: AssetImage('assets/images/poondurai kaadaikulam image.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                AppLocalizations.of(context)?.appTitle ?? 'Poondurai Kaadai Kulam',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(width: 16),
              // Flexible spacer on the left to help center
              const Spacer(),
              
              // Search Bar
              Flexible(
                flex: 2,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _globalSearchController,
                          onSubmitted: _handleSearchSubmit,
                          onChanged: (val) => setState(() {}),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: AppLocalizations.of(context)?.searchPlaceholder ?? 'Search ...',
                            hintStyle: const TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.search, color: Colors.white70, size: 20),
                        onPressed: () => _handleSearchSubmit(_globalSearchController.text),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                      if (!kIsWeb && widget.userRole != 3) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.qr_code_scanner, color: Color(0xFFC49A3C), size: 22),
                          onPressed: _openQrScanner,
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          tooltip: 'Scan Member ID Card QR',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const Spacer(),
              
              // Right Side Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLanguageSwitcher(context),
                  const SizedBox(width: 12),
                  if (widget.userRole != 3) ...[
                    if (!kIsWeb) ...[
                      IconButton(
                        icon: const Icon(Icons.qr_code_scanner, color: Color(0xFFC49A3C), size: 26),
                        onPressed: _openQrScanner,
                        tooltip: 'Scan Member QR Code',
                      ),
                      const SizedBox(width: 8),
                    ],
                    _buildNotificationIcon(Icons.person_add_alt_1, Colors.orange, _notificationsCount, _seenUpdateRequestsCount, 'Update Requests'),
                    const SizedBox(width: 8),
                    _buildNotificationIcon(Icons.notifications_none, Colors.red, _approvalsCount, _seenApprovalsCount, 'Received Applications'),
                    const SizedBox(width: 8),
                    _buildMemberNotificationIcon(iconColor: const Color(0xFFC49A3C)),
                    const SizedBox(width: 12),
                  ] else ...[
                    _buildMemberNotificationIcon(),
                    const SizedBox(width: 12),
                  ],
                  Container(width: 1, height: 30, color: Colors.white24),
                  const SizedBox(width: 12),
                  _buildProfileMenu(),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationIcon(IconData icon, Color color, int count, int seenCount, String targetPage) {
    int unreadCount = count > seenCount ? count - seenCount : 0;
    return Badge(
      label: Text(unreadCount.toString()),
      isLabelVisible: unreadCount > 0,
      backgroundColor: color == Colors.white ? Colors.red : color,
      child: IconButton(
        icon: Icon(icon, color: color, size: 30),
        onPressed: () {
          if (targetPage == 'Update Requests') {
            setState(() => _seenUpdateRequestsCount = count);
            _saveSeenCounts();
          } else if (targetPage == 'Received Applications') {
            setState(() => _seenApprovalsCount = count);
            _saveSeenCounts();
          }
          _navigateTo(targetPage);
        },
        tooltip: targetPage,
      ),
    );
  }

  Widget _buildMemberNotificationIcon({Color iconColor = Colors.red}) {
    return Badge(
      label: Text(_memberUnreadCount.toString()),
      isLabelVisible: _memberUnreadCount > 0,
      backgroundColor: Colors.red,
      child: IconButton(
        icon: Icon(Icons.notifications_none, color: iconColor, size: 28),
        onPressed: _showMemberNotificationsDialog,
        tooltip: 'Notifications',
      ),
    );
  }

  bool _isNotificationsDialogOpen = false;

  Future<void> _showMemberNotificationsDialog() async {
    if (_isNotificationsDialogOpen) return;
    _isNotificationsDialogOpen = true;
    try {
      await _fetchMemberNotifications();
      if (!mounted) return;

      final ScrollController notifScrollController = ScrollController();

      await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final unreadNotifications = _memberNotifications.where((n) => n['is_read'] != true).toList();
            final readNotifications = _memberNotifications.where((n) => n['is_read'] == true).toList();

            Widget buildNotificationItem(dynamic item, bool isUnread) {
              final title = item['title'] ?? 'Notification';
              final message = item['message'] ?? '';
              final rejectReason = item['reject_reason'] ?? '';
              Map<String, dynamic>? meta;
              final rawMeta = item['metadata'];
              if (rawMeta is Map) {
                meta = Map<String, dynamic>.from(rawMeta);
              } else if (rawMeta is String && rawMeta.trim().isNotEmpty) {
                try {
                  final decoded = jsonDecode(rawMeta);
                  if (decoded is Map) meta = Map<String, dynamic>.from(decoded);
                } catch (_) {}
              }
              final String coordName = (meta?['coordinator_name'] ?? '').toString().trim();
              final String coordId = (meta?['coordinator_id'] ?? '').toString().trim();
              final String coordImg = (meta?['coordinator_image'] ?? '').toString().trim();
              final List<String> assignedVillages = (meta?['villages'] is List)
                  ? (meta!['villages'] as List).map((v) => v.toString().trim()).where((v) => v.isNotEmpty).toList()
                  : [];
              final String hierarchy = [
                (meta?['panchayat'] ?? '').toString().trim(),
                (meta?['taluk'] ?? '').toString().trim(),
                (meta?['district'] ?? '').toString().trim(),
              ].where((s) => s.isNotEmpty).join(' • ');
              final bool hasCoordAssignment = coordName.isNotEmpty || assignedVillages.isNotEmpty;

              Widget? buildCoordAssignmentBox({bool compact = false}) {
                if (!hasCoordAssignment) return null;
                final imgUrl = (coordImg.isNotEmpty && coordImg.toLowerCase() != 'null')
                    ? '${ApiConfig.baseUrl}/assets/uploads/$coordImg'
                    : null;
                final initial = coordName.isNotEmpty ? coordName[0].toUpperCase() : 'C';
                return Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(top: compact ? 8 : 12),
                  padding: EdgeInsets.all(compact ? 8 : 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE6D5C3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: compact ? 18 : 22,
                        backgroundColor: const Color(0xFF5D1712).withValues(alpha: 0.12),
                        backgroundImage: imgUrl != null ? NetworkImage(imgUrl) : null,
                        onBackgroundImageError: imgUrl != null ? (_, __) {} : null,
                        child: imgUrl == null
                            ? Text(
                                initial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5D1712),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              coordId.isNotEmpty ? '$coordName ($coordId)' : coordName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D1B18),
                              ),
                            ),
                            if (assignedVillages.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Village: ${assignedVillages.join(', ')}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF5D1712),
                                ),
                              ),
                            ],
                            if (hierarchy.isNotEmpty) ...[
                              const SizedBox(height: 1),
                              Text(
                                hierarchy,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              final createdAtRaw = item['created_at'];
              String createdAt = '';
              if (createdAtRaw != null) {
                try {
                  createdAt = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(createdAtRaw.toString()).toLocal());
                } catch (_) {}
              }
              final lowerTitle = title.toString().toLowerCase();
              final bool isRejected = lowerTitle.contains('reject');
              final bool isNegative = isRejected ||
                  lowerTitle.contains('remov') ||
                  lowerTitle.contains('revok') ||
                  lowerTitle.contains('disabl');
              final bool isPositive = !isNegative &&
                  (lowerTitle.contains('approv') ||
                      lowerTitle.contains('grant') ||
                      lowerTitle.contains('enabl'));
              final IconData cardIcon = isNegative
                  ? (isRejected || lowerTitle.contains('disabl') ? Icons.cancel : Icons.remove_circle_outline)
                  : (isPositive ? Icons.check_circle : Icons.notifications_active);
              final Color cardIconColor = isNegative
                  ? Colors.red
                  : (isPositive ? Colors.green : const Color(0xFF5D1712));

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  if (isUnread) {
                    final notifId = item['id'] ?? item['Id'] ?? item['ID'];
                    setDialogState(() {
                      item['is_read'] = true;
                    });
                    setState(() {
                      _memberUnreadCount = _memberNotifications.where((n) => n['is_read'] != true).length;
                    });
                    if (notifId != null) {
                      try {
                        await http.post(Uri.parse('${ApiConfig.baseUrl}/api/notifications/mark-read-item/$notifId'));
                      } catch (e) {
                        debugPrint('Error marking notification as read: $e');
                      }
                    }
                  }
                  if (!context.mounted) return;
                  await showDialog(
                    context: context,
                    builder: (detailCtx) {
                      final screenWidth = MediaQuery.of(detailCtx).size.width;
                      final double dialogWidth = screenWidth < 540 ? screenWidth * 0.88 : 480.0;
                      return AlertDialog(
                        backgroundColor: Colors.white,
                        surfaceTintColor: Colors.transparent,
                        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        title: SizedBox(
                          width: dialogWidth,
                          child: Row(
                            children: [
                              Icon(
                                cardIcon,
                                color: cardIconColor,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isNegative ? Colors.red.shade900 : const Color(0xFF2D1B18),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 20, color: Colors.black54),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: 'Close',
                                onPressed: () => Navigator.pop(detailCtx),
                              ),
                            ],
                          ),
                        ),
                        content: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: dialogWidth,
                            maxWidth: dialogWidth,
                            maxHeight: 340,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (createdAt.isNotEmpty) ...[
                                  Text(createdAt, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                                  const SizedBox(height: 10),
                                ],
                                if (message.toString().isNotEmpty)
                                  Text(message.toString(), style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),
                                if (buildCoordAssignmentBox(compact: false) != null) buildCoordAssignmentBox(compact: false)!,
                                if (rejectReason.toString().trim().isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.red.shade200),
                                    ),
                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          const TextSpan(
                                            text: 'Reason: ',
                                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13),
                                          ),
                                          TextSpan(
                                            text: rejectReason.toString(),
                                            style: const TextStyle(color: Colors.black87, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(detailCtx),
                            child: const Text('Close', style: TextStyle(color: Color(0xFF5D1712))),
                          ),
                        ],
                      );
                    },
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isNegative
                        ? Colors.red.shade50
                        : (isUnread ? const Color(0xFFFFF8E1) : const Color(0xFFF8FAFC)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isNegative
                          ? Colors.red.shade200
                          : (isUnread ? const Color(0xFF5D1712).withValues(alpha: 0.3) : Colors.black12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (isUnread) ...[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF5D1712),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Icon(
                            cardIcon,
                            color: cardIconColor,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                                fontSize: 14,
                                color: isNegative ? Colors.red.shade900 : const Color(0xFF2D1B18),
                              ),
                            ),
                          ),
                          if (createdAt.isNotEmpty) ...[
                            Text(
                              createdAt,
                              style: const TextStyle(fontSize: 10, color: Colors.black45),
                            ),
                            const SizedBox(width: 4),
                          ],
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.black45),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Delete Notification',
                            onPressed: () async {
                              final notifId = item['id'] ?? item['Id'] ?? item['ID'];
                              if (notifId != null) {
                                try {
                                  final res = await http.delete(Uri.parse('${ApiConfig.baseUrl}/api/notifications/$notifId'));
                                  debugPrint('Delete notification status: ${res.statusCode} ${res.body}');
                                } catch (e) {
                                  debugPrint('Error deleting notification: $e');
                                }
                              }
                              setDialogState(() {
                                _memberNotifications.remove(item);
                              });
                              setState(() {
                                _memberUnreadCount = _memberNotifications.where((n) => n['is_read'] != true).length;
                              });
                            },
                          ),
                        ],
                      ),
                      if (message.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          message,
                          style: TextStyle(
                            fontSize: 13,
                            color: isUnread ? Colors.black87 : Colors.black54,
                          ),
                        ),
                      ],
                      if (buildCoordAssignmentBox(compact: true) != null) buildCoordAssignmentBox(compact: true)!,
                      if (rejectReason.toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: RichText(
                            text: TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Reason: ',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 12),
                                ),
                                TextSpan(
                                  text: rejectReason.toString(),
                                  style: const TextStyle(color: Colors.black87, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }

            Widget buildSectionHeader(String label, int count, Color dotColor) {
              return Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$label ($count)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF5D1712),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              );
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              contentPadding: const EdgeInsets.fromLTRB(20, 0, 10, 12),
              title: Row(
                children: [
                  const Icon(Icons.notifications, color: Color(0xFF5D1712)),
                  const SizedBox(width: 8),
                  const Text(
                    'Notifications',
                    style: TextStyle(color: Color(0xFF5D1712), fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              content: SizedBox(
                width: _memberNotifications.isEmpty ? 340 : 450,
                child: _memberNotifications.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.notifications_none, size: 36, color: Colors.black26),
                            SizedBox(height: 8),
                            Text(
                              'No notifications found.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54, fontSize: 14),
                            ),
                          ],
                        ),
                      )
                    : ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.6,
                        ),
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                          child: RawScrollbar(
                            controller: notifScrollController,
                            thumbVisibility: true,
                            trackVisibility: true,
                            thickness: 4,
                            radius: const Radius.circular(8),
                            trackRadius: const Radius.circular(8),
                            thumbColor: const Color(0xFF5D1712).withOpacity(0.45),
                            trackColor: const Color(0xFF5D1712).withOpacity(0.08),
                            crossAxisMargin: 2,
                            child: ListView(
                              controller: notifScrollController,
                              shrinkWrap: true,
                              padding: const EdgeInsets.only(right: 12, top: 2, bottom: 4),
                              children: [
                                buildSectionHeader('Unread', unreadNotifications.length, Colors.red),
                                if (unreadNotifications.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      'No unread notifications.',
                                      style: TextStyle(fontSize: 12, color: Colors.black45),
                                    ),
                                  )
                                else
                                  ...unreadNotifications.map((item) => buildNotificationItem(item, true)),
                                const Divider(height: 16),
                                buildSectionHeader('Read', readNotifications.length, Colors.green),
                                if (readNotifications.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      'No read notifications.',
                                      style: TextStyle(fontSize: 12, color: Colors.black45),
                                    ),
                                  )
                                else
                                  ...readNotifications.map((item) => buildNotificationItem(item, false)),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
              actions: [
                if (unreadNotifications.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      setDialogState(() {
                        for (final item in _memberNotifications) {
                          item['is_read'] = true;
                        }
                      });
                      setState(() {
                        _memberUnreadCount = 0;
                      });
                      try {
                        await http.post(Uri.parse('${ApiConfig.baseUrl}/api/notifications/mark-read/${widget.userId}'));
                      } catch (e) {
                        debugPrint('Error marking all notifications as read: $e');
                      }
                    },
                    child: const Text('Mark All Read', style: TextStyle(color: Color(0xFF5D1712))),
                  ),
                if (_memberNotifications.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      try {
                        await http.delete(Uri.parse('${ApiConfig.baseUrl}/api/notifications/clear/${widget.userId}'));
                      } catch (e) {
                        debugPrint('Error clearing notifications: $e');
                      }
                      setDialogState(() {
                        _memberNotifications.clear();
                      });
                      setState(() {
                        _memberUnreadCount = 0;
                      });
                    },
                    child: const Text('Clear All', style: TextStyle(color: Colors.red)),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close', style: TextStyle(color: Color(0xFF5D1712))),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() => notifScrollController.dispose());
    } finally {
      _isNotificationsDialogOpen = false;
    }
  }

  Widget _buildLanguageSwitcher(BuildContext context, {bool inDrawer = false}) {
    final localeProvider = Provider.of<LocaleProvider>(context);
    final isEnglish = localeProvider.locale.languageCode == 'en';

    return InkWell(
      onTap: () {
        localeProvider.setLocale(Locale(isEnglish ? 'ta' : 'en'));
      },
      borderRadius: BorderRadius.circular(inDrawer ? 8 : 20),
      child: Container(
        width: inDrawer ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: inDrawer ? 10 : 6),
        decoration: BoxDecoration(
          color: inDrawer ? Colors.white.withOpacity(0.05) : Colors.black45,
          borderRadius: BorderRadius.circular(inDrawer ? 8 : 20),
          border: Border.all(color: Colors.white30),
        ),
        child: Row(
          mainAxisSize: inDrawer ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: inDrawer ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Icon(Icons.language, color: Colors.white, size: inDrawer ? 18 : 16),
            const SizedBox(width: 8),
            Text(
              isEnglish ? 'தமிழ்' : 'English',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: inDrawer ? 14 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _statsTimer?.cancel();
      _sessionWatchdogTimer?.cancel();
      await FcmService.clearTokenOnLogout(widget.userId);
      final prefs = await SharedPreferences.getInstance();
      await SessionManager.clearSession(prefs);
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    }
  }

  Widget _buildProfileMenu({bool inDrawer = false}) {
    if (inDrawer) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => _isDrawerProfileExpanded = !_isDrawerProfileExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFF5D1712),
                      child: Icon(Icons.person, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.userName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.userRole == 2
                                ? 'COORDINATOR'
                                : (widget.userRole == 3 ? (AppLocalizations.of(context)?.memberRole.toUpperCase() ?? 'MEMBER') : 'MANAGER'),
                            style: const TextStyle(color: Colors.cyan, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _isDrawerProfileExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: _isDrawerProfileExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(color: Colors.white12, height: 1),
                  InkWell(
                    onTap: () {
                      setState(() => _isDrawerProfileExpanded = false);
                      Navigator.of(context).pop();
                      _showChangePasswordDialog();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.key_outlined, size: 18, color: Color(0xFFFFD54F)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.changePassword ?? 'Change Password',
                              style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1, indent: 14, endIndent: 14),
                  InkWell(
                    onTap: () {
                      setState(() => _isDrawerProfileExpanded = false);
                      Navigator.of(context).pop();
                      _handleLogout();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.logout, size: 18, color: Color(0xFFFF8A80)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.logout ?? 'Logout',
                              style: const TextStyle(fontSize: 14, color: Color(0xFFFF8A80), fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: (value) async {
        if (value == 'logout') {
          _handleLogout();
        } else if (value == 'change_password') {
          _showChangePasswordDialog();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'change_password',
          child: Row(
            children: [
              const Icon(Icons.key, size: 18, color: Color(0xFF5D1712)),
              const SizedBox(width: 12),
              Text(AppLocalizations.of(context)?.changePassword ?? 'Change Password', style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              const Icon(Icons.logout, size: 18, color: Colors.red),
              const SizedBox(width: 12),
              Text(AppLocalizations.of(context)?.logout ?? 'Logout', style: const TextStyle(fontSize: 14, color: Colors.red)),
            ],
          ),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(widget.userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              Text(
                widget.userRole == 2 ? 'COORDINATOR' : (widget.userRole == 3 ? 'MEMBER' : 'MANAGER'), 
                style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)
              ),
            ],
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF5D1712),
            child: Icon(Icons.person, color: Colors.white, size: 24),
          ),
          const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 20),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    if (widget.userRole == 3) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final visibleCards = !kIsWeb ? (widget.userRole == 2 ? 3 : 4) : (widget.userRole == 2 ? 2 : 3);
        final cardWidth = isMobile
            ? (constraints.maxWidth - 12) / 2
            : ((constraints.maxWidth - (24 * (visibleCards - 1))) / visibleCards).clamp(0.0, 260.0);

        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
          spacing: isMobile ? 12 : 24,
          runSpacing: isMobile ? 12 : 24,
          children: [
            if (widget.userRole != 2)
              _StatCard(
                title: AppLocalizations.of(context)?.statCoordinators ?? 'COORDINATORS',
                value: _isLoadingStats ? '...' : _coordinatorsCount.toString(),
                color: const Color(0xFF5D1712),
                width: cardWidth,
                icon: Icons.shopping_cart_outlined,
                onTap: () => _navigateTo('Coordinators'),
              ),
            _StatCard(
              title: AppLocalizations.of(context)?.statTotalMembers ?? 'TOTAL MEMBERS',
              value: _isLoadingStats ? '...' : _membersCount.toString(),
              color: const Color(0xFF0EA5E9),
              width: cardWidth,
              icon: Icons.group_outlined,
              onTap: () => _navigateTo('Members'),
            ),
            _StatCard(
              title: AppLocalizations.of(context)?.statApprovals ?? 'APPROVALS',
              value: _isLoadingStats ? '...' : _approvalsCount.toString(),
              color: const Color(0xFF06B6D4),
              width: cardWidth,
              icon: Icons.person_outline,
              onTap: () {
                _navigateTo('Received Applications');
              },
            ),
            if (!kIsWeb)
              _StatCard(
                title: 'SCAN MEMBER QR',
                value: 'SCAN',
                color: const Color(0xFFC49A3C),
                width: cardWidth,
                icon: Icons.qr_code_scanner,
                onTap: _openQrScanner,
              ),
          ],
        ));
      },
    );
  }

  Widget _buildMyCoordinatorCard() {
    if (_isLoadingCoordinator) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_myCoordinator == null) {
      final isDesktop = MediaQuery.of(context).size.width >= 800;
      return Align(
        alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_pin, color: Color(0xFF5D1712), size: 28),
                  const SizedBox(width: 12),
                  Text(
                    AppLocalizations.of(context)?.coordinatorDetails ?? 'My Coordinator Details',
                    style: const TextStyle(
                      color: Color(0xFF5D1712),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text('No coordinator assigned yet.', style: TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      );
    }

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return Align(
      alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_pin, color: Color(0xFF5D1712), size: 28),
                const SizedBox(width: 12),
                Text(
                  AppLocalizations.of(context)?.coordinatorDetails ?? 'My Coordinator Details',
                  style: TextStyle(
                    color: Color(0xFF5D1712),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 32,
              runSpacing: 16,
              children: [
                _buildCoordinatorInfo(AppLocalizations.of(context)?.nameHeader ?? 'Name', _myCoordinator!['Name']?.toString() ?? 'N/A'),
                _buildCoordinatorInfo(AppLocalizations.of(context)?.mobileLabel ?? 'Mobile', _myCoordinator!['Phonenumber']?.toString() ?? 'N/A'),
                _buildCoordinatorInfo(AppLocalizations.of(context)?.villageLabel ?? 'Village', _myCoordinator!['Village']?.toString() ?? 'N/A'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoordinatorInfo(String label, String value) {
    return Text.rich(
      TextSpan(
        text: '$label: ',
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Color(0xFF2D1B18),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFilterTab('UNPAID', AppLocalizations.of(context)?.unpaidDetails ?? 'Unpaid Events', Icons.pending_actions_outlined),
            _buildFilterTab('PAID', AppLocalizations.of(context)?.paidEvents ?? 'Paid Events', Icons.check_circle_outline),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTab(String filterValue, String label, IconData icon) {
    final isSelected = _paymentFilter == filterValue;
    return GestureDetector(
      onTap: () {
        setState(() {
          _paymentFilter = filterValue;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected 
              ? const LinearGradient(
                  colors: [const Color(0xFF5D1712), const Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF5D1712).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF64748B),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentTable() {
    if (_isLoadingPayments) {
      return const Padding(
        padding: EdgeInsets.all(40.0),
        child: LoadingSpinner(message: 'Fetching payment details...'),
      );
    }

    final totalPending = _pendingPayments
        .where((payment) => (payment['balanceamount'] ?? 0.0) > 0)
        .fold(0.0, (sum, item) => sum + (item['balanceamount'] ?? 0.0));

    final totalPaid = _pendingPayments
        .where((payment) {
          final bal = double.tryParse(payment['balanceamount']?.toString() ?? '0.0') ?? 0.0;
          return bal <= 0;
        })
        .fold(0.0, (sum, item) {
          final double tax = double.tryParse(item['TaxAmount']?.toString() ?? '0.0') ?? 0.0;
          return sum + tax;
        });

    final filteredPayments = _pendingPayments.where((payment) {
      final balance = double.tryParse(payment['balanceamount']?.toString() ?? '0.0') ?? 0.0;
      final isPaid = balance <= 0;
      
      bool matchesFilter = false;
      if (_paymentFilter == 'PAID') {
        matchesFilter = isPaid;
      } else {
        matchesFilter = !isPaid;
      }

      final query = _submittedGlobalSearchQuery.trim().toLowerCase();
      if (matchesFilter && query.isNotEmpty) {
        final eventName = (payment['EventName']?.toString() ?? '').toLowerCase();
        final year = (payment['year']?.toString() ?? '').toLowerCase();
        final fid = (payment['Fid']?.toString() ?? '').toLowerCase();
        final familyHead = (payment['FamilyHeadName']?.toString() ?? '').toLowerCase();
        
        matchesFilter = eventName.contains(query) || 
                        year.contains(query) || 
                        fid.contains(query) ||
                        familyHead.contains(query);
      }

      return matchesFilter;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final columns = isMobile ? 1 : (constraints.maxWidth > 900 ? 3 : 2);
        final cardWidth = (constraints.maxWidth - (16 * (columns - 1))) / columns;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTotalPendingCard(totalPending, totalPaid),
            const SizedBox(height: 20),
            if (filteredPayments.isEmpty)
              Builder(
                builder: (context) {
                  final bool hasSearchQuery = _submittedGlobalSearchQuery.trim().isNotEmpty;
                  final bool isTamil = Localizations.localeOf(context).languageCode == 'ta';
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(40),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          hasSearchQuery
                              ? Icons.search_off
                              : (_paymentFilter == 'PAID'
                                  ? Icons.payment_outlined
                                  : Icons.check_circle_outline),
                          color: hasSearchQuery
                              ? Colors.grey
                              : (_paymentFilter == 'PAID' ? Colors.grey : Colors.green),
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          hasSearchQuery
                              ? (isTamil ? 'முடிவுகள் எதுவும் இல்லை' : 'No results found')
                              : (_paymentFilter == 'PAID'
                                  ? (isTamil ? 'செலுத்திய கட்டணங்கள் எதுவும் இல்லை' : 'No paid payments found')
                                  : (isTamil ? 'நிலுவைக் கட்டணங்கள் எதுவும் இல்லை' : 'No pending payments found')),
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              )
            else
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: filteredPayments.asMap().entries.map((entry) {
                  final index = entry.key;
                  final payment = entry.value;
                  return _buildPaymentCard(payment, index, cardWidth);
                }).toList(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTotalPendingCard(double totalPending, double totalPaid) {
    final isPaidFilter = _paymentFilter == 'PAID';
    final amount = isPaidFilter ? totalPaid : totalPending;
    final title = isPaidFilter ? (AppLocalizations.of(context)?.totalPaidAmount ?? 'TOTAL PAID AMOUNT') : (AppLocalizations.of(context)?.totalPendingAmount ?? 'TOTAL PENDING AMOUNT');
    final subtitle = isPaidFilter ? (AppLocalizations.of(context)?.paidBalanceFromAllEvents ?? 'Total amount received from paid events') : (AppLocalizations.of(context)?.pendingBalanceFromAllEvents ?? 'Pending balance from all events');

    if (amount <= 0) {
      return const SizedBox.shrink();
    }

    final isMobile = MediaQuery.of(context).size.width < 600;
    final formattedAmount = NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(amount);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D1B18), Color(0xFF2D1B18)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D1B18).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formattedAmount,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  formattedAmount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPaymentCard(Map<String, dynamic> payment, int index, double width) {
    final balance = double.tryParse(payment['balanceamount']?.toString() ?? '0.0') ?? 0.0;
    final tax = double.tryParse(payment['TaxAmount']?.toString() ?? '0.0') ?? 0.0;
    final paidAmount = payment['paidamount'] != null
        ? (double.tryParse(payment['paidamount'].toString()) ?? 0.0)
        : (tax - balance);
    final isPaid = balance <= 0;
    final isPartial = balance > 0 && balance < tax;
    final eventId = payment['Id'];
    final year = payment['year'];

    final hasPending = payment['has_pending'] == 1 || payment['has_pending'] == true || payment['has_pending']?.toString() == '1';
    final pendingAmount = double.tryParse(payment['pending_amount']?.toString() ?? '0.0') ?? 0.0;
    final remainingPayable = (balance - pendingAmount) > 0 ? (balance - pendingAmount) : 0.0;

    final Color badgeBgColor = hasPending
        ? const Color(0xFFFFF3E0)
        : (isPaid
            ? const Color(0xFFE8F5E9)
            : (isPartial ? const Color(0xFFE3F2FD) : const Color(0xFFFFEBEE)));
    final Color badgeTextColor = hasPending
        ? const Color(0xFFE65100)
        : (isPaid
            ? const Color(0xFF2E7D32)
            : (isPartial ? const Color(0xFF1565C0) : const Color(0xFFC62828)));
    final String statusText = hasPending
        ? 'UNDER VERIFICATION'
        : (isPaid ? (AppLocalizations.of(context)?.paidLabel ?? 'PAID') : (isPartial ? 'PARTIALLY PAID' : (AppLocalizations.of(context)?.unPaidLabel ?? 'UN PAID')));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              if (isPaid) {
                _showReceiptDialog(eventId);
              } else if (hasPending && remainingPayable <= 0) {
                showStatusDialog(
                  context,
                  title: 'Payment Under Verification',
                  message: 'The full remaining balance for this event has been submitted and is currently pending verification by the manager. Once approved, your payment status and balance will be updated automatically.',
                  type: DialogType.warning,
                );
              } else {
                _showPaymentDialog(eventId, year: year);
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isPaid
                                    ? const Color(0xFFE8F5E9)
                                    : const Color(0xFFFFF3E0),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPaid ? Icons.check_circle : (hasPending ? Icons.hourglass_top : Icons.payment),
                                color: isPaid ? Colors.green : (hasPending ? Colors.orange : Colors.orange),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                payment['EventName'] ?? 'N/A',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2D1B18),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isPaid ? Icons.receipt_long : Icons.chevron_right,
                        color: Colors.black26,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeBgColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasPending) ...[
                          Icon(Icons.hourglass_top, size: 12, color: badgeTextColor),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          statusText,
                          style: TextStyle(
                            color: badgeTextColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 24, color: const Color(0xFFE2E8F0)),
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.taxAmount ?? 'TAX AMOUNT',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black45,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '₹${tax.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.paidAmount ?? 'PAID AMOUNT',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black45,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '₹${paidAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.balanceAmount ?? 'BALANCE AMOUNT',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black45,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '₹${balance.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isPaid ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatefulWidget {
  final String title;
  final String value;
  final Color color;
  final double width;
  final IconData icon;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.width,
    required this.icon,
    this.onTap,
  });

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 600;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: AnimatedScale(
        scale: _isHovered ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          width: widget.width,
          constraints: BoxConstraints(minHeight: isCompact ? 70 : 100),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(_isHovered ? 0.45 : 0.3),
                blurRadius: _isHovered ? 20 : 12,
                offset: Offset(0, _isHovered ? 10 : 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Background watermark icon with animation
                  Positioned(
                    right: isCompact ? -5 : -10,
                    bottom: isCompact ? -5 : -10,
                    child: AnimatedScale(
                      scale: _isHovered ? 1.2 : 1.0,
                      duration: const Duration(milliseconds: 300),
                      child: AnimatedRotation(
                        turns: _isHovered ? 0.0 : -0.04,
                        duration: const Duration(milliseconds: 300),
                        child: Icon(
                          widget.icon,
                          size: isCompact ? 40 : 70,
                          color: Colors.white.withOpacity(0.15),
                        ),
                      ),
                    ),
                  ),
                  // Content
                  Padding(
                    padding: EdgeInsets.all(isCompact ? 10 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: isCompact ? 0.5 : 1,
                              fontSize: isCompact ? 10 : 13,
                            ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 2 : 6),
                        Text(
                          widget.value,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isCompact ? 20 : 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

