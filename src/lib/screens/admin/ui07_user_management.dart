import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../theme/app_theme.dart';
import '../profile_screen.dart';

/// UI-07: Admin User Management (FR-08, FR-03, BR-01, NFR-SUS-02, NFR-SUS-03).
class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  final _searchCtrl = TextEditingController();
  late List<AppUser> _users;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final current = context.read<AuthProvider>().user;
    _users = [
      const AppUser(
        uid: 'cust_01',
        name: 'Ali bin Ahmad',
        email: 'ali.mock@example.com',
        phone: '012-3456789',
        role: 'customer',
        isActive: true,
      ),
      const AppUser(
        uid: 'tech_01',
        name: 'Bala Anak Liew',
        email: 'bala.tech@example.com',
        phone: '013-9876543',
        role: 'technician',
        isActive: true,
      ),
      AppUser(
        uid: current?.uid ?? 'admin_self',
        name: current?.name.isNotEmpty == true
            ? '${current!.name} (You)'
            : 'Control Room Admin (You)',
        email: current?.email ?? 'admin.mock@example.com',
        phone: current?.phone ?? '019-8386461',
        role: 'admin',
        isActive: true,
      ),
    ];
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _updateUser(int index, {String? role, bool? isActive}) {
    final target = _users[index];
    final currentUid = context.read<AuthProvider>().user?.uid ?? 'admin_self';
    if (target.uid == currentUid && (isActive == false || role != 'admin')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot deactivate current admin account'),
        ),
      );
      return;
    }
    setState(() {
      _users[index] = AppUser(
        uid: target.uid,
        name: target.name,
        email: target.email,
        phone: target.phone,
        role: role ?? target.role,
        isActive: isActive ?? target.isActive,
        savedAddress: target.savedAddress,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final alerts =
        Theme.of(context).extension<AppAlertPalette>() ?? AppAlertPalette.light;
    final currentUid = context.read<AuthProvider>().user?.uid ?? 'admin_self';

    final filtered = _users.where((u) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin User Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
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
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Search by name or email',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final u = filtered[i];
                final realIndex = _users.indexWhere((x) => x.uid == u.uid);
                final isSelf = u.uid == currentUid;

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
                            CircleAvatar(
                              backgroundColor: AppTheme.sebHydroBlue,
                              foregroundColor: Colors.white,
                              child: Text(
                                u.name.isNotEmpty
                                    ? u.name.substring(0, 1).toUpperCase()
                                    : 'U',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    u.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: AppTheme.primaryText,
                                    ),
                                  ),
                                  Text(
                                    u.email,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: u.isActive,
                              onChanged: (isOnline && !isSelf)
                                  ? (val) =>
                                        _updateUser(realIndex, isActive: val)
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: u.role,
                                decoration: const InputDecoration(
                                  labelText: 'Role',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'customer',
                                    child: Text('Customer'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'technician',
                                    child: Text('Technician'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'admin',
                                    child: Text('Admin'),
                                  ),
                                ],
                                onChanged: (isOnline && !isSelf)
                                    ? (val) {
                                        if (val != null) {
                                          _updateUser(realIndex, role: val);
                                        }
                                      }
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: u.isActive
                                    ? const Color(0xFFD1FAE5)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                u.isActive ? 'Active' : 'Inactive',
                                style: const TextStyle(
                                  color: AppTheme.primaryText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (isSelf) ...[
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: Color(0xFF991B1B),
                              ),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Cannot deactivate current admin account',
                                  style: TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: OutlinedButton.icon(
              icon: Icon(isOnline ? Icons.save_outlined : Icons.cloud_off),
              label: Text(
                isOnline ? 'Save Role Changes' : 'Save Changes (Offline)',
              ),
              onPressed: isOnline
                  ? () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('User roles saved')),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
