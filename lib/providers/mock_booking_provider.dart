// lib/providers/mock_booking_provider.dart
import 'package:final_project/features/flights/models/flight_model.dart';
import 'package:final_project/features/hotels/models/hotel_model.dart';
import 'package:flutter/foundation.dart';

// Một lớp để giữ thông tin đặt vé mô phỏng
class MockBookingItem {
  final dynamic item; // Có thể là FlightModel hoặc HotelModel
  final int quantity; // Số vé hoặc số đêm
  final DateTime? checkIn; // Dùng cho khách sạn
  final DateTime? checkOut; // Dùng cho khách sạn

  MockBookingItem({
    required this.item,
    required this.quantity,
    this.checkIn,
    this.checkOut,
  });

  double get unitPrice {
    if (item is FlightModel) {
      return (item as FlightModel).price;
    } else if (item is HotelModel) {
      // Giá ở đây có thể là giá phòng cơ bản, hoặc bạn có thể mở rộng để chọn loại phòng
      return (item as HotelModel).pricePerNight;
    }
    return 0.0;
  }

  double get totalPrice => unitPrice * quantity;

  String get title {
    if (item is FlightModel) {
      return 'Vé máy bay: ${(item as FlightModel).airlineName} (${(item as FlightModel).flightNumber})';
    } else if (item is HotelModel) {
      return 'Khách sạn: ${(item as HotelModel).name}';
    }
    return 'Sản phẩm không xác định';
  }

  String get subtitle {
    if (item is FlightModel) {
      return '${(item as FlightModel).departureAirport} -> ${(item as FlightModel).arrivalAirport}';
    } else if (item is HotelModel) {
      return (item as HotelModel).location;
    }
    return '';
  }
}

class MockBookingProvider with ChangeNotifier {
  MockBookingItem? _bookingItem;
  MockBookingItem? get bookingItem => _bookingItem;

  double get subtotal => _bookingItem?.totalPrice ?? 0.0;
  double get total => _bookingItem?.totalPrice ?? 0.0; // Giả lập, không có thuế/phí

  // Thêm một mục mới để checkout (chỉ 1 loại một lúc)
  void startBooking(MockBookingItem item) {
    _bookingItem = item;
    notifyListeners();
  }

  // Xóa mục sau khi checkout thành công
  void clearBooking() {
    _bookingItem = null;
    notifyListeners();
  }
}