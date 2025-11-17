import 'dart:convert';
import 'package:appwrite/models.dart';
import 'package:final_project/models/appwrite_tour_availability.dart';
// THÊM IMPORT NÀY ĐỂ PARSE NGÀY dd/MM/yyyy
import 'package:intl/intl.dart';

class AppwriteTour {
  final String id;
  final String name;
  final String description;
  final double price;
  final List<String> images;
  final String categoryId;
  final List<String> reviews;
  final String duration;
  final String location;
  final String? meetingPoint;

  final DateTime departureDate;
  final int slotsPerDay;

  // Danh sách ngày
  final List<AppwriteTourAvailability> availableDates;

  // === THÊM MỚI: Trường cho Huy hiệu Tin cậy ===
  final bool isVetted;
  // === KẾT THÚC THÊM MỚI ===

  AppwriteTour({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.categoryId,
    required this.reviews,
    required this.duration,
    required this.location,
    this.meetingPoint,
    required this.departureDate,
    required this.slotsPerDay,
    required this.availableDates,
    required this.isVetted, // === SỬA: Thêm vào constructor ===
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'images': images,
      'categoryId': categoryId,
      'reviews': reviews,
      'duration': duration,
      'location': location,
      'meetingPoint': meetingPoint,
      'departureDate': departureDate.toIso8601String(),
      'slotsPerDay': slotsPerDay,

      // SỬA: Chuyển về List<String> (nếu bạn muốn lưu lại theo format này)
      // hoặc List<Map> (nếu DB của bạn hỗ trợ)
      // Tạm thời, ta giả định lưu lại List<Map> cho chuẩn
      'availableDates': availableDates.map((x) => x.toMap()).toList(),

      'isVetted': isVetted,
    };
  }

  factory AppwriteTour.fromMap(Map<String, dynamic> map, String id) {
    // 1. Xử lý Departure Date (Giữ nguyên)
    DateTime parsedDepartureDate;
    try {
      parsedDepartureDate = map['departureDate'] != null
          ? DateTime.parse(map['departureDate'])
          : DateTime.now();
    } catch (e) {
      parsedDepartureDate = DateTime.now();
    }

    // =================================================================
    // === BẮT ĐẦU PHẦN SỬA LỖI TypeError ===
    // =================================================================
    List<AppwriteTourAvailability> parsedAvailableDates = [];

    // Lấy số chỗ mặc định từ `slotsPerDay`
    final int defaultSlots = (map['slotsPerDay'] ?? 0).toInt();

    // Định dạng ngày mà Appwrite đang trả về (theo lỗi của bạn)
    final DateFormat inputFormat = DateFormat('dd/MM/yyyy');

    if (map['availableDates'] != null) {
      try {
        // Appwrite trả về List<dynamic> (nhưng chứa các String "dd/MM/yyyy")
        final List<dynamic> rawList = map['availableDates'];

        parsedAvailableDates = rawList.map((item) {
          // 'item' là một String, ví dụ: "26/11/2025"
          final String dateString = item as String;

          String isoDateString;
          try {
            // 1. Parse chuỗi "dd/MM/yyyy"
            final DateTime parsedDate = inputFormat.parse(dateString);
            // 2. Chuyển đổi sang định dạng ISO "yyyy-MM-dd"
            isoDateString = parsedDate.toIso8601String().split('T')[0];
          } catch (e) {
            // Nếu lỗi parse, tạm dùng chính chuỗi đó (có thể gây lỗi sau)
            print("Lỗi parse ngày '$dateString': $e");
            isoDateString = dateString;
          }

          // 3. Tạo đối tượng AppwriteTourAvailability
          return AppwriteTourAvailability(
            date: isoDateString,
            slots: defaultSlots, //Sử dụng slots mặc định
          );
        }).toList();

      } catch (e) {
        // Bắt các lỗi khác (như lỗi ép kiểu 'item as String')
        print("Lỗi parse availableDates: $e");
      }
    }
    // =================================================================
    // === KẾT THÚC PHẦN SỬA LỖI ===
    // =================================================================

    // Fallback (Dự phòng):
    // Nếu 'availableDates' rỗng (do null, [], hoặc parse lỗi)
    if (parsedAvailableDates.isEmpty) {
      parsedAvailableDates.add(AppwriteTourAvailability(
        date: parsedDepartureDate.toIso8601String().split('T')[0],
        slots: defaultSlots, // Sử dụng defaultSlots
      ));
    }

    return AppwriteTour(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      images: List<String>.from(map['images']?.map((x) => x.toString()) ?? []),
      categoryId: map['categoryId'] ?? '',
      reviews: List<String>.from(map['reviews']?.map((x) => x.toString()) ?? []),
      duration: map['duration'] ?? '',
      location: map['location'] ?? '',
      meetingPoint: map['meetingPoint'],
      departureDate: parsedDepartureDate,
      slotsPerDay: defaultSlots,
      availableDates: parsedAvailableDates,
      isVetted: map['isVetted'] ?? false,
    );
  }

  factory AppwriteTour.fromAppwrite(Document doc) {
    return AppwriteTour.fromMap(doc.data, doc.$id);
  }
}