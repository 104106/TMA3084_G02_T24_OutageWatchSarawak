import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_user.dart';
import '../../models/outage_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/report_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_field.dart';

/// UI-02: Customer Home and Profile screen matching SRS v3.0 (FR-03, FR-05,
/// NFR-SUS-02, NFR-SUS-03) and SDS v2.0 Sections 5.1–5.3.
class CustomerHomeScreen extends StatefulWidget {
  final int initialTabIndex;
  final VoidCallback? onReportOutage;
  final VoidCallback? onMyReports;
  final VoidCallback? onAiHelp;

  const CustomerHomeScreen({
    super.key,
    this.initialTabIndex = 0,
    this.onReportOutage,
    this.onMyReports,
    this.onAiHelp,
  }) : assert(initialTabIndex == 0 || initialTabIndex == 1);

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  static final _malaysianPhoneRegex = RegExp(r'^(?:\+?60|0)[0-9\- ]{8,13}$');

  late int _selectedTab;
  final _profileFormKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  bool _savingProfile = false;
  String? _watchedUid;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex;
    final user = _readUser(context);
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _addressController = TextEditingController(text: user?.savedAddress ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _subscribeReportsIfNeeded();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = _readUser(context);
    if (user != null && user.uid != _watchedUid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _subscribeReportsIfNeeded();
      });
    }
  }

  void _subscribeReportsIfNeeded() {
    final user = _readUser(context);
    if (user == null || user.uid == _watchedUid) return;
    _watchedUid = user.uid;
    try {
      context.read<ReportProvider>().watchCustomerReports(user.uid);
    } on ProviderNotFoundException {
      // Optional in isolated widget tests.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  AppUser? _readUser(BuildContext context) {
    try {
      return context.read<AuthProvider>().user;
    } on ProviderNotFoundException {
      return null;
    }
  }

  AppUser? _watchUser(BuildContext context) {
    try {
      return context.watch<AuthProvider>().user;
    } on ProviderNotFoundException {
      return null;
    }
  }

  bool _watchIsOnline(BuildContext context) {
    try {
      return context.watch<ConnectivityProvider>().isOnline;
    } on ProviderNotFoundException {
      return true;
    }
  }

  List<OutageReport> _watchReports(BuildContext context) {
    try {
      return context.watch<ReportProvider>().reports;
    } on ProviderNotFoundException {
      return const [];
    }
  }

  void _openReportOutage() {
    if (widget.onReportOutage != null) {
      widget.onReportOutage!();
      return;
    }
    Navigator.of(context).pushNamed('/report-outage');
  }

  void _openMyReports() {
    if (widget.onMyReports != null) {
      widget.onMyReports!();
      return;
    }
    Navigator.of(context).pushNamed('/my-reports');
  }

  void _openAiHelp() {
    if (widget.onAiHelp != null) {
      widget.onAiHelp!();
      return;
    }
    Navigator.of(context).pushNamed('/ai-help');
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your full name';
    }
    return null;
  }

  String? _validateMalaysianPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (trimmed.isEmpty ||
        !_malaysianPhoneRegex.hasMatch(trimmed) ||
        digits.length < 9 ||
        digits.length > 13) {
      return 'Enter a valid Malaysian phone number';
    }
    return null;
  }

  Future<void> _saveProfile() async {
    if (_savingProfile) return;
    if (!_profileFormKey.currentState!.validate()) return;

    setState(() => _savingProfile = true);
    final err = await context.read<AuthProvider>().updateProfile(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          savedAddress: _addressController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _savingProfile = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(err ?? 'Profile updated'),
        ),
      );
  }

  Future<void> _logout() async {
    try {
      context.read<ReportProvider>().clear();
    } on ProviderNotFoundException {
      // Ignore if ReportProvider is not mounted.
    }
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  String _greetingName(AppUser? user) {
    final raw = user?.name.trim() ?? '';
    if (raw.isEmpty) return 'Customer';
    return raw.split(RegExp(r'\s+')).first;
  }

  String _initials(AppUser? user) {
    final raw = user?.name.trim() ?? '';
    if (raw.isEmpty) return 'C';
    final parts = raw.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${months[dt.month - 1]}, $hour:$minute $period';
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppUser? user) {
    final cs = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    final barHeight = (64.0 * scale).clamp(64.0, 128.0);

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppTheme.cardSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: barHeight,
      titleSpacing: 16,
      title: Row(
        children: [
          Semantics(
            image: true,
            label: 'OutageWatch Sarawak logo',
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.sebHydroBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Icon(
                  Icons.bolt,
                  size: 20,
                  color: AppTheme.sebEnergyGold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'OutageWatch Sarawak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Hello, ${_greetingName(user)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: AppTheme.cardBorder,
        ),
      ),
    );
  }

  Widget _buildOfflineBanner(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: 'Offline mode. Viewing cached data.',
      child: Container(
        key: const Key('ui02_offline_banner'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: Color(0xFFFDE68A),
          border: Border(
            bottom: BorderSide(color: Color(0xFFD97706), width: 1),
          ),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 18,
              color: AppTheme.primaryText,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Offline mode — viewing cached data',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyHotlineBanner(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          'Electrical Emergency? Stay clear of fallen power lines or sparks. Call SEB 24-Hour Hotline: 1300-88-3111 immediately.',
      child: Container(
        key: const Key('ui02_hotline_banner'),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF59E0B), width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: Color(0xFFD97706), width: 4),
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 22,
                color: Color(0xFFB45309),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Electrical Emergency?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryText,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Stay clear of fallen power lines or sparks. Call SEB 24-Hour Hotline: 1300-88-3111 immediately.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppTheme.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required Key cardKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required String semanticsLabel,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticsLabel,
      child: Container(
        key: cardKey,
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.cardBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: isPrimary
                  ? const BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: AppTheme.sebHydroBlue,
                          width: 4,
                        ),
                      ),
                    )
                  : null,
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isPrimary
                          ? AppTheme.sebHydroBlue
                          : const Color(0xFFDCEBFA),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: isPrimary
                          ? AppTheme.sebEnergyGold
                          : AppTheme.sebHydroBlue,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    size: 22,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(String status) {
    final normalized = status.trim().toLowerCase();
    Color fill;
    Color border;
    switch (normalized) {
      case 'assigned':
        fill = const Color(0xFFDBEAFE);
        border = const Color(0xFF2563EB);
        break;
      case 'in progress':
        fill = const Color(0xFFFDE68A);
        border = const Color(0xFFB45309);
        break;
      case 'resolved':
        fill = const Color(0xFFDCFCE7);
        border = const Color(0xFF15803D);
        break;
      case 'rejected':
        fill = const Color(0xFFFEE2E2);
        border = const Color(0xFFB91C1C);
        break;
      case 'pending':
      default:
        fill = const Color(0xFFFEF3C7);
        border = const Color(0xFFD97706);
        break;
    }

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Status: $status',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 1),
        ),
        child: Text(
          status,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildRecentReportCard(BuildContext context, OutageReport report) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openMyReports,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      report.location,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    _buildStatusPill(report.status),
                  ],
                ),
                if (report.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    report.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${report.referenceCode} • ${_formatDate(report.createdAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyReportsCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: const Key('ui02_empty_reports'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder, width: 1),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 28,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            'No outage reports submitted yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context, List<OutageReport> reports) {
    final cs = Theme.of(context).colorScheme;
    final previewReports = reports.take(2).toList();

    return SingleChildScrollView(
      key: const Key('ui02_home_scroll'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildEmergencyHotlineBanner(context),
              const SizedBox(height: 12),
              _buildActionCard(
                cardKey: const Key('ui02_action_report_outage'),
                icon: Icons.bolt,
                title: 'Report Outage',
                subtitle: 'Submit a power cut with photo & GPS',
                semanticsLabel:
                    'Report Outage. Submit a power cut with photo and GPS.',
                onTap: _openReportOutage,
                isPrimary: true,
              ),
              const SizedBox(height: 10),
              _buildActionCard(
                cardKey: const Key('ui02_action_my_reports'),
                icon: Icons.assignment_outlined,
                title: 'My Reports',
                subtitle: 'Track live restoration status',
                semanticsLabel: 'My Reports. Track live restoration status.',
                onTap: _openMyReports,
              ),
              const SizedBox(height: 10),
              _buildActionCard(
                cardKey: const Key('ui02_action_ai_help'),
                icon: Icons.chat_bubble_outline_rounded,
                title: 'AI Help Chat',
                subtitle: 'Get help navigating the app',
                semanticsLabel: 'AI Help Chat. Get help navigating the app.',
                onTap: _openAiHelp,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent Reports',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('ui02_view_all_reports'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.sebHydroBlue,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: _openMyReports,
                    child: const Text(
                      'View All',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (previewReports.isEmpty)
                _buildEmptyReportsCard(context)
              else
                for (var i = 0; i < previewReports.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildRecentReportCard(context, previewReports[i]),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTab(BuildContext context, AppUser? user) {
    final cs = Theme.of(context).colorScheme;
    final roleLabel = (user?.role ?? 'customer');
    final formattedRole = roleLabel.isEmpty
        ? 'Customer'
        : '${roleLabel[0].toUpperCase()}${roleLabel.substring(1)}';

    return SingleChildScrollView(
      key: const Key('ui02_profile_scroll'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 3,
                      color: AppTheme.sebEnergyGold,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _profileFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Semantics(
                                  image: true,
                                  label:
                                      'Profile initials ${_initials(user)}',
                                  child: CircleAvatar(
                                    radius: 26,
                                    backgroundColor: AppTheme.sebHydroBlue,
                                    child: Text(
                                      _initials(user),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user?.name.isNotEmpty == true
                                            ? user!.name
                                            : 'Customer Account',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user?.email ?? '',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Semantics(
                                        container: true,
                                        excludeSemantics: true,
                                        label: 'Account role: $formattedRole',
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCEBFA),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: const Color(0xFF93C5FD),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            formattedRole,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.primaryText,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(
                              height: 28,
                              thickness: 1,
                              color: AppTheme.cardBorder,
                            ),
                            AppField(
                              controller: _nameController,
                              label: 'Full Name',
                              hintText: 'e.g. Ahmad bin Ali',
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              enabled: !_savingProfile,
                              prefixIcon: const Icon(Icons.person_outline),
                              validator: _validateName,
                            ),
                            const SizedBox(height: 14),
                            AppField(
                              controller: _phoneController,
                              label: 'Phone Number',
                              hintText: 'e.g. 012-345 6789',
                              type: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              enabled: !_savingProfile,
                              prefixIcon: const Icon(Icons.phone_outlined),
                              validator: _validateMalaysianPhone,
                            ),
                            const SizedBox(height: 14),
                            AppField(
                              controller: _addressController,
                              label: 'Saved Address (Optional)',
                              hintText: 'e.g. Lot 24, Jalan Tun Jugah, Kuching',
                              maxLines: 2,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [
                                AutofillHints.fullStreetAddress,
                              ],
                              enabled: !_savingProfile,
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              key: const Key('ui02_profile_save'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.sebHydroBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(double.infinity, 50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: _savingProfile ? null : _saveProfile,
                              child: _savingProfile
                                  ? Semantics(
                                      label: 'Saving profile',
                                      child: SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    )
                                  : const Text('Save'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('ui02_profile_logout'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppTheme.cardSurface,
                  foregroundColor: const Color(0xFFB91C1C),
                  side: const BorderSide(color: Color(0xFFB91C1C), width: 1.25),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _logout,
                icon: const Icon(Icons.logout, size: 20),
                label: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _watchUser(context);
    final isOnline = _watchIsOnline(context);
    final reports = _watchReports(context);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: _buildAppBar(context, user),
      body: Column(
        children: [
          if (!isOnline) _buildOfflineBanner(context),
          Expanded(
            child: _selectedTab == 0
                ? _buildHomeTab(context, reports)
                : _buildProfileTab(context, user),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppTheme.cardBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedTab,
          backgroundColor: AppTheme.cardSurface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: const Color(0xFFDCEBFA),
          elevation: 0,
          onDestinationSelected: (index) =>
              setState(() => _selectedTab = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppTheme.secondaryText),
              selectedIcon: Icon(Icons.home, color: AppTheme.sebHydroBlue),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: AppTheme.secondaryText),
              selectedIcon: Icon(Icons.person, color: AppTheme.sebHydroBlue),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
