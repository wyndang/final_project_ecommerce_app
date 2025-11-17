import 'package:appwrite/models.dart';

class AppwriteBooking {
  final String id;
  final String userId;
  final String tourId;
  final String tourName;
  final double price;
  final int numberOfPeople;
  final String bookingDate;
  final double totalAmount;
  String status;
  final DateTime createdAt;
  final String? relatedReviewId; // ID của review liên quan (nếu có)
  final int? slotPerDay; // GIỮ NGUYÊN

  AppwriteBooking({
    required this.id,
    required this.userId,
    required this.tourId,
    required this.tourName,
    required this.price,
    required this.numberOfPeople,
    required this.bookingDate,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.slotPerDay,
    this.relatedReviewId,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'tour_id': tourId,
      'tour_name': tourName,
      'price': price,
      'number_of_people': numberOfPeople,
      'booking_date': bookingDate,
      'total_amount': totalAmount,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'slot_per_day': slotPerDay,
    };
  }

  factory AppwriteBooking.fromMap(Map<String, dynamic> map, String id) {
    return AppwriteBooking(
      id: id,
      userId: map['userId'] ?? map['user_id'] ?? '',
      tourId: map['tourId'] ?? map['tour_id'] ?? '',
      tourName: map['tourName'] ?? map['tour_name'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      numberOfPeople: (map['numberOfPeople'] ?? map['number_of_people'] ?? 1).toInt(),
      bookingDate: map['bookingDate'] ?? map['booking_date'] ?? '',
      totalAmount: (map['totalAmount'] ?? map['total_amount'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is DateTime ? map['createdAt'] : DateTime.parse(map['createdAt']))
          : (map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now()),
      slotPerDay: (map['slotPerDay'] ?? map['slot_per_day'] as num?)?.toInt(),
      relatedReviewId: map['relatedReviewId'] as String?,
    );
  }

  factory AppwriteBooking.fromAppwrite(Document doc) {
    final data = doc.data;
    // Map dữ liệu document sang cấu trúc map chuẩn
    final mapForCreation = {
      'userId': data['user_id'] ?? data['userId'],
      'tourId': data['tourId'] ?? data['tour_id'],
      'tourName': data['tourName'] ?? data['tour_name'],
      'price': data['price'],
      'numberOfPeople': data['numberOfPeople'] ?? data['number_of_people'],
      'bookingDate': data['bookingDate'] ?? data['booking_date'],
      'totalAmount': data['totalAmount'] ?? data['total_amount'],
      'status': data['status'],
      'slotPerDay': data['slotPerDay'] ?? data['slot_per_day'],
      'createdAt': doc.$createdAt, // Lấy trực tiếp từ metadata của Document
      'relatedReviewId': data['relatedReviewId'],
    };
    return AppwriteBooking.fromMap(mapForCreation, doc.$id);
  }
}