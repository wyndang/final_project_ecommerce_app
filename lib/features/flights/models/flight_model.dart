// lib/features/flights/models/flight_model.dart

class FlightModel {
  final String id; // THÊM
  final String airlineLogoUrl;
  final String airlineName;
  final String flightNumber;
  final DateTime departureTime; // SỬA: Dùng DateTime
  final String departureAirport;
  final DateTime arrivalTime; // SỬA: Dùng DateTime
  final String arrivalAirport;
  final String duration;
  final double price;

  FlightModel({
    required this.id,
    required this.airlineLogoUrl,
    required this.airlineName,
    required this.flightNumber,
    required this.departureTime,
    required this.departureAirport,
    required this.arrivalTime,
    required this.arrivalAirport,
    required this.duration,
    required this.price,
  });
}

// Dữ liệu cứng đã được chuyển sang lib/utils/dummy_data.dart
// Bạn có thể xóa List<FlightModel> dummyFlights ở file này