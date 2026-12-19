import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:outagewatch_sarawak/models/app_user.dart';
import 'package:outagewatch_sarawak/models/outage_report.dart';
import 'package:outagewatch_sarawak/providers/auth_provider.dart';
import 'package:outagewatch_sarawak/providers/report_provider.dart';
import 'package:outagewatch_sarawak/repositories/report_repository.dart';
import 'package:outagewatch_sarawak/screens/customer/my_reports_screen.dart';
import 'package:outagewatch_sarawak/theme/app_theme.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  AppUser? user = const AppUser(
    uid: 'customer-1',
    name: 'Test Customer',
    email: 'customer@example.com',
    phone: '0123456789',
    role: 'customer',
    isActive: true,
  );

  @override
  bool loading = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeReportRepository implements ReportRepository {
  final List<OutageReport> reports;

  _FakeReportRepository(this.reports);

  @override
  Stream<List<OutageReport>> streamCustomerReports(String customerId) =>
      Stream.value(reports);
}

Widget _wrapReports(List<OutageReport> reports) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuthProvider()),
      ChangeNotifierProvider<ReportProvider>(
        create: (_) =>
            ReportProvider(repository: _FakeReportRepository(reports)),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: const MyReportsScreen(),
    ),
  );
}

OutageReport _report({String? faultCategory}) => OutageReport(
  id: 'report-1',
  customerId: 'customer-1',
  referenceCode: 'OWS-001',
  location: 'Kuching, Sarawak',
  description: 'A damaged line caused a power interruption.',
  status: 'In Progress',
  createdAt: DateTime(2026, 12, 18, 9, 30),
  outageStartedAt: DateTime(2026, 12, 18, 8),
  faultCategory: faultCategory,
);

void main() {
  testWidgets('report card opens all details and defaults missing category', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapReports([_report()]));
    await tester.pumpAndSettle();

    expect(find.text('OWS-001'), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-report-report-1')));
    await tester.pumpAndSettle();

    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Reference code'), findsOneWidget);
    expect(find.text('Location'), findsOneWidget);
    expect(find.text('Outage started at'), findsOneWidget);
    expect(find.text('Fault category'), findsOneWidget);
    expect(find.text('Not specified'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Date submitted'), findsOneWidget);
    expect(
      find.text('A damaged line caused a power interruption.'),
      findsOneWidget,
    );
  });

  testWidgets('report details show the specified fault category', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapReports([_report(faultCategory: 'Downed line')]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('my-report-report-1')));
    await tester.pumpAndSettle();

    expect(find.text('Downed line'), findsOneWidget);
    expect(find.text('not specified'), findsNothing);
  });
}
