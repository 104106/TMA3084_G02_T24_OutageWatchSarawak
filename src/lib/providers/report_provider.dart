import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/outage_report.dart';
import '../repositories/report_repository.dart';

/// Streams and caches a customer's outage reports for UI-02 and offline
/// viewing (FR-05, NFR-SUS-03).
class ReportProvider extends ChangeNotifier {
  final ReportRepository _repository;

  List<OutageReport> _reports;
  bool _loading = false;
  String? _error;
  String? _activeCustomerId;
  StreamSubscription<List<OutageReport>>? _subscription;

  ReportProvider({
    ReportRepository? repository,
    List<OutageReport>? initialReports,
  }) : _repository = repository ?? FirestoreReportRepository(),
       _reports = List<OutageReport>.from(initialReports ?? const []);

  List<OutageReport> get reports => List.unmodifiable(_reports);
  bool get loading => _loading;
  String? get error => _error;

  void watchCustomerReports(String customerId) {
    if (customerId.isEmpty || _activeCustomerId == customerId) return;
    _activeCustomerId = customerId;
    _subscription?.cancel();
    _loading = _reports.isEmpty;
    _error = null;
    notifyListeners();

    try {
      _subscription = _repository
          .streamCustomerReports(customerId)
          .listen(
            (items) {
              _reports = items;
              _loading = false;
              _error = null;
              notifyListeners();
            },
            onError: (_) {
              _loading = false;
              _error = 'Unable to refresh reports';
              notifyListeners();
            },
          );
    } catch (_) {
      _loading = false;
      _error = null;
      notifyListeners();
    }
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _activeCustomerId = null;
    _reports = [];
    _loading = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
