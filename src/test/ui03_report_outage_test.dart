import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:outagewatch_sarawak/models/app_user.dart';
import 'package:outagewatch_sarawak/providers/auth_provider.dart';
import 'package:outagewatch_sarawak/screens/customer/report_outage_screen.dart';
import 'package:outagewatch_sarawak/screens/map_screen.dart';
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

Widget _wrapReportOutage({double textScale = 1.0}) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: _FakeAuthProvider(),
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const ReportOutageScreen(),
    ),
  );
}

Future<void> _scrollToSubmit(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Submit outage report'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'MAPTILER_KEY=test');
  });

  group('UI-03 ReportOutageScreen', () {
    testWidgets('shows the outage report form and optional photo guidance', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      expect(find.text('Report an outage'), findsOneWidget);
      expect(find.text('Tell us what happened'), findsOneWidget);
      expect(find.text('Outage location *'), findsOneWidget);
      expect(find.text('When did it start? *'), findsOneWidget);
      expect(find.text('Description *'), findsOneWidget);
      expect(find.text('Add a photo'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Choose on map'), findsOneWidget);
      expect(find.text('Select date and time'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Choose a photo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Choose a photo'), findsOneWidget);
      expect(find.text('AI fault category suggestion'), findsOneWidget);
      expect(
        find.text('Choose a photo for future AI fault analysis.'),
        findsOneWidget,
      );
      expect(find.text('Submit outage report'), findsOneWidget);
    });

    testWidgets('validates a missing description', (tester) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      await _scrollToSubmit(tester);
      await tester.tap(find.text('Submit outage report'));
      await tester.pumpAndSettle();

      expect(find.text('Please describe the outage.'), findsOneWidget);
    });

    testWidgets('description requires at least 10 characters', (tester) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Too short');
      await _scrollToSubmit(tester);
      await tester.tap(find.text('Submit outage report'));
      await tester.pumpAndSettle();

      expect(
        find.text('Add a little more detail (at least 10 characters).'),
        findsOneWidget,
      );
    });

    testWidgets('choosing a map location updates the form', (tester) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose on map'));
      await tester.pumpAndSettle();
      expect(find.text('Choose outage location'), findsOneWidget);

      Navigator.of(tester.element(find.text('Choose outage location')))
          .pop(const OutageLocation(address: 'Lot 24, Jalan Tun Jugah'));
      await tester.pumpAndSettle();

      expect(find.text('Change selected location'), findsOneWidget);
      expect(find.text('Lot 24, Jalan Tun Jugah'), findsOneWidget);
    });

    testWidgets('selecting date and time updates the start-time button', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Select date and time'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Select date and time'), findsNothing);
      expect(find.textContaining(' · '), findsWidgets);
    });

    testWidgets('after location selection, missing start time is reported', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapReportOutage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose on map'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Choose outage location')))
          .pop(const OutageLocation(address: 'Kuching, Sarawak'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField),
        'Power has been out for several hours.',
      );
      await _scrollToSubmit(tester);
      await tester.tap(find.text('Submit outage report'));
      await tester.pumpAndSettle();

      expect(find.text('Select when the outage started.'), findsOneWidget);
    });

    testWidgets('handles larger text without crashing', (tester) async {
      await tester.pumpWidget(_wrapReportOutage(textScale: 1.3));
      await tester.pumpAndSettle();

      expect(find.text('Report an outage'), findsOneWidget);
      await _scrollToSubmit(tester);
      expect(find.text('Submit outage report'), findsOneWidget);
    });
  });
}
