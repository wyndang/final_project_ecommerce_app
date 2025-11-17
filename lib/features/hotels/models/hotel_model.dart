// lib/features/hotels/models/hotel_model.dart

// Lớp mới cho loại phòng
class RoomType {
  final String name;
  final double price;
  final String description;

  RoomType({
    required this.name,
    required this.price,
    required this.description,
  });
}

class HotelModel {
  final String id; // THÊM ID
  final String imageUrl;
  final String name;
  final String location;
  final double rating;
  final double pricePerNight; // Đây là giá "từ"
  final String description; // THÊM
  final List<String> amenities; // THÊM
  final List<RoomType> roomTypes; // THÊM

  HotelModel({
    required this.id,
    required this.imageUrl,
    required this.name,
    required this.location,
    required this.rating,
    required this.pricePerNight,
    this.description = 'Mô tả chi tiết về khách sạn này đang được cập nhật. Vui lòng quay lại sau.',
    this.amenities = const ['Wifi miễn phí', 'Điều hòa', 'Dịch vụ phòng'],
    this.roomTypes = const [],
  });
}

// Dữ liệu cứng đã được chuyển sang lib/utils/dummy_data.dart
// Bạn có thể xóa List<HotelModel> dummyHotels ở file này nếu có