import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:outagewatch_sarawak/models/app_user.dart';
import 'package:outagewatch_sarawak/providers/auth_provider.dart';
import 'package:outagewatch_sarawak/providers/connectivity_provider.dart';
import 'package:outagewatch_sarawak/screens/auth/login_register_screen.dart';
import 'package:outagewatch_sarawak/screens/auth_gate.dart';
import 'package:outagewatch_sarawak/screens/customer/customer_home_screen.dart';
import 'package:outagewatch_sarawak/screens/login_screen.dart';
import 'package:outagewatch_sarawak/screens/register_screen.dart';
import 'package:outagewatch_sarawak/theme/app_theme.dart';

/// Fake provider so tests never touch Firebase.
class FakeAuth extends ChangeNotifier implements AuthProvider {
  @override
  AppUser? user;
  @override
  bool loading = false;

  String? loginResult;
  String? registerResult;
  Completer<String?>? loginCompleter;
  Completer<String?>? registerCompleter;
  String? lastEmail;
  String? lastPassword;
  String? lastName;
  String? lastPhone;
  int loginCalls = 0;
  int registerCalls = 0;

  @override
  Future<String?> login(String email, String password) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
    if (loginCompleter != null) {
      return loginCompleter!.future;
    }
    return loginResult;
  }

  @override
  Future<String?> register({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    lastName = name;
    lastPhone = phone;
    lastEmail = email;
    lastPassword = password;
    if (registerCompleter != null) {
      return registerCompleter!.future;
    }
    return registerResult;
  }

  @override
  Future<String?> updateProfile({
    required String name,
    required String phone,
    String? savedAddress,
  }) async => null;

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget wrap(
  Widget child,
  FakeAuth auth, {
  ConnectivityProvider? connectivity,
  double textScale = 1.0,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ChangeNotifierProvider<ConnectivityProvider>.value(
      value: connectivity ?? ConnectivityProvider(isOnline: true),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.light,
    builder: (context, appChild) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: appChild!,
    ),
    home: child,
  ),
);

AppUser userWithRole(String role) => AppUser(
  uid: 'u1',
  name: 'Test User',
  email: 'test@example.com',
  phone: '0123456789',
  role: role,
  isActive: true,
);

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('AppUser model (BR-01)', () {
    test('fromMap reads all fields', () {
      final u = AppUser.fromMap('abc', {
        'name': 'Ali',
        'email': 'ali@example.com',
        'phone': '0123456789',
        'role': 'technician',
        'isActive': false,
      });
      expect(u.uid, 'abc');
      expect(u.name, 'Ali');
      expect(u.role, 'technician');
      expect(u.isActive, false);
    });

    test('fromMap defaults to an active customer', () {
      final u = AppUser.fromMap('abc', {});
      expect(u.role, 'customer');
      expect(u.isActive, true);
    });
  });

  group('UI-01 LoginRegisterScreen — Log In tab (FR-02)', () {
    testWidgets(
      'renders branding, TabBar, Email, Password, and Log In button',
      (tester) async {
        await tester.pumpWidget(wrap(const LoginRegisterScreen(), FakeAuth()));
        expect(find.text('OutageWatch Sarawak'), findsOneWidget);
        expect(find.byType(TabBar), findsOneWidget);
        expect(field('Email'), findsOneWidget);
        expect(field('Password'), findsOneWidget);
        expect(find.byKey(const Key('ui01_login_submit')), findsOneWidget);
      },
    );

    testWidgets('validates empty and malformed inputs without calling login', (
      tester,
    ) async {
      final auth = FakeAuth();
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), auth));
      await tester.tap(find.byKey(const Key('ui01_login_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
      expect(auth.loginCalls, 0);
    });

    testWidgets('valid form calls login with trimmed email and password', (
      tester,
    ) async {
      final auth = FakeAuth();
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), auth));
      await tester.enterText(field('Email'), '  a@b.com  ');
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.byKey(const Key('ui01_login_submit')));
      await tester.pumpAndSettle();

      expect(auth.loginCalls, 1);
      expect(auth.lastEmail, 'a@b.com');
      expect(auth.lastPassword, 'secret123');
    });

    testWidgets('toggles password visibility via accessible icon button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), FakeAuth()));

      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      EditableText editable = tester.widget(
        find.descendant(
          of: field('Password'),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.obscureText, isTrue);

      await tester.tap(find.byKey(const Key('ui01_login_password_toggle')));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
      editable = tester.widget(
        find.descendant(
          of: field('Password'),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.obscureText, isFalse);
      handle.dispose();
    });

    testWidgets('shows inline error banner for invalid credentials', (
      tester,
    ) async {
      final auth = FakeAuth()..loginResult = 'Invalid email or password';
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), auth));
      await tester.enterText(field('Email'), 'a@b.com');
      await tester.enterText(field('Password'), 'wrongpass');
      await tester.tap(find.byKey(const Key('ui01_login_submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ui01_error_banner')), findsOneWidget);
      expect(find.text('Invalid email or password'), findsOneWidget);
    });

    testWidgets('shows inline error banner for inactive account', (
      tester,
    ) async {
      final auth = FakeAuth()
        ..loginResult = 'Account inactive — contact SEB admin';
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), auth));
      await tester.enterText(field('Email'), 'a@b.com');
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.byKey(const Key('ui01_login_submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ui01_error_banner')), findsOneWidget);
      expect(find.text('Account inactive — contact SEB admin'), findsOneWidget);
    });

    testWidgets(
      'shows CircularProgressIndicator and disables submit while loading',
      (tester) async {
        final completer = Completer<String?>();
        final auth = FakeAuth()..loginCompleter = completer;
        await tester.pumpWidget(wrap(const LoginRegisterScreen(), auth));
        await tester.enterText(field('Email'), 'a@b.com');
        await tester.enterText(field('Password'), 'secret123');

        await tester.tap(find.byKey(const Key('ui01_login_submit')));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final btn = tester.widget<FilledButton>(
          find.byKey(const Key('ui01_login_submit')),
        );
        expect(btn.onPressed, isNull);

        // Second tap while loading must not trigger double submission.
        await tester.tap(find.byKey(const Key('ui01_login_submit')));
        await tester.pump();
        expect(auth.loginCalls, 1);

        completer.complete(null);
        await tester.pumpAndSettle();
      },
    );
  });

  group('UI-01 LoginRegisterScreen — Register tab (FR-01)', () {
    Future<void> switchToRegister(WidgetTester tester) async {
      await tester.tap(find.text('Register').first);
      await tester.pumpAndSettle();
    }

    Future<void> fillRegister(
      WidgetTester tester, {
      String name = 'Ali Bin Abu',
      String phone = '0123456789',
      String email = 'ali@example.com',
      String password = 'password123',
    }) async {
      await tester.enterText(field('Full Name'), name);
      await tester.enterText(field('Phone Number'), phone);
      await tester.enterText(field('Email'), email);
      await tester.enterText(field('Password'), password);
    }

    testWidgets('switching tabs reveals Register fields', (tester) async {
      await tester.pumpWidget(wrap(const LoginRegisterScreen(), FakeAuth()));
      await switchToRegister(tester);

      expect(field('Full Name'), findsOneWidget);
      expect(field('Phone Number'), findsOneWidget);
      expect(field('Email'), findsOneWidget);
      expect(field('Password'), findsOneWidget);
      expect(find.byKey(const Key('ui01_register_submit')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('ui01_register_submit')),
          matching: find.text('Register'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('rejects empty name, invalid phone, and short password', (
      tester,
    ) async {
      final auth = FakeAuth();
      await tester.pumpWidget(wrap(const RegisterScreen(), auth));
      await fillRegister(
        tester,
        name: '   ',
        phone: 'abc',
        email: 'bad-email',
        password: '123',
      );
      await tester.ensureVisible(find.byKey(const Key('ui01_register_submit')));
      await tester.tap(find.byKey(const Key('ui01_register_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Enter your full name'), findsOneWidget);
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );
      expect(auth.registerCalls, 0);
    });

    testWidgets('valid form calls register once', (tester) async {
      final auth = FakeAuth();
      await tester.pumpWidget(wrap(const RegisterScreen(), auth));
      await fillRegister(tester);
      await tester.ensureVisible(find.byKey(const Key('ui01_register_submit')));
      await tester.tap(find.byKey(const Key('ui01_register_submit')));
      await tester.pumpAndSettle();

      expect(auth.registerCalls, 1);
      expect(auth.lastName, 'Ali Bin Abu');
      expect(auth.lastPhone, '0123456789');
      expect(auth.lastEmail, 'ali@example.com');
    });

    testWidgets('shows inline error banner when email already registered', (
      tester,
    ) async {
      final auth = FakeAuth()..registerResult = 'Email already registered';
      await tester.pumpWidget(wrap(const RegisterScreen(), auth));
      await fillRegister(tester);
      await tester.ensureVisible(find.byKey(const Key('ui01_register_submit')));
      await tester.tap(find.byKey(const Key('ui01_register_submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ui01_error_banner')), findsOneWidget);
      expect(find.text('Email already registered'), findsOneWidget);
    });
  });

  group('UI-01 Offline state & Accessibility (NFR-SUS-02 / SUS-T04)', () {
    testWidgets('shows persistent amber offline banner and disables submit', (
      tester,
    ) async {
      final auth = FakeAuth();
      final connectivity = ConnectivityProvider(isOnline: false);
      await tester.pumpWidget(
        wrap(const LoginRegisterScreen(), auth, connectivity: connectivity),
      );

      expect(find.byKey(const Key('ui01_offline_banner')), findsOneWidget);
      final loginBtn = tester.widget<FilledButton>(
        find.byKey(const Key('ui01_login_submit')),
      );
      expect(loginBtn.onPressed, isNull);

      // Reconnecting removes the banner and re-enables submission.
      connectivity.setOnline(true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ui01_offline_banner')), findsNothing);
      final enabledBtn = tester.widget<FilledButton>(
        find.byKey(const Key('ui01_login_submit')),
      );
      expect(enabledBtn.onPressed, isNotNull);
    });

    testWidgets(
      'all primary controls meet >= 48dp touch targets and Semantics labels',
      (tester) async {
        final handle = tester.ensureSemantics();
        final connectivity = ConnectivityProvider(isOnline: false);
        await tester.pumpWidget(
          wrap(
            const LoginRegisterScreen(),
            FakeAuth(),
            connectivity: connectivity,
          ),
        );

        // Submit button >= 48 dp height.
        final loginSize = tester.getSize(
          find.byKey(const Key('ui01_login_submit')),
        );
        expect(loginSize.height, greaterThanOrEqualTo(48));

        // Password toggle >= 48x48 dp.
        final toggleSize = tester.getSize(
          find.byKey(const Key('ui01_login_password_toggle')),
        );
        expect(toggleSize.width, greaterThanOrEqualTo(48));
        expect(toggleSize.height, greaterThanOrEqualTo(48));

        // Tabs >= 48 dp height and explicit Semantics labels present.
        expect(find.bySemanticsLabel(RegExp('Log In tab')), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('Register tab')), findsOneWidget);
        expect(find.bySemanticsLabel('Show password'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'Offline warning. No internet connection. Log in and registration require an active connection.',
          ),
          findsOneWidget,
        );

        // Switch to Register tab and verify Register button height >= 48 dp.
        await tester.tap(find.text('Register').first);
        await tester.pumpAndSettle();
        final registerSize = tester.getSize(
          find.byKey(const Key('ui01_register_submit')),
        );
        expect(registerSize.height, greaterThanOrEqualTo(48));

        handle.dispose();
      },
    );

    testWidgets(
      'zero RenderFlex overflow at 200% text scale on 390x844 mobile',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final auth = FakeAuth()..loginResult = 'Invalid email or password';
        final connectivity = ConnectivityProvider(isOnline: false);

        await tester.pumpWidget(
          wrap(
            const LoginRegisterScreen(),
            auth,
            connectivity: connectivity,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Switch to Register tab at 2.0x text scale.
        await tester.ensureVisible(find.text('Register').first);
        await tester.tap(find.text('Register').first);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ui01_register_submit')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('FR-02 AuthGate role-based home', () {
    testWidgets('shows a spinner while loading', (tester) async {
      final auth = FakeAuth()..loading = true;
      await tester.pumpWidget(wrap(const AuthGate(), auth));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('logged out user sees LoginRegisterScreen', (tester) async {
      await tester.pumpWidget(wrap(const AuthGate(), FakeAuth()));
      expect(find.byType(LoginRegisterScreen), findsOneWidget);
    });

    testWidgets('legacy LoginScreen wrapper renders LoginRegisterScreen', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const LoginScreen(), FakeAuth()));
      expect(find.byType(LoginRegisterScreen), findsOneWidget);
    });

    testWidgets('customer sees the customer home', (tester) async {
      final auth = FakeAuth()..user = userWithRole('customer');
      await tester.pumpWidget(wrap(const AuthGate(), auth));
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
    });

    testWidgets('technician sees the assigned jobs screen', (tester) async {
      final auth = FakeAuth()..user = userWithRole('technician');
      await tester.pumpWidget(wrap(const AuthGate(), auth));
      expect(find.text('Assigned jobs (UI-08)'), findsWidgets);
    });

    testWidgets('admin sees the admin dashboard', (tester) async {
      final auth = FakeAuth()..user = userWithRole('admin');
      await tester.pumpWidget(wrap(const AuthGate(), auth));
      expect(find.text('Admin dashboard (UI-06)'), findsWidgets);
    });
  });
}
