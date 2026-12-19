import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../theme/app_theme.dart';
import '../profile_screen.dart';

class _TechJob {
  final String id;
  final String category;
  final String area;
  final double lat;
  final double lng;
  String status;
  String remarks;

  _TechJob({
    required this.id,
    required this.category,
    required this.area,
    required this.lat,
    required this.lng,
    required this.status,
    this.remarks = '',
  });
}

/// UI-08: Technician Assigned Jobs (FR-09, BR-04, BR-06, NFR-SUS-02, NFR-SUS-03).
class TechnicianJobsScreen extends StatefulWidget {
  const TechnicianJobsScreen({super.key});

  @override
  State<TechnicianJobsScreen> createState() => _TechnicianJobsScreenState();
}

class _TechnicianJobsScreenState extends State<TechnicianJobsScreen> {
  final _remarksCtrls = <String, TextEditingController>{};
  final _selectedNext = <String, String>{};
  bool _showCompleted = false;
  late final List<_TechJob> _jobs;

  @override
  void initState() {
    super.initState();
    _jobs = [
      _TechJob(
        id: 'OWS-2026-0842',
        category: 'Fallen power line',
        area: 'Kota Samarahan',
        lat: 1.4648,
        lng: 110.4271,
        status: 'Assigned',
        remarks: 'Crew en route',
      ),
      _TechJob(
        id: 'OWS-2026-0835',
        category: 'Damaged transformer',
        area: 'Kuching',
        lat: 1.5533,
        lng: 110.3592,
        status: 'In Progress',
        remarks: 'Isolating feeder',
      ),
      _TechJob(
        id: 'OWS-2026-0811',
        category: 'Tree on line',
        area: 'Serian',
        lat: 1.1680,
        lng: 110.5670,
        status: 'Resolved',
        remarks: 'Supply restored',
      ),
    ];
    for (final j in _jobs) {
      _remarksCtrls[j.id] = TextEditingController(text: j.remarks);
      _selectedNext[j.id] = j.status == 'Assigned' ? 'In Progress' : 'Resolved';
    }
  }

  @override
  void dispose() {
    for (final c in _remarksCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Color _badgeBg(String status) {
    switch (status) {
      case 'Assigned':
        return const Color(0xFFDCEBFA);
      case 'In Progress':
        return const Color(0xFFBAE6FD);
      case 'Resolved':
        return const Color(0xFFD1FAE5);
      default:
        return const Color(0xFFE5E7EB);
    }
  }

  Future<void> _copyCoords(_TechJob job) async {
    final text = '${job.lat.toStringAsFixed(4)}, ${job.lng.toStringAsFixed(4)}';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Coordinates copied: $text')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final alerts =
        Theme.of(context).extension<AppAlertPalette>() ?? AppAlertPalette.light;
    final auth = context.read<AuthProvider>();

    final visible = _jobs.where((j) {
      return _showCompleted ? j.status == 'Resolved' : j.status != 'Resolved';
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Technician Assigned Jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          IconButton(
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
        ],
      ),
      body: Column(
        children: [
          if (!isOnline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: alerts.offlineBackground,
                border: Border(bottom: BorderSide(color: alerts.offlineBorder)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off,
                    size: 18,
                    color: alerts.offlineForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline mode — viewing cached data',
                      style: TextStyle(
                        color: alerts.offlineForeground,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Active')),
                ButtonSegment(value: true, label: Text('Completed')),
              ],
              selected: {_showCompleted},
              onSelectionChanged: (s) =>
                  setState(() => _showCompleted = s.first),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const Center(child: Text('No assigned jobs'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: visible.length,
                    itemBuilder: (_, i) {
                      final j = visible[i];
                      final nextOptions = j.status == 'Assigned'
                          ? const ['In Progress']
                          : const ['Resolved'];
                      final selectedVal =
                          nextOptions.contains(_selectedNext[j.id])
                          ? _selectedNext[j.id]!
                          : nextOptions.first;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: AppTheme.cardSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppTheme.cardBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEF2F6),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppTheme.cardBorder,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppTheme.sebHydroBlue,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          j.category,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                            color: AppTheme.primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          j.area,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.secondaryText,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                              '${j.lat.toStringAsFixed(4)}, ${j.lng.toStringAsFixed(4)}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppTheme.secondaryText,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.copy,
                                                size: 16,
                                              ),
                                              tooltip: 'Copy coordinates',
                                              onPressed: () => _copyCoords(j),
                                            ),
                                          ],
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
                                      color: _badgeBg(j.status),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      j.status,
                                      style: const TextStyle(
                                        color: AppTheme.primaryText,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.map_outlined),
                                label: const Text('Open in Maps'),
                                onPressed: () => _copyCoords(j),
                              ),
                              if (j.status != 'Resolved') ...[
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  value: selectedVal,
                                  decoration: const InputDecoration(
                                    labelText: 'Next Status (BR-04)',
                                  ),
                                  items: nextOptions
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedNext[j.id] = v);
                                    }
                                  },
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _remarksCtrls[j.id],
                                  decoration: const InputDecoration(
                                    labelText: 'Remarks (optional)',
                                    hintText: 'Crew en route / fault cleared',
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () {
                                    setState(() {
                                      j.status = selectedVal;
                                      j.remarks =
                                          _remarksCtrls[j.id]?.text ?? '';
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Status updated'),
                                      ),
                                    );
                                  },
                                  child: const Text('Update Status'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
