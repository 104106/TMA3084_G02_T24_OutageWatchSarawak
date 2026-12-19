import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/report_provider.dart';
import 'screens/auth/login_register_screen.dart';
import 'screens/auth_gate.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/customer/my_reports_screen.dart';
import 'screens/customer/report_outage_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'OutageWatch Sarawak',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.light,
    home: const AuthGate(),
    routes: {
      '/login': (_) => const LoginRegisterScreen(),
      '/customer-home': (_) => const CustomerHomeScreen(),
      '/report-outage': (_) => const ReportOutageScreen(),
      '/my-reports': (_) => const MyReportsScreen(),
      '/ai-help': (_) =>
          const _FeaturePlaceholderScreen(title: 'AI Help Chat (UI-05)'),
    },
  );
}

/// Placeholder route until teammates' UI-03, UI-04, and UI-05 screens are merged.
class _FeaturePlaceholderScreen extends StatelessWidget {
  final String title;
  const _FeaturePlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text(title)),
  );
}
