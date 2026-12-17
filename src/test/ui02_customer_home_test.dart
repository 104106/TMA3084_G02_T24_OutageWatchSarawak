import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:outagewatch_sarawak/models/app_user.dart';
import 'package:outagewatch_sarawak/models/outage_report.dart';
import 'package:outagewatch_sarawak/providers/auth_provider.dart';
import 'package:outagewatch_sarawak/providers/connectivity_provider.dart';
import 'package:outagewatch_sarawak/providers/report_provider.dart';
import 'package:outagewatch_sarawak/repositories/report_repository.dart';
import 'package:outagewatch_sarawak/screens/auth/login_register_screen.dart';
import 'package:outagewatch_sarawak/screens/customer/customer_home_screen.dart';
import 'package:outagewatch_sarawak/theme/app_theme.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  AppUser? user;
  @override
  bool loading = false;

  String? updateResult;
  Completer<String?>? updateCompleter;
  String? savedName;
  String? savedPhone;
  String? savedAddress;
  int updateCalls = 0;
  int logoutCalls = 0;

  _FakeAuthProvider({this.user});

  @override
  Future<String?> updateProfile({
    required String name,
    required String phone,
    String? savedAddress,
  }) async {
    updateCalls++;
    savedName = name;
    savedPhone = phone;
    this.savedAddress = savedAddress;
    if (updateCompleter != null) {
      return updateCompleter!.future;
    }
    if (updateResult == null && user != null) {
      user = AppUser(
        uid: user!.uid,
        name: name,
        email: user!.email,
        phone: phone,
        role: user!.role,
        isActive: user!.isActive,
        savedAddress: savedAddress ?? user!.savedAddress,
      );
      notifyListeners();
    }
    return updateResult;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    user = null;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeReportRepository implements ReportRepository {
  final List<OutageReport> items;
  _FakeReportRepository(this.items);

  @override
  Stream<List<OutageReport>> streamCustomerReports(String customerId) =>
      Stream.value(items);
}

AppUser _sampleCustomer() => const AppUser(
      uid: 'cust-1',
      name: 'Ahmad bin Ali',
      email: 'ahmad.ali@example.com',
      phone: '012-884 5678',
      role: 'customer',
      isActive: true,
      savedAddress: 'Lot 24, Jalan Tun Jugah, 93350 Kuching',
    );

List<OutageReport> _sampleReports() => [
      OutageReport(
        id: 'r1',
        customerId: 'cust-1',
        referenceCode: 'OWS-2409',
        location: 'Petra Jaya, Kuching',
        description: 'Sudden blackout along Lorong Semariang 4.',
        status: 'In Progress',
        createdAt: DateTime(2026, 12, 16, 19, 45),
      ),
      OutageReport(
        id: 'r2',
        customerId: 'cust-1',
        referenceCode: 'OWS-2381',
        location: 'Tabuan Jaya, Kuching',
        description: 'Voltage flicker and streetlight feeder trip.',
        status: 'Resolved',
        createdAt: DateTime(2026, 12, 12, 21, 15),
      ),
      OutageReport(
        id: 'r3',
        customerId: 'cust-1',
        referenceCode: 'OWS-2302',
        location: 'Kota Samarahan',
        description: 'Older archived report that should not show in top 2.',
        status: 'Pending',
        createdAt: DateTime(2026, 12, 1, 10, 0),
      ),
    ];

Widget _wrapUi02({
  required _FakeAuthProvider auth,
  ConnectivityProvider? connectivity,
  ReportProvider? reports,
  int initialTabIndex = 0,
  double textScale = 1.0,
}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<ConnectivityProvider>.value(
          value: connectivity ?? ConnectivityProvider(isOnline: true),
        ),
        ChangeNotifierProvider<ReportProvider>.value(
          value: reports ??
              ReportProvider(
                repository: _FakeReportRepository(_sampleReports()),
              ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: CustomerHomeScreen(initialTabIndex: initialTabIndex),
        routes: {
          '/login': (_) => const LoginRegisterScreen(),
          '/report-outage': (_) => const Scaffold(body: Text('UI-03 Route')),
          '/my-reports': (_) => const Scaffold(body: Text('UI-04 Route')),
          '/ai-help': (_) => const Scaffold(body: Text('UI-05 Route')),
        },
      ),
    );

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('UI-02 CustomerHomeScreen — Home tab (FR-05 / CCR-01)', () {
    testWidgets('shows branding, greeting, SEB hotline banner, and 3 actions',
        (tester) async {
      await tester.pumpWidget(
        _wrapUi02(auth: _FakeAuthProvider(user: _sampleCustomer())),
      );
      await tester.pumpAndSettle();

      expect(find.text('OutageWatch Sarawak'), findsOneWidget);
      expect(find.text('Hello, Ahmad'), findsOneWidget);
      expect(find.byKey(const Key('ui02_hotline_banner')), findsOneWidget);
      expect(find.text('Electrical Emergency?'), findsOneWidget);
      expect(find.textContaining('1300-88-3111'), findsOneWidget);

      expect(find.byKey(const Key('ui02_action_report_outage')), findsOneWidget);
      expect(find.byKey(const Key('ui02_action_my_reports')), findsOneWidget);
      expect(find.byKey(const Key('ui02_action_ai_help')), findsOneWidget);
    });

    testWidgets('action cards navigate to UI-03, UI-04, and UI-05 routes',
        (tester) async {
      await tester.pumpWidget(
        _wrapUi02(auth: _FakeAuthProvider(user: _sampleCustomer())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ui02_action_report_outage')));
      await tester.pumpAndSettle();
      expect(find.text('UI-03 Route'), findsOneWidget);

      Navigator.of(tester.element(find.text('UI-03 Route'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ui02_action_my_reports')));
      await tester.pumpAndSettle();
      expect(find.text('UI-04 Route'), findsOneWidget);

      Navigator.of(tester.element(find.text('UI-04 Route'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ui02_action_ai_help')));
      await tester.pumpAndSettle();
      expect(find.text('UI-05 Route'), findsOneWidget);
    });

    testWidgets('shows up to 2 recent reports with high-contrast status pills',
        (tester) async {
      await tester.pumpWidget(
        _wrapUi02(auth: _FakeAuthProvider(user: _sampleCustomer())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recent Reports'), findsOneWidget);
      expect(find.text('Petra Jaya, Kuching'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('Tabuan Jaya, Kuching'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      // Third report should not appear in the 2-item preview.
      expect(find.text('Kota Samarahan'), findsNothing);
    });

    testWidgets('shows clean empty state when no reports exist',
        (tester) async {
      final emptyReports = ReportProvider(
        repository: _FakeReportRepository(const []),
      );
      await tester.pumpWidget(
        _wrapUi02(
          auth: _FakeAuthProvider(user: _sampleCustomer()),
          reports: emptyReports,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ui02_empty_reports')), findsOneWidget);
      expect(find.text('No outage reports submitted yet'), findsOneWidget);
    });
  });

  group('UI-02 CustomerHomeScreen — Profile tab & Logout (FR-03)', () {
    testWidgets('validates full name and Malaysian phone format',
        (tester) async {
      final auth = _FakeAuthProvider(user: _sampleCustomer());
      await tester.pumpWidget(
        _wrapUi02(auth: auth, initialTabIndex: 1),
      );
      await tester.pumpAndSettle();

      await tester.enterText(_field('Full Name'), '   ');
      await tester.enterText(_field('Phone Number'), '12345');
      await tester.ensureVisible(find.byKey(const Key('ui02_profile_save')));
      await tester.tap(find.byKey(const Key('ui02_profile_save')));
      await tester.pumpAndSettle();

      expect(find.text('Enter your full name'), findsOneWidget);
      expect(
        find.text('Enter a valid Malaysian phone number'),
        findsOneWidget,
      );
      expect(auth.updateCalls, 0);
    });

    testWidgets('saves profile updates and shows loading indicator + SnackBar',
        (tester) async {
      final completer = Completer<String?>();
      final auth = _FakeAuthProvider(user: _sampleCustomer())
        ..updateCompleter = completer;

      await tester.pumpWidget(
        _wrapUi02(auth: auth, initialTabIndex: 1),
      );
      await tester.pumpAndSettle();

      await tester.enterText(_field('Full Name'), 'Ahmad Bin Ali');
      await tester.enterText(_field('Phone Number'), '013-998 1122');
      await tester.enterText(
        _field('Saved Address (Optional)'),
        'No. 8, Jalan Song, Kuching',
      );

      await tester.ensureVisible(find.byKey(const Key('ui02_profile_save')));
      await tester.tap(find.byKey(const Key('ui02_profile_save')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final saveBtn = tester.widget<FilledButton>(
        find.byKey(const Key('ui02_profile_save')),
      );
      expect(saveBtn.onPressed, isNull);

      completer.complete(null);
      await tester.pumpAndSettle();

      expect(auth.updateCalls, 1);
      expect(auth.savedName, 'Ahmad Bin Ali');
      expect(auth.savedPhone, '013-998 1122');
      expect(auth.savedAddress, 'No. 8, Jalan Song, Kuching');
      expect(find.text('Profile updated'), findsOneWidget);
    });

    testWidgets('shows failure SnackBar when profile update fails',
        (tester) async {
      final auth = _FakeAuthProvider(user: _sampleCustomer())
        ..updateResult = 'Could not save, try again';

      await tester.pumpWidget(
        _wrapUi02(auth: auth, initialTabIndex: 1),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('ui02_profile_save')));
      await tester.tap(find.byKey(const Key('ui02_profile_save')));
      await tester.pumpAndSettle();

      expect(find.text('Could not save, try again'), findsOneWidget);
    });

    testWidgets(
        'Log Out clears session and replaces navigation stack with /login',
        (tester) async {
      final auth = _FakeAuthProvider(user: _sampleCustomer());
      final reports = ReportProvider(
        repository: _FakeReportRepository(_sampleReports()),
      );

      await tester.pumpWidget(
        _wrapUi02(auth: auth, reports: reports, initialTabIndex: 1),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('ui02_profile_logout')));
      await tester.tap(find.byKey(const Key('ui02_profile_logout')));
      await tester.pumpAndSettle();

      expect(auth.logoutCalls, 1);
      expect(auth.user, isNull);
      expect(reports.reports, isEmpty);
      expect(find.byType(LoginRegisterScreen), findsOneWidget);

      // Verify stack was cleared so Android Back cannot return to UI-02.
      final nav = Navigator.of(
        tester.element(find.byType(LoginRegisterScreen)),
      );
      expect(nav.canPop(), isFalse);
    });
  });

  group('UI-02 Offline state & Accessibility (NFR-SUS-02 / NFR-SUS-03)', () {
    testWidgets('shows persistent offline banner across tabs while cached data stays visible',
        (tester) async {
      final connectivity = ConnectivityProvider(isOnline: false);
      await tester.pumpWidget(
        _wrapUi02(
          auth: _FakeAuthProvider(user: _sampleCustomer()),
          connectivity: connectivity,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ui02_offline_banner')), findsOneWidget);
      expect(find.text('Offline mode — viewing cached data'), findsOneWidget);
      expect(find.text('Petra Jaya, Kuching'), findsOneWidget);

      // Switch to Profile tab: banner remains visible.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ui02_offline_banner')), findsOneWidget);
    });

    testWidgets('controls meet >= 48dp targets and expose TalkBack Semantics',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrapUi02(
          auth: _FakeAuthProvider(user: _sampleCustomer()),
          connectivity: ConnectivityProvider(isOnline: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .getSize(find.byKey(const Key('ui02_action_report_outage')))
            .height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('ui02_action_my_reports'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('ui02_action_ai_help'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('ui02_view_all_reports'))).height,
        greaterThanOrEqualTo(48),
      );

      expect(
        find.bySemanticsLabel(
          'Electrical Emergency? Stay clear of fallen power lines or sparks. Call SEB 24-Hour Hotline: 1300-88-3111 immediately.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Report Outage. Submit a power cut with photo and GPS.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Status: In Progress'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Offline mode. Viewing cached data.'),
        findsOneWidget,
      );

      // Switch to Profile tab and verify Save & Log Out >= 48dp.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('ui02_profile_save'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const Key('ui02_profile_logout'))).height,
        greaterThanOrEqualTo(48),
      );

      handle.dispose();
    });

    testWidgets('zero RenderFlex overflow at 200% text scale on 390x844 mobile',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapUi02(
          auth: _FakeAuthProvider(user: _sampleCustomer()),
          connectivity: ConnectivityProvider(isOnline: false),
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
