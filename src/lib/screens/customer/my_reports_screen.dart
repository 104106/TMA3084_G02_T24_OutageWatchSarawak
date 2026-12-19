import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/outage_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../theme/app_theme.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  String? _watchedCustomerId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final customerId = context.watch<AuthProvider>().user?.uid;
    if (customerId == null || customerId == _watchedCustomerId) return;

    _watchedCustomerId = customerId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ReportProvider>().watchCustomerReports(customerId);
      }
    });
  }

  void _retryLoading() {
    final customerId = context.read<AuthProvider>().user?.uid;
    if (customerId == null) return;

    final provider = context.read<ReportProvider>();
    provider.clear();
    provider.watchCustomerReports(customerId);
  }

  void _showDetails(OutageReport report) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReportDetailsSheet(report: report),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<AuthProvider>().user;
    final reportProvider = context.watch<ReportProvider>();
    final reports = reportProvider.reports;

    return Scaffold(
      appBar: AppBar(title: const Text('My Reports')),
      body: SafeArea(
        child: customer == null
            ? const _ReportsMessage(
                icon: Icons.person_outline,
                message: 'Sign in to view your outage reports.',
              )
            : reportProvider.loading && reports.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : reportProvider.error != null && reports.isEmpty
            ? _ReportsMessage(
                icon: Icons.cloud_off_outlined,
                message: reportProvider.error!,
                actionLabel: 'Try again',
                onAction: _retryLoading,
              )
            : reports.isEmpty
            ? const _ReportsMessage(
                icon: Icons.assignment_outlined,
                message: 'You have not submitted any outage reports yet.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount:
                    reports.length + (reportProvider.error == null ? 0 : 1),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (reportProvider.error != null && index == 0) {
                    return _InlineError(message: reportProvider.error!);
                  }
                  final reportIndex =
                      index - (reportProvider.error == null ? 0 : 1);
                  final report = reports[reportIndex];
                  return _ReportCard(
                    report: report,
                    onTap: () => _showDetails(report),
                  );
                },
              ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final OutageReport report;
  final VoidCallback onTap;

  const _ReportCard({required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: AppTheme.cardSurface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('my-report-${report.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.referenceCode,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  _StatusBadge(status: report.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      report.location,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Submitted ${_formatDateTime(context, report.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportDetailsSheet extends StatelessWidget {
  final OutageReport report;

  const _ReportDetailsSheet({required this.report});

  @override
  Widget build(BuildContext context) {
    final category = report.faultCategory?.trim();
    final description = report.description.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Report details',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close report details',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _ReportDetailRow(
                label: 'Status',
                value: report.status,
                valueWidget: _StatusBadge(status: report.status),
              ),
              _ReportDetailRow(
                label: 'Reference code',
                value: report.referenceCode,
              ),
              _ReportDetailRow(label: 'Location', value: report.location),
              _ReportDetailRow(
                label: 'Outage started at',
                value: report.outageStartedAt == null
                    ? 'Not provided'
                    : _formatDateTime(context, report.outageStartedAt!),
              ),
              _ReportDetailRow(
                label: 'Fault category',
                value: category == null || category.isEmpty
                    ? 'Not specified'
                    : category,
              ),
              _ReportDetailRow(
                label: 'Description',
                value: description.isEmpty ? 'Not provided' : description,
              ),
              _ReportDetailRow(
                label: 'Date submitted',
                value: _formatDateTime(context, report.createdAt),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? valueWidget;

  const _ReportDetailRow({
    required this.label,
    required this.value,
    this.valueWidget,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        valueWidget ??
            Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();
    final (backgroundColor, borderColor) = switch (normalizedStatus) {
      'assigned' => (const Color(0xFFDBEAFE), const Color(0xFF2563EB)),
      'in progress' => (const Color(0xFFFDE68A), const Color(0xFFB45309)),
      'resolved' => (const Color(0xFFDCFCE7), const Color(0xFF15803D)),
      'rejected' => (const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      _ => (const Color(0xFFFEF3C7), const Color(0xFFD97706)),
    };

    return Semantics(
      label: 'Status: $status',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          status,
          style: const TextStyle(
            color: AppTheme.primaryText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ReportsMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _ReportsMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;

  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(BuildContext context, DateTime dateTime) {
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatFullDate(dateTime)} · '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(dateTime))}';
}
