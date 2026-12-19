import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'admin/ui06_admin_dashboard.dart';
import 'auth/login_register_screen.dart';
import 'customer/customer_home_screen.dart';
import 'technician/ui08_technician_jobs.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final u = auth.user;
    if (u == null) return const LoginRegisterScreen();

    switch (u.role) {
      case 'admin':
        return const AdminDashboardScreen();
      case 'technician':
        return const TechnicianJobsScreen();
      default:
        return const CustomerHomeScreen();
    }
  }
}
