import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/outage_report.dart';
import '../../providers/auth_provider.dart';
import '../map_screen.dart';

class ReportOutageScreen extends StatefulWidget {
  const ReportOutageScreen({super.key});

  @override
  State<ReportOutageScreen> createState() => _ReportOutageScreenState();
}

class _ReportOutageScreenState extends State<ReportOutageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();

  OutageLocation? _location;
  DateTime? _outageStartedAt;
  Uint8List? _photoBytes;
  String? _photoName;
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String? _submitError;

  static const _maxPhotoSizeBytes = 10 * 1024 * 1024;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
    if (_isPickingPhoto || _isSubmitting) return;
    setState(() {
      _isPickingPhoto = true;
      _submitError = null;
    });

    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (!mounted || photo == null) return;

      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > _maxPhotoSizeBytes) {
        setState(() => _submitError = 'Choose a photo smaller than 10 MB.');
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoName = photo.name;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitError = 'Could not select a photo. Try again.');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Photo selection failed: $error')));
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  void _removePhoto() {
    setState(() {
      _photoBytes = null;
      _photoName = null;
    });
  }

  Future<void> _selectLocation() async {
    final location = await Navigator.of(context).push<OutageLocation>(
      MaterialPageRoute(builder: (_) => const MapScreen()),
    );
    if (!mounted || location == null) return;
    setState(() {
      _location = location;
      _submitError = null;
    });
  }

  Future<void> _selectStartTime() async {
    final now = DateTime.now();
    final initial = _outageStartedAt ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (!mounted || date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted || time == null) return;

    setState(() {
      _outageStartedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _submitError = null;
    });
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_location == null || _outageStartedAt == null) {
      setState(() {
        _submitError = _location == null
            ? 'Choose the outage location on the map.'
            : 'Select when the outage started.';
      });
      return;
    }
    if (_outageStartedAt!.isAfter(DateTime.now())) {
      setState(
        () => _submitError = 'The outage start time cannot be in the future.',
      );
      return;
    }

    final customer = context.read<AuthProvider>().user;
    if (customer == null) {
      setState(() => _submitError = 'Sign in to submit an outage report.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final reportRef = FirebaseFirestore.instance.collection('reports').doc();
      final report = OutageReport(
        id: reportRef.id,
        customerId: customer.uid,
        referenceCode: 'OWS-${reportRef.id.substring(0, 6).toUpperCase()}',
        location: _location!.address,
        description: _descriptionController.text.trim(),
        status: 'Pending',
        createdAt: DateTime.now(),
        outageStartedAt: _outageStartedAt,
        faultCategory: 'Not specified',
      );

      await reportRef.set({
        'customerId': report.customerId,
        'referenceCode': report.referenceCode,
        'location': report.location,
        'description': report.description,
        'status': report.status,
        'faultCategory': report.faultCategory,
        'createdAt': FieldValue.serverTimestamp(),
        'outageStartedAt': Timestamp.fromDate(report.outageStartedAt!),
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline),
          title: const Text('Report submitted'),
          content: Text(
            'Your reference number is ${report.referenceCode}. '
            'We will review your outage report.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Could not submit the report. Please try again.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report submission failed: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Report an outage')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Tell us what happened',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Share the location and details so our team can investigate.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              _SectionHeading(title: 'Outage location', required: true),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _selectLocation,
                icon: const Icon(Icons.map_outlined),
                label: Text(
                  _location == null
                      ? 'Choose on map'
                      : 'Change selected location',
                ),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(16),
                ),
              ),
              if (_location != null) ...[
                const SizedBox(height: 8),
                _InfoPanel(
                  icon: Icons.location_on_outlined,
                  message: _location!.address,
                ),
              ],
              const SizedBox(height: 24),
              _SectionHeading(title: 'When did it start?', required: true),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _selectStartTime,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  _outageStartedAt == null
                      ? 'Select date and time'
                      : '${MaterialLocalizations.of(context).formatFullDate(_outageStartedAt!)} · '
                            '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_outageStartedAt!))}',
                ),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 24),
              _SectionHeading(title: 'Description', required: true),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText:
                      'Describe what you noticed, such as affected areas or '
                      'any unusual sounds or damage.',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please describe the outage.';
                  }
                  if (value.trim().length < 10) {
                    return 'Add a little more detail (at least 10 characters).';
                  }
                  return null;
                },
                onChanged: (_) {
                  if (_submitError != null) {
                    setState(() => _submitError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              _SectionHeading(title: 'Add a photo', trailing: 'Optional'),
              const SizedBox(height: 8),
              if (_photoBytes == null)
                OutlinedButton.icon(
                  onPressed: _isPickingPhoto || _isSubmitting
                      ? null
                      : _selectPhoto,
                  icon: _isPickingPhoto
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    _isPickingPhoto ? 'Opening photos…' : 'Choose a photo',
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(16),
                  ),
                )
              else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _photoBytes!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    semanticLabel: 'Selected outage photo',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _photoName ?? 'Selected photo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: _isSubmitting ? null : _selectPhoto,
                      child: const Text('Change'),
                    ),
                    IconButton(
                      tooltip: 'Remove photo',
                      onPressed: _isSubmitting ? null : _removePhoto,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'The image is kept in this form only and is not saved with '
                  'your report.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 16),
              _PlaceholderCard(
                icon: Icons.auto_awesome_outlined,
                title: 'AI fault category suggestion',
                message: _photoBytes == null
                    ? 'Choose a photo for future AI fault analysis.'
                    : 'AI analysis is not connected yet. Your selected photo '
                          'has not been sent or saved.',
                tint: colors.primaryContainer,
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 16),
                _InfoPanel(
                  icon: Icons.error_outline,
                  message: _submitError!,
                  isError: true,
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  _isSubmitting ? 'Submitting…' : 'Submit outage report',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final bool required;
  final String? trailing;

  const _SectionHeading({
    required this.title,
    this.required = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          required ? '$title *' : title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      if (trailing != null)
        Text(trailing!, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _InfoPanel extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool isError;

  const _InfoPanel({
    required this.icon,
    required this.message,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? colors.errorContainer : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: isError ? colors.error : colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isError ? colors.onErrorContainer : colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Color? tint;

  const _PlaceholderCard({
    required this.icon,
    required this.title,
    required this.message,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint ?? colors.surfaceContainer,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(message, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
