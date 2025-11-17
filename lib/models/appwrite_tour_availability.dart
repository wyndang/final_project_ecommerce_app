import 'dart:convert';

class AppwriteTourAvailability {
  final String date; // Format: YYYY-MM-DD
  final int slots;   // Tổng slot của ngày này
  final int slotsBooked; // Số slot đã bán

  AppwriteTourAvailability({
    required this.date,
    required this.slots,
    this.slotsBooked = 0,
  });

  int get slotsRemaining => slots - slotsBooked;

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'slots': slots,
      'slotsBooked': slotsBooked,
    };
  }

  factory AppwriteTourAvailability.fromMap(Map<String, dynamic> map) {
    return AppwriteTourAvailability(
      date: map['date'] ?? '',
      slots: (map['slots'] ?? 0).toInt(),
      slotsBooked: (map['slotsBooked'] ?? 0).toInt(),
    );
  }

  String toJson() => json.encode(toMap());

  factory AppwriteTourAvailability.fromJson(String source) =>
      AppwriteTourAvailability.fromMap(json.decode(source));
}