import 'package:cloud_firestore/cloud_firestore.dart';

/// Customer outage report summary used by UI-02 Recent Reports preview
/// and customer report tracking (FR-05).
class OutageReport {
  final String id;
  final String customerId;
  final String referenceCode;
  final String location;
  final String description;
  final String status;
  final DateTime createdAt;

  const OutageReport({
    required this.id,
    required this.customerId,
    required this.referenceCode,
    required this.location,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  factory OutageReport.fromMap(String id, Map<String, dynamic> map) {
    final rawCreated = map['createdAt'];
    DateTime createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      createdAt = rawCreated;
    } else if (rawCreated is String) {
      createdAt = DateTime.tryParse(rawCreated) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    return OutageReport(
      id: id,
      customerId: (map['customerId'] ?? '').toString(),
      referenceCode: (map['referenceCode'] ?? 'OWS-${id.toUpperCase()}').toString(),
      location: (map['location'] ?? 'Sarawak').toString(),
      description: (map['description'] ?? '').toString(),
      status: (map['status'] ?? 'Pending').toString(),
      createdAt: createdAt,
    );
  }
}
