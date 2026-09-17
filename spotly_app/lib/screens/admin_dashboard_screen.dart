import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'login_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final AdminService _adminService = AdminService();
  final AuthService _authService = AuthService();

  Map<String, dynamic>? _stats;
  List<dynamic> _users = [];
  List<dynamic> _places = [];
  List<dynamic> _reviews = [];
  List<dynamic> _moments = [];
  List<dynamic> _reports = [];

  bool _loadingStats = true;
  bool _loadingList = false;
  bool _statsError = false;
  bool _unauthorized = false;

  String _userQuery = '';
  String _placeQuery = '';
  bool _placesReportedOnly = false;
  bool _reviewsReportedOnly = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this)
      ..addListener(_onTabChange);
    _loadStats();
    _loadUsers();
    _loadPlaces();
    _loadReviews();
    _loadMoments();
    _loadReports();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChange() {
    if (!_tabController.indexIsChanging && mounted) setState(() {});
  }

  // ── Data Loading ──────────────────────────────────────────────

  Future<void> _loadStats() async {
    setState(() {
      _loadingStats = true;
      _statsError = false;
    });
    try {
      final stats = await _adminService.getStats();
      if (mounted) setState(() => _stats = stats);
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('403') || e.toString().contains('Forbidden')) {
          setState(() => _unauthorized = true);
        } else {
          setState(() => _statsError = true);
        }
      }
    } finally {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<void> _loadUsers() async {
    setState(() => _loadingList = true);
    try {
      final result = await _adminService.getUsers(query: _userQuery);
      if (mounted) setState(() => _users = result['items'] ?? []);
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  Future<void> _loadPlaces({bool? reportedOnly}) async {
    final flag = reportedOnly ?? _placesReportedOnly;
    setState(() {
      _loadingList = true;
      _placesReportedOnly = flag;
    });
    try {
      final result = await _adminService.getPlaces(query: _placeQuery, reportedOnly: flag);
      if (mounted) setState(() => _places = result['items'] ?? []);
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  Future<void> _loadReviews({bool? reportedOnly}) async {
    final flag = reportedOnly ?? _reviewsReportedOnly;
    setState(() {
      _loadingList = true;
      _reviewsReportedOnly = flag;
    });
    try {
      final result = await _adminService.getReviews(reportedOnly: flag);
      if (mounted) setState(() => _reviews = result['items'] ?? []);
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  Future<void> _loadMoments() async {
    setState(() => _loadingList = true);
    try {
      final result = await _adminService.getMoments();
      if (mounted) setState(() => _moments = result['items'] ?? []);
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  Future<void> _loadReports() async {
    setState(() => _loadingList = true);
    try {
      final reports = await _adminService.getReports();
      if (mounted) setState(() => _reports = reports);
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  // ── Actions ───────────────────────────────────────────────────

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontSize: 13)),
      backgroundColor: error ? Colors.redAccent : const Color(0xFF2E3A5F),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A2340),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
        content: Text(message, style: const TextStyle(color: Colors.white60, fontSize: 14, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: SpotlyTheme.brandLavender,
              foregroundColor: SpotlyTheme.textIndigo,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _setRole(String userId, String role) async {
    try {
      await _adminService.updateUserRole(userId, role);
      _snack('Role updated to $role');
      _loadUsers();
    } catch (_) {
      _snack('Failed to update role', error: true);
    }
  }

  Future<void> _toggleBan(dynamic user, bool currentlyBanned) async {
    final userId = user['userId'] as String;
    final name = user['displayName'] as String? ?? 'this user';
    final ok = await _confirm(
      currentlyBanned ? 'Unban User' : 'Ban User',
      currentlyBanned
          ? 'Restore access for $name?'
          : 'Ban $name from the platform?',
    );
    if (!ok) return;
    try {
      if (currentlyBanned) {
        await _adminService.unbanUser(userId);
        _snack('$name unbanned');
      } else {
        await _adminService.banUser(userId);
        _snack('$name banned');
      }
      _loadUsers();
    } catch (_) {
      _snack('Failed to update ban status', error: true);
    }
  }

  Future<void> _deletePlace(String placeId, String name) async {
    final ok = await _confirm('Delete Place', 'Remove "$name" permanently?');
    if (!ok) return;
    try {
      await _adminService.deletePlace(placeId);
      _snack('Place deleted');
      _loadPlaces();
      _loadStats();
    } catch (_) {
      _snack('Failed to delete place', error: true);
    }
  }

  Future<void> _deleteReview(String reviewId, String userName) async {
    final ok = await _confirm('Delete Review', 'Remove review by $userName?');
    if (!ok) return;
    try {
      await _adminService.deleteReview(reviewId);
      _snack('Review deleted');
      _loadReviews();
      _loadStats();
    } catch (_) {
      _snack('Failed to delete review', error: true);
    }
  }

  Future<void> _deleteMoment(String momentId) async {
    final ok = await _confirm('Delete Moment', 'Remove this moment from the feed?');
    if (!ok) return;
    try {
      await _adminService.deleteMoment(momentId);
      _snack('Moment deleted');
      _loadMoments();
      _loadStats();
    } catch (_) {
      _snack('Failed to delete moment', error: true);
    }
  }

  Future<void> _resolveReport(String reportId, {required bool dismiss}) async {
    try {
      await _adminService.resolveReport(reportId, dismiss: dismiss);
      _snack(dismiss ? 'Report dismissed' : 'Report resolved');
      _loadReports();
      _loadStats();
    } catch (_) {
      _snack('Failed to update report', error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await _confirm('Sign Out', 'Leave the admin dashboard?');
    if (!ok) return;
    await _authService.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_unauthorized) {
      return Scaffold(
        backgroundColor: SpotlyTheme.backgroundNavy,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_rounded, color: Colors.redAccent, size: 40),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Access Denied',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your account does not have admin privileges.\nPlease sign in with an admin account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: SpotlyTheme.textMuted,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out'),
                    style: FilledButton.styleFrom(
                      backgroundColor: SpotlyTheme.brandLavender,
                      foregroundColor: SpotlyTheme.textIndigo,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: SpotlyTheme.backgroundNavy,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            const SizedBox(height: 4),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _OverviewTab(
                    stats: _stats,
                    loading: _loadingStats,
                    error: _statsError,
                    reports: _reports,
                    onRetry: _loadStats,
                    onReportsTap: () => _tabController.animateTo(5),
                  ),
                  _UsersTab(
                    users: _users,
                    loading: _loadingList,
                    query: _userQuery,
                    onSearch: (q) { _userQuery = q; _loadUsers(); },
                    onSetRole: _setRole,
                    onToggleBan: _toggleBan,
                  ),
                  _PlacesTab(
                    places: _places,
                    loading: _loadingList,
                    query: _placeQuery,
                    reportedOnly: _placesReportedOnly,
                    onSearch: (q) { _placeQuery = q; _loadPlaces(); },
                    onFilterReported: (v) => _loadPlaces(reportedOnly: v),
                    onDelete: _deletePlace,
                  ),
                  _ReviewsTab(
                    reviews: _reviews,
                    loading: _loadingList,
                    reportedOnly: _reviewsReportedOnly,
                    onFilterReported: (v) => _loadReviews(reportedOnly: v),
                    onDelete: _deleteReview,
                  ),
                  _MomentsTab(
                    moments: _moments,
                    loading: _loadingList,
                    onDelete: _deleteMoment,
                  ),
                  _ReportsTab(
                    reports: _reports,
                    loading: _loadingList,
                    onResolve: _resolveReport,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [SpotlyTheme.brandLavender, SpotlyTheme.accentTeal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.shield_rounded, color: SpotlyTheme.textIndigo, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Moderation & management',
                  style: TextStyle(color: SpotlyTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          _HeaderButton(
            icon: Icons.refresh_rounded,
            onTap: () {
              _loadStats();
              _loadUsers();
              _loadPlaces();
              _loadReviews();
              _loadMoments();
              _loadReports();
            },
          ),
          const SizedBox(width: 8),
          _HeaderButton(icon: Icons.logout_rounded, onTap: _logout),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = ['Overview', 'Users', 'Places', 'Reviews', 'Moments', 'Reports'];
    final icons = [
      Icons.dashboard_rounded,
      Icons.people_rounded,
      Icons.place_rounded,
      Icons.rate_review_rounded,
      Icons.auto_awesome_rounded,
      Icons.flag_rounded,
    ];

    return Container(
      height: 46,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _tabController.index == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => _tabController.animateTo(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: active ? SpotlyTheme.brandLavender : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icons[i],
                      size: 15,
                      color: active ? SpotlyTheme.textIndigo : SpotlyTheme.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tabs[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: active ? SpotlyTheme.textIndigo : SpotlyTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Header button
// ═══════════════════════════════════════════════════════════════

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: Icon(icon, color: SpotlyTheme.textMuted, size: 18),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Shared primitives
// ═══════════════════════════════════════════════════════════════

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Text(text, style: SpotlyTheme.sectionLabel),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const _EmptyState({required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0x0DFFFFFF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: SpotlyTheme.textMuted, size: 28),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(color: Colors.white54, fontSize: 15, fontWeight: FontWeight.w500)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;
  const _Card({required this.child, this.padding, this.margin, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SpotlyTheme.cardFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor ?? const Color(0x14FFFFFF)),
      ),
      child: child,
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _ActionPill({required this.label, required this.icon, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: onTap != null ? color.withValues(alpha: 0.10) : const Color(0x08FFFFFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: onTap != null ? color.withValues(alpha: 0.30) : const Color(0x0DFFFFFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: onTap != null ? color : Colors.white24),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: onTap != null ? color : Colors.white24,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterToggle extends StatelessWidget {
  final String label;
  final bool active;
  final IconData icon;
  final Color activeColor;
  final ValueChanged<bool> onChanged;
  const _FilterToggle({
    required this.label,
    required this.active,
    required this.icon,
    this.activeColor = Colors.orangeAccent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!active),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.15) : const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? activeColor.withValues(alpha: 0.4) : const Color(0x14FFFFFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? activeColor : SpotlyTheme.textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? activeColor : SpotlyTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _num(dynamic v) {
  if (v == null) return '0';
  if (v is num) return v.round().toString();
  return v.toString();
}

String _bytes(dynamic v) {
  final b = v is num ? v.toDouble() : 0.0;
  if (b < 1024) return '${b.toStringAsFixed(0)} B';
  if (b < 1048576) return '${(b / 1024).toStringAsFixed(1)} KB';
  if (b < 1073741824) return '${(b / 1048576).toStringAsFixed(1)} MB';
  return '${(b / 1073741824).toStringAsFixed(2)} GB';
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 30) return '${d.inDays}d ago';
  return '${t.day}/${t.month}/${t.year}';
}

// ═══════════════════════════════════════════════════════════════
// OVERVIEW TAB
// ═══════════════════════════════════════════════════════════════

class _OverviewTab extends StatelessWidget {
  final Map<String, dynamic>? stats;
  final bool loading;
  final bool error;
  final List<dynamic> reports;
  final VoidCallback onRetry;
  final VoidCallback onReportsTap;

  const _OverviewTab({
    required this.stats,
    required this.loading,
    required this.error,
    required this.reports,
    required this.onRetry,
    required this.onReportsTap,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: SpotlyTheme.brandLavender,
      onRefresh: () async => onRetry(),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          const _SectionLabel('KEY METRICS'),
          const SizedBox(height: 4),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5)),
            )
          else if (error)
            _buildError(onRetry)
          else if (stats != null)
            _buildMetrics(),
          const SizedBox(height: 24),
          _buildOpenReportsCard(reports, onReportsTap),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildError(VoidCallback onRetry) {
    return _Card(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 36, color: SpotlyTheme.textMuted),
          const SizedBox(height: 12),
          const Text('Could not load stats', style: TextStyle(color: SpotlyTheme.textMuted)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onRetry,
            child: const Text('Retry', style: TextStyle(color: SpotlyTheme.accentTeal, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics() {
    final s = stats!;
    final openReports = (s['totalReports'] as num? ?? 0).toInt();

    final metrics = <_MetricData>[
      _MetricData('Users', _num(s['totalUsers']), Icons.people_rounded, SpotlyTheme.brandLavender),
      _MetricData('Places', _num(s['totalPlaces']), Icons.place_rounded, SpotlyTheme.accentTeal),
      _MetricData('Reviews', _num(s['totalReviews']), Icons.rate_review_rounded, SpotlyTheme.accentMagenta),
      _MetricData('Moments', _num(s['totalMoments']), Icons.auto_awesome_rounded, SpotlyTheme.brandLavender),
      _MetricData('New (30d)', _num(s['activeUsersLast30Days']), Icons.trending_up_rounded, SpotlyTheme.accentTeal),
      _MetricData('Places (30d)', _num(s['placesCreated']), Icons.add_location_alt_rounded, SpotlyTheme.accentTeal),
      _MetricData('Open Reports', _num(openReports), Icons.flag_rounded, Colors.orangeAccent),
      _MetricData('Reported', '${_num(s['reportedPlaces'])}P / ${_num(s['reportedReviews'])}R', Icons.warning_amber_rounded, Colors.redAccent),
      _MetricData('Media', _num(s['totalMediaAssets']), Icons.perm_media_rounded, SpotlyTheme.brandLavender),
      _MetricData('Storage', _bytes(s['totalObjectBytes']), Icons.storage_rounded, SpotlyTheme.accentMagenta),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.65,
      ),
      itemCount: metrics.length,
      itemBuilder: (_, i) => _MetricCard(data: metrics[i]),
    );
  }

  Widget _buildOpenReportsCard(List<dynamic> reports, VoidCallback onTap) {
    final open = reports.where((r) => r['status'] == 'open').length;
    return _Card(
      borderColor: open > 0 ? Colors.orangeAccent.withValues(alpha: 0.25) : null,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.notifications_active_rounded, color: Colors.orangeAccent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$open open report${open == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: open > 0 ? Colors.orangeAccent : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Needs moderator attention',
                  style: TextStyle(color: SpotlyTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: SpotlyTheme.accentTeal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('View', style: TextStyle(color: SpotlyTheme.accentTeal, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricData {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MetricData(this.label, this.value, this.icon, this.color);
}

class _MetricCard extends StatelessWidget {
  final _MetricData data;
  const _MetricCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: data.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(data.icon, size: 15, color: data.color),
              ),
              const Spacer(),
              Text(
                data.value,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            data.label.toUpperCase(),
            style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// USERS TAB
// ═══════════════════════════════════════════════════════════════

class _UsersTab extends StatelessWidget {
  final List<dynamic> users;
  final bool loading;
  final String query;
  final ValueChanged<String> onSearch;
  final void Function(String, String) onSetRole;
  final void Function(dynamic, bool) onToggleBan;

  const _UsersTab({
    required this.users,
    required this.loading,
    required this.query,
    required this.onSearch,
    required this.onSetRole,
    required this.onToggleBan,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            onChanged: onSearch,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: SpotlyTheme.inputDecoration(hint: 'Search by name or email...', icon: Icons.search_rounded),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5))
              : users.isEmpty
                  ? const _EmptyState(icon: Icons.people_outline_rounded, title: 'No users found')
                  : RefreshIndicator(
                      color: SpotlyTheme.brandLavender,
                      onRefresh: () async => onSearch(query),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: users.length,
                        itemBuilder: (_, i) => _UserCard(
                          user: users[i],
                          onSetRole: onSetRole,
                          onToggleBan: onToggleBan,
                        ),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final dynamic user;
  final void Function(String, String) onSetRole;
  final void Function(dynamic, bool) onToggleBan;

  const _UserCard({required this.user, required this.onSetRole, required this.onToggleBan});

  @override
  Widget build(BuildContext context) {
    final userId = user['userId'] as String;
    final name = user['displayName'] as String? ?? 'Unknown';
    final email = user['email'] as String? ?? '';
    final role = user['role'] as String? ?? 'user';
    final banned = user['isBanned'] == true;
    final avatar = user['avatarUrl'] as String?;

    final roleColor = role == 'admin'
        ? SpotlyTheme.brandLavender
        : role == 'mod'
            ? SpotlyTheme.accentTeal
            : SpotlyTheme.textMuted;

    return _Card(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0x1AFFFFFF),
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        _Badge(text: banned ? 'BANNED' : role.toUpperCase(), color: banned ? Colors.redAccent : roleColor),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(email, style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 12), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_num(user['reviewCount'])} reviews  ·  ${_num(user['momentCount'])} moments  ·  ${_num(user['followerCount'])} followers',
            style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0x0DFFFFFF), height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              _ActionPill(
                label: role == 'admin' ? 'Admin' : '→ Admin',
                icon: Icons.shield_rounded,
                color: SpotlyTheme.brandLavender,
                onTap: role != 'admin' ? () => onSetRole(userId, 'admin') : null,
              ),
              const SizedBox(width: 6),
              _ActionPill(
                label: role == 'mod' ? 'Mod' : '→ Mod',
                icon: Icons.verified_user_rounded,
                color: SpotlyTheme.accentTeal,
                onTap: role != 'mod' ? () => onSetRole(userId, 'mod') : null,
              ),
              const SizedBox(width: 6),
              if (role != 'user')
                _ActionPill(
                  label: '→ User',
                  icon: Icons.person_outline_rounded,
                  color: SpotlyTheme.textMuted,
                  onTap: () => onSetRole(userId, 'user'),
                ),
              const Spacer(),
              _ActionPill(
                label: banned ? 'Unban' : 'Ban',
                icon: banned ? Icons.lock_open_rounded : Icons.block_rounded,
                color: banned ? SpotlyTheme.accentTeal : Colors.redAccent,
                onTap: () => onToggleBan(user, banned),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// PLACES TAB
// ═══════════════════════════════════════════════════════════════

class _PlacesTab extends StatelessWidget {
  final List<dynamic> places;
  final bool loading;
  final String query;
  final bool reportedOnly;
  final ValueChanged<String> onSearch;
  final ValueChanged<bool> onFilterReported;
  final void Function(String, String) onDelete;

  const _PlacesTab({
    required this.places,
    required this.loading,
    required this.query,
    required this.reportedOnly,
    required this.onSearch,
    required this.onFilterReported,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: onSearch,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: SpotlyTheme.inputDecoration(hint: 'Search places...', icon: Icons.search_rounded),
                ),
              ),
              const SizedBox(width: 8),
              _FilterToggle(
                label: 'Reported',
                active: reportedOnly,
                icon: Icons.flag_rounded,
                onChanged: onFilterReported,
              ),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5))
              : places.isEmpty
                  ? const _EmptyState(icon: Icons.place_outlined, title: 'No places found')
                  : RefreshIndicator(
                      color: SpotlyTheme.brandLavender,
                      onRefresh: () async => onSearch(query),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: places.length,
                        itemBuilder: (_, i) => _PlaceCard(place: places[i], onDelete: onDelete),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final dynamic place;
  final void Function(String, String) onDelete;
  const _PlaceCard({required this.place, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final placeId = place['placeId'] as String;
    final name = place['name'] as String? ?? 'Unknown';
    final category = place['category'] as String? ?? '';
    final area = place['area'] as String?;
    final rating = place['avgRating'] ?? 0;
    final reviewCount = _num(place['reviewCount']);
    final creator = place['creatorName'] as String? ?? 'unknown';
    final reported = place['isReported'] == true;
    final reportCount = (place['reportCount'] as num?)?.toInt() ?? 0;

    return _Card(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderColor: reported ? Colors.redAccent.withValues(alpha: 0.2) : null,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: SpotlyTheme.brandLavender.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.place_rounded, color: SpotlyTheme.brandLavender.withValues(alpha: 0.7), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis)),
                    if (reported) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.flag_rounded, color: Colors.redAccent, size: 14),
                    ],
                    if (reportCount > 0) ...[
                      const SizedBox(width: 4),
                      Text('$reportCount×', style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [category, if (area != null) area].join(' · '),
                  style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 12),
                ),
                Text(
                  '★ $rating  ·  $reviewCount reviews  ·  by $creator',
                  style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => onDelete(placeId, name),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 17),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// REVIEWS TAB
// ═══════════════════════════════════════════════════════════════

class _ReviewsTab extends StatelessWidget {
  final List<dynamic> reviews;
  final bool loading;
  final bool reportedOnly;
  final ValueChanged<bool> onFilterReported;
  final void Function(String, String) onDelete;

  const _ReviewsTab({
    required this.reviews,
    required this.loading,
    required this.reportedOnly,
    required this.onFilterReported,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              const Expanded(
                child: Text('All platform reviews', style: TextStyle(color: SpotlyTheme.textMuted, fontSize: 12)),
              ),
              _FilterToggle(
                label: 'Reported',
                active: reportedOnly,
                icon: Icons.flag_rounded,
                onChanged: onFilterReported,
              ),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5))
              : reviews.isEmpty
                  ? const _EmptyState(icon: Icons.rate_review_outlined, title: 'No reviews found')
                  : RefreshIndicator(
                      color: SpotlyTheme.brandLavender,
                      onRefresh: () async {},
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: reviews.length,
                        itemBuilder: (_, i) => _ReviewCard(review: reviews[i], onDelete: onDelete),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final dynamic review;
  final void Function(String, String) onDelete;
  const _ReviewCard({required this.review, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final reviewId = review['reviewId'] as String;
    final userName = review['userName'] as String? ?? 'Unknown';
    final placeName = review['placeName'] as String? ?? '';
    final comment = review['comment'] as String? ?? 'No comment';
    final rating = (review['rating'] as num?)?.toInt() ?? 0;
    final reported = review['isReported'] == true;
    final reportCount = (review['reportCount'] as num?)?.toInt() ?? 0;
    final createdAt = DateTime.tryParse(review['createdAt'] ?? '');

    return _Card(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderColor: reported ? Colors.redAccent.withValues(alpha: 0.2) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: const Color(0x1AFFFFFF),
                child: Text(userName.isNotEmpty ? userName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              ),
              if (reported) const _Badge(text: 'REPORTED', color: Colors.redAccent),
              if (reportCount > 0) ...[
                const SizedBox(width: 6),
                Text('$reportCount×', style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ...List.generate(5, (i) => Icon(
                i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                color: i < rating ? SpotlyTheme.accentTeal : SpotlyTheme.textMuted,
                size: 16,
              )),
              const SizedBox(width: 8),
              if (placeName.isNotEmpty)
                Text('at $placeName', style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          Text(comment, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
          const SizedBox(height: 10),
          Row(
            children: [
              if (createdAt != null)
                Text(_ago(createdAt), style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11)),
              const Spacer(),
              GestureDetector(
                onTap: () => onDelete(reviewId, userName),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 13, color: Colors.redAccent),
                      SizedBox(width: 4),
                      Text('Delete', style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// MOMENTS TAB
// ═══════════════════════════════════════════════════════════════

class _MomentsTab extends StatelessWidget {
  final List<dynamic> moments;
  final bool loading;
  final void Function(String) onDelete;

  const _MomentsTab({required this.moments, required this.loading, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return loading
        ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5))
        : moments.isEmpty
            ? const _EmptyState(icon: Icons.auto_awesome_outlined, title: 'No moments found')
            : RefreshIndicator(
                color: SpotlyTheme.brandLavender,
                onRefresh: () async {},
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  itemCount: moments.length,
                  itemBuilder: (_, i) => _MomentCard(moment: moments[i], onDelete: onDelete),
                ),
              );
  }
}

class _MomentCard extends StatelessWidget {
  final dynamic moment;
  final void Function(String) onDelete;
  const _MomentCard({required this.moment, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final momentId = moment['momentId'] as String;
    final caption = moment['caption'] as String? ?? 'No caption';
    final userName = moment['userName'] as String? ?? 'Unknown';
    final placeName = moment['placeName'] as String? ?? '';
    final imageUrl = moment['imageUrl'] as String?;
    final createdAt = DateTime.tryParse(moment['createdAt'] ?? '');

    return _Card(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              color: const Color(0x1AFFFFFF),
              child: imageUrl != null
                  ? Image.network(imageUrl, fit: BoxFit.cover)
                  : const Icon(Icons.auto_awesome_rounded, color: SpotlyTheme.brandLavender, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(
                  '$userName${placeName.isNotEmpty ? ' at $placeName' : ''}',
                  style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 12),
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(_ago(createdAt), style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => onDelete(momentId),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 17),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// REPORTS TAB
// ═══════════════════════════════════════════════════════════════

class _ReportsTab extends StatelessWidget {
  final List<dynamic> reports;
  final bool loading;
  final void Function(String, {required bool dismiss}) onResolve;

  const _ReportsTab({required this.reports, required this.loading, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    return loading
        ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender, strokeWidth: 2.5))
        : reports.isEmpty
            ? const _EmptyState(icon: Icons.flag_outlined, title: 'No reports', subtitle: 'All clear!')
            : RefreshIndicator(
                color: SpotlyTheme.brandLavender,
                onRefresh: () async {},
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  itemCount: reports.length,
                  itemBuilder: (_, i) => _ReportCard(report: reports[i], onResolve: onResolve),
                ),
              );
  }
}

class _ReportCard extends StatelessWidget {
  final dynamic report;
  final void Function(String, {required bool dismiss}) onResolve;
  const _ReportCard({required this.report, required this.onResolve});

  @override
  Widget build(BuildContext context) {
    final reportId = report['id'] as String;
    final targetType = (report['targetType'] as String? ?? 'unknown').toUpperCase();
    final status = report['status'] as String? ?? 'open';
    final reason = report['reason'] as String? ?? 'No reason';
    final notes = report['notes'] as String?;
    final reporter = report['reporterName'] as String? ?? 'Unknown';
    final targetId = report['targetId'] as String? ?? '';
    final createdAt = DateTime.tryParse(report['createdAt'] ?? '');

    final statusColor = status == 'open'
        ? Colors.orangeAccent
        : status == 'resolved'
            ? SpotlyTheme.accentTeal
            : SpotlyTheme.textMuted;

    return _Card(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderColor: status == 'open' ? Colors.orangeAccent.withValues(alpha: 0.15) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(text: targetType, color: SpotlyTheme.accentMagenta),
              const SizedBox(width: 8),
              _Badge(text: status.toUpperCase(), color: statusColor),
              const Spacer(),
              if (createdAt != null)
                Text(_ago(createdAt), style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 12),
          Text(reason, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(notes, style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.4)),
          ],
          const SizedBox(height: 8),
          Text(
            'Reported by $reporter  ·  target: ${targetId.length > 8 ? targetId.substring(0, 8) : targetId}…',
            style: const TextStyle(color: SpotlyTheme.textMuted, fontSize: 11),
          ),
          if (status == 'open') ...[
            const SizedBox(height: 12),
            const Divider(color: Color(0x0DFFFFFF), height: 1),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _ActionPill(
                  label: 'Dismiss',
                  icon: Icons.close_rounded,
                  color: SpotlyTheme.textMuted,
                  onTap: () => onResolve(reportId, dismiss: true),
                ),
                const SizedBox(width: 8),
                _ActionPill(
                  label: 'Resolve',
                  icon: Icons.check_circle_outline_rounded,
                  color: SpotlyTheme.accentTeal,
                  onTap: () => onResolve(reportId, dismiss: false),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
