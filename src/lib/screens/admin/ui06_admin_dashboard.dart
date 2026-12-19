import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../theme/app_theme.dart';
import '../profile_screen.dart';
import 'ui07_user_management.dart';

class _AdminReportItem {
  final String id;
  final String area;
  final double lat;
  final double lng;
  final String aiCategory;
  final String finalCategory;
  final String? aiFeedback;
  String status;
  String? assignedTechId;
  final DateTime createdAt;
  DateTime? resolvedAt;

  _AdminReportItem({
    required this.id,
    required this.area,
    required this.lat,
    required this.lng,
    required this.aiCategory,
    required this.finalCategory,
    this.aiFeedback,
    required this.status,
    this.assignedTechId,
    required this.createdAt,
    this.resolvedAt,
  });
}

class _AreaStat {
  final String area;
  final int count;
  final Duration mean;
  final Duration median;
  const _AreaStat(this.area, this.count, this.mean, this.median);
  bool get isHotspot => count >= 3;
}

/// UI-06: Admin Outage Dashboard & Area Resolution Summary
/// (FR-06, FR-07, FR-AI-04 [UC-26], FR-SUS-01 [SDG 7.1], BR-04, BR-05, BR-07).
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _filters = [
    'All',
    'Pending',
    'Assigned',
    'In Progress',
    'Resolved',
    'Rejected',
  ];

  static const _technicians = <String, String>{
    'tech_01': 'Bala Anak Liew',
    'tech_02': 'Afiq bin Razak',
    'tech_03': 'Liew Wei Ming',
  };

  String _selectedFilter = 'All';
  late final List<_AdminReportItem> _items;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _items = [
      _AdminReportItem(
        id: 'OWS-2026-0842',
        area: 'Kota Samarahan',
        lat: 1.4648,
        lng: 110.4271,
        aiCategory: 'Tree on line',
        finalCategory: 'Fallen power line',
        aiFeedback: 'Incorrect — fallen power line',
        status: 'Pending',
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      _AdminReportItem(
        id: 'OWS-2026-0841',
        area: 'Kuching',
        lat: 1.5533,
        lng: 110.3592,
        aiCategory: 'Damaged transformer',
        finalCategory: 'Damaged transformer',
        aiFeedback: 'Confirmed accurate',
        status: 'Assigned',
        assignedTechId: 'tech_01',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      // Mock resolved reports across Sarawak areas for FR-SUS-01 / SUS-T01
      _resolved('OWS-0801', 'Kuching', 1.54, 110.35, 110, now),
      _resolved('OWS-0802', 'Kuching', 1.56, 110.36, 135, now),
      _resolved('OWS-0803', 'Kuching', 1.55, 110.34, 120, now),
      _resolved('OWS-0804', 'Kuching', 1.53, 110.37, 160, now),
      _resolved('OWS-0805', 'Kuching', 1.57, 110.33, 150, now),
      _resolved('OWS-0806', 'Kota Samarahan', 1.46, 110.43, 175, now),
      _resolved('OWS-0807', 'Kota Samarahan', 1.47, 110.42, 190, now),
      _resolved('OWS-0808', 'Kota Samarahan', 1.45, 110.44, 205, now),
      _resolved('OWS-0809', 'Serian', 1.17, 110.57, 95, now),
      _resolved('OWS-0810', 'Serian', 1.18, 110.56, 115, now),
    ];
  }

  static _AdminReportItem _resolved(
    String id,
    String area,
    double lat,
    double lng,
    int minutesToResolve,
    DateTime now,
  ) {
    final created = now.subtract(Duration(minutes: minutesToResolve + 180));
    return _AdminReportItem(
      id: id,
      area: area,
      lat: lat,
      lng: lng,
      aiCategory: 'Power outage',
      finalCategory: 'Power outage',
      status: 'Resolved',
      assignedTechId: 'tech_01',
      createdAt: created,
      resolvedAt: created.add(Duration(minutes: minutesToResolve)),
    );
  }

  List<_AdminReportItem> get _filtered => _selectedFilter == 'All'
      ? _items
      : _items.where((r) => r.status == _selectedFilter).toList();

  List<_AreaStat> _computeAreaStats() {
    final grouped = <String, List<int>>{};
    for (final r in _items) {
      if (r.status == 'Resolved' && r.resolvedAt != null) {
        final mins = r.resolvedAt!.difference(r.createdAt).inMinutes;
        grouped.putIfAbsent(r.area, () => []).add(mins);
      }
    }
    final stats = grouped.entries.map((e) {
      final sorted = [...e.value]..sort();
      final total = sorted.fold<int>(0, (a, b) => a + b);
      final mean = Duration(minutes: (total / sorted.length).round());
      final mid = sorted.length ~/ 2;
      final medianMins = sorted.length.isOdd
          ? sorted[mid]
          : ((sorted[mid - 1] + sorted[mid]) / 2).round();
      return _AreaStat(
        e.key,
        sorted.length,
        mean,
        Duration(minutes: medianMins),
      );
    }).toList()..sort((a, b) => b.count.compareTo(a.count));
    return stats;
  }

  String _fmtDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  Color _badgeBg(String status) {
    switch (status) {
      case 'Pending':
        return const Color(0xFFFDE68A);
      case 'Assigned':
        return const Color(0xFFDCEBFA);
      case 'In Progress':
        return const Color(0xFFBAE6FD);
      case 'Resolved':
        return const Color(0xFFD1FAE5);
      case 'Rejected':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFE5E7EB);
    }
  }

  void _openAssignModal(_AdminReportItem item) {
    String? techId = item.assignedTechId;
    String nextStatus = item.status == 'Pending' ? 'Assigned' : item.status;
    final remarksCtrl = TextEditingController();
    String? validationError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Dispatch Report ${item.id}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryText,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: techId,
                decoration: const InputDecoration(
                  labelText: 'Active Technician',
                  prefixIcon: Icon(Icons.engineering_outlined),
                ),
                items: _technicians.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (v) => setModalState(() {
                  techId = v;
                  validationError = null;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: nextStatus,
                decoration: const InputDecoration(
                  labelText: 'Status (BR-04)',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'Assigned', child: Text('Assigned')),
                  DropdownMenuItem(
                    value: 'In Progress',
                    child: Text('In Progress'),
                  ),
                  DropdownMenuItem(value: 'Resolved', child: Text('Resolved')),
                  DropdownMenuItem(value: 'Rejected', child: Text('Rejected')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => nextStatus = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: remarksCtrl,
                decoration: const InputDecoration(
                  labelText: 'Remarks (optional)',
                  hintText: 'e.g. Dispatched Kuching crew',
                ),
              ),
              if (validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  validationError!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (nextStatus == 'Assigned' &&
                      (techId == null || techId!.isEmpty)) {
                    setModalState(
                      () => validationError = 'Please select a technician',
                    );
                    return;
                  }
                  setState(() {
                    item.assignedTechId = techId;
                    item.status = nextStatus;
                    if (nextStatus == 'Resolved') {
                      item.resolvedAt ??= DateTime.now();
                    }
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report updated')),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final alerts =
        Theme.of(context).extension<AppAlertPalette>() ?? AppAlertPalette.light;
    final auth = context.read<AuthProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          actions: [
            Semantics(
              label: 'Open Admin User Management',
              button: true,
              child: IconButton(
                icon: const Icon(Icons.manage_accounts_outlined),
                tooltip: 'Manage Users (UI-07)',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminUserManagementScreen(),
                  ),
                ),
              ),
            ),
            Semantics(
              label: 'Open Profile and Logout',
              button: true,
              child: IconButton(
                icon: const Icon(Icons.person_outline),
                tooltip: 'Profile',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
            ),
            Semantics(
              label: 'Log out',
              button: true,
              child: IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Log out',
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (_) => false,
                    );
                  }
                },
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Reports'),
              Tab(text: 'Area Resolution Summary'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (!isOnline)
              _OfflineBanner(
                background: alerts.offlineBackground,
                border: alerts.offlineBorder,
                foreground: alerts.offlineForeground,
              ),
            Expanded(
              child: TabBarView(
                children: [_buildReportsTab(), _buildAreaSummaryTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsTab() {
    final reports = _filtered;
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: _filters.map((f) {
              final selected = f == _selectedFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: reports.isEmpty
              ? const Center(child: Text('No outage reports found'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: reports.length,
                  itemBuilder: (_, i) {
                    final r = reports[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: AppTheme.cardSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppTheme.cardBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEEF2F6),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppTheme.cardBorder,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.bolt,
                                    color: AppTheme.sebHydroBlue,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.finalCategory,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: AppTheme.primaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${r.area}  •  ${r.lat.toStringAsFixed(4)}, ${r.lng.toStringAsFixed(4)}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.secondaryText,
                                        ),
                                      ),
                                      Text(
                                        'ID: ${r.id}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _badgeBg(r.status),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    r.status,
                                    style: const TextStyle(
                                      color: AppTheme.primaryText,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (r.aiFeedback != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'AI Feedback: ${r.aiFeedback}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryText,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  r.assignedTechId == null
                                      ? 'Unassigned'
                                      : 'Tech: ${_technicians[r.assignedTechId] ?? r.assignedTechId}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.secondaryText,
                                  ),
                                ),
                                SizedBox(
                                  height: 48,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(140, 48),
                                    ),
                                    onPressed: () => _openAssignModal(r),
                                    child: const Text('Assign / Update'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAreaSummaryTab() {
    final stats = _computeAreaStats();
    if (stats.isEmpty) {
      return const Center(
        child: Text('No resolved reports available for area summary'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: stats.length,
      itemBuilder: (_, i) {
        final s = stats[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          color: AppTheme.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppTheme.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: AppTheme.sebHydroBlue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.area,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: AppTheme.primaryText,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: s.isHotspot
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFDCEBFA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s.isHotspot ? 'Hotspot (≥3)' : 'Normal (<3)',
                        style: const TextStyle(
                          color: AppTheme.primaryText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${s.count} Resolved  |  Mean: ${_fmtDuration(s.mean)}  |  Median: ${_fmtDuration(s.median)}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final Color background;
  final Color border;
  final Color foreground;
  const _OfflineBanner({
    required this.background,
    required this.border,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        border: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Offline mode — viewing cached data',
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
