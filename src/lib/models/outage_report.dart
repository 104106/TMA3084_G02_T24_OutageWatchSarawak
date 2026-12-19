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
  final DateTime? outageStartedAt;
  final String? faultCategory;

  const OutageReport({
    required this.id,
    required this.customerId,
    required this.referenceCode,
    required this.location,
    required this.description,
    required this.status,
    required this.createdAt,
    this.outageStartedAt,
    this.faultCategory,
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

    final rawStartedAt = map['outageStartedAt'];
    DateTime? outageStartedAt;
    if (rawStartedAt is Timestamp) {
      outageStartedAt = rawStartedAt.toDate();
    } else if (rawStartedAt is DateTime) {
      outageStartedAt = rawStartedAt;
    } else if (rawStartedAt is String) {
      outageStartedAt = DateTime.tryParse(rawStartedAt);
    }

    return OutageReport(
      id: id,
      customerId: (map['customerId'] ?? '').toString(),
      referenceCode: (map['referenceCode'] ?? 'OWS-${id.toUpperCase()}')
          .toString(),
      location: (map['location'] ?? 'Sarawak').toString(),
      description: (map['description'] ?? '').toString(),
      status: (map['status'] ?? 'Pending').toString(),
      createdAt: createdAt,
      outageStartedAt: outageStartedAt,
      faultCategory: map['faultCategory']?.toString(),
    );
  }
}
