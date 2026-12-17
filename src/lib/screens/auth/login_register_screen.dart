import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_field.dart';

/// UI-01: Unified Login and Registration screen matching SRS v3.0 (FR-01,
/// FR-02, NFR-02, NFR-SUS-02, BR-01) and SDS v2.0 Section 5.2 & 5.3.
class LoginRegisterScreen extends StatefulWidget {
  final int initialTabIndex;

  const LoginRegisterScreen({
    super.key,
    this.initialTabIndex = 0,
  }) : assert(initialTabIndex == 0 || initialTabIndex == 1);

  @override
  State<LoginRegisterScreen> createState() => _LoginRegisterScreenState();
}

class _LoginRegisterScreenState extends State<LoginRegisterScreen>
    with SingleTickerProviderStateMixin {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneRegex = RegExp(r'^[0-9+\- ]{8,15}$');

  late final TabController _tabController;

  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();

  final _registerName = TextEditingController();
  final _registerPhone = TextEditingController();
  final _registerEmail = TextEditingController();
  final _registerPassword = TextEditingController();

  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      vsync: this,
    )..addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _error = null;
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _loginEmail.dispose();
    _loginPassword.dispose();
    _registerName.dispose();
    _registerPhone.dispose();
    _registerEmail.dispose();
    _registerPassword.dispose();
    super.dispose();
  }

  bool _readIsOnline(BuildContext context) {
    try {
      return context.watch<ConnectivityProvider>().isOnline;
    } on ProviderNotFoundException {
      return true;
    }
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || !_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Enter your password';
    }
    return null;
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your full name';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || !_phoneRegex.hasMatch(trimmed)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  String? _validateRegisterPassword(String? value) {
    if (value == null || value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  Future<void> _submitLogin(bool isOnline) async {
    if (_loading || !isOnline) return;
    if (!_loginFormKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    final err = await context
        .read<AuthProvider>()
        .login(_loginEmail.text.trim(), _loginPassword.text);

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  Future<void> _submitRegister(bool isOnline) async {
    if (_loading || !isOnline) return;
    if (!_registerFormKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    final err = await context.read<AuthProvider>().register(
          name: _registerName.text.trim(),
          phone: _registerPhone.text.trim(),
          email: _registerEmail.text.trim(),
          password: _registerPassword.text,
        );

    if (!mounted) return;
    if (err == null) {
      setState(() => _loading = false);
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      setState(() {
        _loading = false;
        _error = err;
      });
    }
  }

  AppAlertPalette _alertPalette(BuildContext context) {
    final ext = Theme.of(context).extension<AppAlertPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? AppAlertPalette.dark
        : AppAlertPalette.light;
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          image: true,
          label: 'OutageWatch Sarawak logo',
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.sebHydroBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Icon(
                Icons.bolt,
                size: 30,
                color: AppTheme.sebEnergyGold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'OutageWatch Sarawak',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Report and track power outages',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildOfflineBanner(BuildContext context) {
    final alerts = _alertPalette(context);
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label:
          'Offline warning. No internet connection. Log in and registration require an active connection.',
      child: Container(
        key: const Key('ui01_offline_banner'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: alerts.offlineBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: alerts.offlineBorder, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.wifi_off,
              color: alerts.offlineForeground,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You are offline. Connect to the internet to log in or register.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: alerts.offlineForeground,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(BuildContext context, String message) {
    final alerts = _alertPalette(context);
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: 'Error: $message',
      child: Container(
        key: const Key('ui01_error_banner'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: alerts.errorBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: alerts.errorBorder, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline,
              color: alerts.errorForeground,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: alerts.errorForeground,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeIndex = _tabController.index;

    return TabBar(
      controller: _tabController,
      indicatorColor: AppTheme.sebHydroBlue,
      indicatorWeight: 2.5,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppTheme.cardBorder,
      dividerHeight: 1,
      labelColor: AppTheme.sebHydroBlue,
      unselectedLabelColor: cs.onSurfaceVariant,
      labelStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      tabs: [
        Semantics(
          selected: activeIndex == 0,
          excludeSemantics: true,
          label: 'Log In tab',
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Text('Log In', textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
        Semantics(
          selected: activeIndex == 1,
          excludeSemantics: true,
          label: 'Register tab',
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Text('Register', textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordToggle({
    required Key buttonKey,
    required bool isObscured,
    required VoidCallback onPressed,
  }) {
    final label = isObscured ? 'Show password' : 'Hide password';
    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        key: buttonKey,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(
          isObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    );
  }

  Widget _buildSubmitButton({
    required Key buttonKey,
    required String label,
    required String loadingSemanticsLabel,
    required bool isOnline,
    required VoidCallback onPressed,
  }) {
    final cs = Theme.of(context).colorScheme;
    return FilledButton(
      key: buttonKey,
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.sebHydroBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      onPressed: (_loading || !isOnline) ? null : onPressed,
      child: _loading
          ? Semantics(
              label: loadingSemanticsLabel,
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: cs.onSurfaceVariant,
                ),
              ),
            )
          : Text(label),
    );
  }

  Widget _buildLoginForm(BuildContext context, bool isOnline) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: _loginEmail,
            label: 'Email',
            hintText: 'name@example.com',
            type: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.email_outlined),
            validator: _validateEmail,
          ),
          const SizedBox(height: 16),
          AppField(
            controller: _loginPassword,
            label: 'Password',
            obscure: _obscureLoginPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: _buildPasswordToggle(
              buttonKey: const Key('ui01_login_password_toggle'),
              isObscured: _obscureLoginPassword,
              onPressed: () => setState(
                () => _obscureLoginPassword = !_obscureLoginPassword,
              ),
            ),
            validator: _validateLoginPassword,
            onFieldSubmitted: (_) => _submitLogin(isOnline),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            _buildErrorBanner(context, _error!),
          ],
          const SizedBox(height: 20),
          _buildSubmitButton(
            buttonKey: const Key('ui01_login_submit'),
            label: 'Log In',
            loadingSemanticsLabel: 'Logging in',
            isOnline: isOnline,
            onPressed: () => _submitLogin(isOnline),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(BuildContext context, bool isOnline) {
    final cs = Theme.of(context).colorScheme;

    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: _registerName,
            label: 'Full Name',
            hintText: 'e.g. Ahmad bin Ali',
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.person_outline),
            validator: _validateName,
          ),
          const SizedBox(height: 14),
          AppField(
            controller: _registerPhone,
            label: 'Phone Number',
            hintText: 'e.g. 012-345 6789',
            type: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.phone_outlined),
            validator: _validatePhone,
          ),
          const SizedBox(height: 14),
          AppField(
            controller: _registerEmail,
            label: 'Email',
            hintText: 'name@example.com',
            type: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.email_outlined),
            validator: _validateEmail,
          ),
          const SizedBox(height: 14),
          AppField(
            controller: _registerPassword,
            label: 'Password',
            helper: Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 4),
              child: Text(
                'At least 8 characters',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ),
            obscure: _obscureRegisterPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            enabled: !_loading,
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: _buildPasswordToggle(
              buttonKey: const Key('ui01_register_password_toggle'),
              isObscured: _obscureRegisterPassword,
              onPressed: () => setState(
                () => _obscureRegisterPassword = !_obscureRegisterPassword,
              ),
            ),
            validator: _validateRegisterPassword,
            onFieldSubmitted: (_) => _submitRegister(isOnline),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'New accounts are registered as Customers by default.',
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            _buildErrorBanner(context, _error!),
          ],
          const SizedBox(height: 20),
          _buildSubmitButton(
            buttonKey: const Key('ui01_register_submit'),
            label: 'Register',
            loadingSemanticsLabel: 'Registering account',
            isOnline: isOnline,
            onPressed: () => _submitRegister(isOnline),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'OutageWatch Sarawak • Academic Prototype for SEB',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'For fallen power lines, call SEB Hotline 1300-88-3111',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isOnline = _readIsOnline(context);
    final isLoginTab = _tabController.index == 0;

    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  maxWidth: 440,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(flex: 2),
                      const SizedBox(height: 16),
                      _buildHeader(context),
                      const SizedBox(height: 24),
                      if (!isOnline) ...[
                        _buildOfflineBanner(context),
                        const SizedBox(height: 16),
                      ],
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.outlineVariant,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 3,
                              color: AppTheme.sebEnergyGold,
                            ),
                            _buildTabBar(context),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 20, 20, 24),
                              child: isLoginTab
                                  ? _buildLoginForm(context, isOnline)
                                  : _buildRegisterForm(context, isOnline),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(flex: 3),
                      Padding(
                        padding: const EdgeInsets.only(top: 24, bottom: 16),
                        child: _buildFooter(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
