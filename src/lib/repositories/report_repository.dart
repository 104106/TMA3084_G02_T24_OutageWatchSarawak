import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/outage_report.dart';

/// Repository abstraction for customer outage reports (FR-05).
abstract class ReportRepository {
  Stream<List<OutageReport>> streamCustomerReports(String customerId);
}

/// Cloud Firestore implementation of [ReportRepository].
class FirestoreReportRepository implements ReportRepository {
  final FirebaseFirestore? _firestore;

  FirestoreReportRepository({this._firestore});

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<OutageReport>> streamCustomerReports(String customerId) {
    return _db
        .collection('reports')
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OutageReport.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
