import 'dart:convert';
import 'package:appwrite/models.dart';

class AppwriteBookingStatusHistory {
  final String? id;
  final String bookingId;
  final String status;
  final DateTime timestamp;
  final String? notes;

  AppwriteBookingStatusHistory({
    this.id,
    required this.bookingId,
    required this.status,
    required this.timestamp,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'bookingId': bookingId,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
    };
  }

  factory AppwriteBookingStatusHistory.fromMap(Map<String, dynamic> map, String? id) {
    return AppwriteBookingStatusHistory(
      id: id,
      bookingId: map['bookingId'] ?? '',
      status: map['status'] ?? '',
      timestamp: DateTime.parse(map['timestamp']),
      notes: map['notes'],
    );
  }

  factory AppwriteBookingStatusHistory.fromAppwrite(Document doc) {
    return AppwriteBookingStatusHistory.fromMap(doc.data, doc.$id);
  }
}