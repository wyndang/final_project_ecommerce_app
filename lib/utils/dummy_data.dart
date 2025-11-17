// lib/utils/dummy_data.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:final_project/features/flights/models/flight_model.dart';
import 'package:final_project/features/hotels/models/hotel_model.dart';

// Lớp tiện ích để chứa tất cả dữ liệu và logic giả
class DummyDataService {

  // ======================================================
  // #### DANH SÁCH TỈNH THÀNH VIỆT NAM ####
  // ======================================================
  static const List<String> vietnamProvinces = [
    'An Giang', 'Bà Rịa - Vũng Tàu', 'Bắc Giang', 'Bắc Kạn', 'Bạc Liêu', 'Bắc Ninh',
    'Bến Tre', 'Bình Định', 'Bình Dương', 'Bình Phước', 'Bình Thuận', 'Cà Mau',
    'Cần Thơ', 'Cao Bằng', 'Đà Nẵng', 'Đắk Lắk', 'Đắk Nông', 'Điện Biên', 'Đồng Nai',
    'Đồng Tháp', 'Gia Lai', 'Hà Giang', 'Hà Nam', 'Hà Nội', 'Hà Tĩnh', 'Hải Dương',
    'Hải Phòng', 'Hậu Giang', 'Hòa Bình', 'Hưng Yên', 'Khánh Hòa', 'Kiên Giang',
    'Kon Tum', 'Lai Châu', 'Lâm Đồng', 'Lạng Sơn', 'Lào Cai', 'Long An', 'Nam Định',
    'Nghệ An', 'Ninh Bình', 'Ninh Thuận', 'Phú Thọ', 'Phú Yên', 'Quảng Bình', 'Quảng Nam',
    'Quảng Ngãi', 'Quảng Ninh', 'Quảng Trị', 'Sóc Trăng', 'Sơn La', 'Tây Ninh',
    'Thái Bình', 'Thái Nguyên', 'Thanh Hóa', 'Thừa Thiên Huế', 'Tiền Giang',
    'TP. Hồ Chí Minh', 'Trà Vinh', 'Tuyên Quang', 'Vĩnh Long', 'Vĩnh Phúc', 'Yên Bái'
  ];

  // ======================================================
  // #### DỮ LIỆU KHÁCH SẠN MẪU ####
  // =Note: Các đường dẫn imageUrl đã được sửa thành local assets
  // ======================================================

  // Mở rộng HotelModel để chứa thêm chi tiết
  static final List<HotelModel> _allHotels = [
    // Hà Nội
    HotelModel(
      id: 'HN01',
      name: 'Sofitel Legend Metropole',
      location: 'Hà Nội',
      pricePerNight: 7500000,
      rating: 4.9,
      imageUrl: 'assets/images/hotels/hotel_hn01.jpg', // Giữ nguyên
      description: 'Khách sạn lịch sử với kiến trúc Pháp cổ điển, cung cấp dịch vụ sang trọng và spa đẳng cấp. Nằm ngay trung tâm quận Hoàn Kiếm, tiện lợi cho việc khám phá Phố Cổ.',
      amenities: ['Wifi miễn phí', 'Hồ bơi', 'Spa', 'Phòng gym', 'Nhà hàng 5 sao', 'Dịch vụ phòng 24/7'],
      roomTypes: [
        RoomType(name: 'Phòng Premium', price: 7500000, description: 'Phòng 32m² hướng vườn, giường King hoặc 2 giường đơn.'),
        RoomType(name: 'Suite Luxury', price: 12000000, description: 'Suite 70m² với phòng khách riêng và dịch vụ quản gia.'),
      ],
    ),
    HotelModel(
      id: 'HN02',
      name: 'Lotte Hotel Hanoi',
      location: 'Hà Nội',
      pricePerNight: 4200000,
      rating: 4.8,
      imageUrl: 'assets/images/hotels/hotel_hn02.jpg', // Giữ nguyên
      description: 'Tọa lạc tại tòa nhà Lotte Center, cung cấp tầm nhìn 360 độ ra thành phố. Khách sạn có hồ bơi vô cực ngoài trời và nhiều lựa chọn ẩm thực.',
      amenities: ['Wifi miễn phí', 'Hồ bơi vô cực', 'Phòng gym', 'Đài quan sát', 'Trung tâm thương mại'],
      roomTypes: [
        RoomType(name: 'Phòng Deluxe', price: 4200000, description: 'Phòng 40m² hiện đại với cửa sổ kính từ trần đến sàn.'),
        RoomType(name: 'Phòng Club', price: 6000000, description: 'Phòng 45m² kèm quyền lui tới Club Lounge.'),
      ],
    ),
    HotelModel(
      id: 'HN03',
      name: 'Apricot Hotel',
      location: 'Hà Nội',
      pricePerNight: 2800000,
      rating: 4.6,
      imageUrl: 'assets/images/hotels/hotel_hn03.jpg', // <-- SỬA
      description: 'Khách sạn boutique sang trọng bên Hồ Hoàn Kiếm, nổi bật với bộ sưu tập nghệ thuật Việt Nam đương đại. Cung cấp hồ bơi trên tầng thượng với tầm nhìn toàn cảnh hồ.',
      amenities: ['Wifi miễn phí', 'Hồ bơi tầng thượng', 'Triển lãm nghệ thuật', 'Phòng gym', 'Nhà hàng fine dining'],
      roomTypes: [
        RoomType(name: 'Phòng Canvas', price: 2800000, description: 'Phòng 30m² ấm cúng với nội thất tinh tế.'),
        RoomType(name: 'Phòng Gallery', price: 4500000, description: 'Phòng 40m² rộng rãi hơn, hướng hồ hoặc thành phố.'),
      ],
    ),

    // TP. Hồ Chí Minh
    HotelModel(
      id: 'HCM01',
      name: 'Caravelle Saigon',
      location: 'TP. Hồ Chí Minh',
      pricePerNight: 3800000,
      rating: 4.7,
      imageUrl: 'assets/images/hotels/hotel_hcm01.jpg', // <-- SỬA
      description: 'Biểu tượng của Sài Gòn, nằm đối diện Nhà hát Lớn. Nổi tiếng với Rooftop Bar Saigon Saigon lịch sử và dịch vụ hoàn hảo.',
      amenities: ['Wifi miễn phí', 'Hồ bơi', 'Rooftop Bar', 'Sòng bạc', 'Phòng gym'],
      roomTypes: [
        RoomType(name: 'Phòng Deluxe', price: 3800000, description: 'Phòng 34m² thiết kế trang nhã, hướng thành phố.'),
        RoomType(name: 'Suite Signature', price: 6500000, description: 'Suite 67m² với phòng khách và tầm nhìn ra sông Sài Gòn.'),
      ],
    ),
    HotelModel(
      id: 'HCM02',
      name: 'The Reverie Saigon',
      location: 'TP. Hồ Chí Minh',
      pricePerNight: 9500000,
      rating: 5.0,
      imageUrl: 'assets/images/hotels/hotel_hcm02.jpg', // <-- SỬA
      description: 'Khách sạn sang trọng bậc nhất với nội thất Ý lộng lẫy. Mỗi phòng là một tác phẩm nghệ thuật, mang đến trải nghiệm vương giả.',
      amenities: ['Nội thất Ý', 'Spa cao cấp', 'Hồ bơi', 'Rolls-Royce đưa đón', 'Nhiều nhà hàng'],
      roomTypes: [
        RoomType(name: 'Phòng Grand Deluxe', price: 9500000, description: 'Phòng 53m² với nội thất xa hoa và tầm nhìn toàn cảnh.'),
        RoomType(name: 'Suite Panorama', price: 18000000, description: 'Suite 100m² ở góc tòa nhà, view 270 độ.'),
      ],
    ),
    HotelModel(
      id: 'HCM03',
      name: 'New World Saigon Hotel',
      location: 'TP. Hồ Chí Minh',
      pricePerNight: 3100000,
      rating: 4.5,
      imageUrl: 'assets/images/hotels/hotel_hcm03.jpg', // <-- SỬA
      description: 'Nằm ở trung tâm Quận 1, đối diện công viên 23/9. Khách sạn cung cấp các phòng nghỉ rộng rãi, hồ bơi ngoài trời lớn và nhiều lựa chọn ẩm thực đa dạng.',
      amenities: ['Wifi miễn phí', 'Hồ bơi lớn', 'Phòng gym', 'Sân tennis', 'Nhà hàng Trung Hoa'],
      roomTypes: [
        RoomType(name: 'Phòng Superior', price: 3100000, description: 'Phòng 30m² thoải mái với tầm nhìn ra công viên hoặc thành phố.'),
        RoomType(name: 'Phòng Residence Club', price: 4800000, description: 'Phòng 35m² với quyền lui tới Residence Club Lounge.'),
      ],
    ),

    // Đà Nẵng
    HotelModel(
      id: 'DN01',
      name: 'InterContinental Danang',
      location: 'Đà Nẵng',
      pricePerNight: 11200000,
      rating: 4.9,
      imageUrl: 'assets/images/hotels/hotel_dn01.jpg', // <-- SỬA
      description: 'Kiệt tác kiến trúc tại Bán đảo Sơn Trà, do Bill Bensley thiết kế. Khách sạn có bãi biển riêng, xe điện "Nam Trâm" độc đáo và nhà hàng La Maison 1888.',
      amenities: ['Bãi biển riêng', 'Spa HARNN', 'Phòng gym', 'Xe điện Nam Trâm', 'Câu lạc bộ trẻ em'],
      roomTypes: [
        RoomType(name: 'Phòng Classic hướng biển', price: 11200000, description: 'Phòng 70m² với ban công lớn nhìn ra biển Đông.'),
        RoomType(name: 'Biệt thự 1 phòng ngủ', price: 25000000, description: 'Biệt thự riêng tư có hồ bơi riêng và quản gia.'),
      ],
    ),
    HotelModel(
      id: 'DN02',
      name: 'Fusion Maia Danang',
      location: 'Đà Nẵng',
      pricePerNight: 8500000,
      rating: 4.8,
      imageUrl: 'assets/images/hotels/hotel_dn02.jpg', // <-- SỬA
      description: 'Khu nghỉ dưỡng sang trọng với tất cả các biệt thự đều có hồ bơi riêng. Nổi tiếng với concept "Spa trọn gói", nơi khách được hưởng các liệu trình spa mỗi ngày.',
      amenities: ['Biệt thự hồ bơi riêng', 'Spa trọn gói', 'Bãi biển riêng', 'Lớp học Yoga/Thái Cực Quyền', 'Nhà hàng tốt cho sức khỏe'],
      roomTypes: [
        RoomType(name: 'Biệt thự 1 phòng ngủ', price: 8500000, description: 'Biệt thự 97m² với hồ bơi riêng và vườn.'),
        RoomType(name: 'Biệt thự 2 phòng ngủ', price: 15000000, description: 'Biệt thự 190m² phù hợp cho gia đình, hồ bơi riêng.'),
      ],
    ),

    // Khánh Hòa (Nha Trang)
    HotelModel(
      id: 'KH01',
      name: 'Amanoi',
      location: 'Khánh Hòa',
      pricePerNight: 22000000,
      rating: 5.0,
      imageUrl: 'assets/images/hotels/hotel_kh01.jpg', // <-- SỬA
      description: 'Nằm trong Vườn Quốc gia Núi Chúa, Amanoi là một khu nghỉ dưỡng siêu sang trọng, biệt lập. Cung cấp các "Pavilion" và "Villa" với tầm nhìn ngoạn mục ra Vịnh Vĩnh Hy.',
      amenities: ['Hồ bơi vô cực', 'Spa Aman', 'Bãi biển riêng', 'Lặn biển', 'Yoga Pavilion', 'Thư viện'],
      roomTypes: [
        RoomType(name: 'Lake Pavilion', price: 22000000, description: 'Pavilion 95m² nhìn ra hồ sen, thiết kế tối giản tinh tế.'),
        RoomType(name: 'Ocean Villa', price: 35000000, description: 'Biệt thự 125m² có hồ bơi riêng nhìn ra biển.'),
      ],
    ),

    // Kiên Giang (Phú Quốc)
    HotelModel(
      id: 'KG01',
      name: 'JW Marriott Phu Quoc',
      location: 'Kiên Giang',
      pricePerNight: 6800000,
      rating: 4.9,
      imageUrl: 'assets/images/hotels/hotel_pg.jpg', // <-- SỬA
      description: 'Thiết kế như một trường đại học giả tưởng (Lamarck University) bởi Bill Bensley. Nằm bên Bãi Khem, khu nghỉ dưỡng có kiến trúc độc đáo và nhiều nhà hàng đẳng cấp.',
      amenities: ['Bãi Khem', 'Hồ bơi con sò', 'Spa Chanterelle', 'Phòng gym', 'Chợ đêm "Rue de Lamarck"'],
      roomTypes: [
        RoomType(name: 'Phòng Emerald Bay', price: 6800000, description: 'Phòng 53m² với ban công rộng nhìn ra vịnh.'),
        RoomType(name: 'Suite Turquoise', price: 10500000, description: 'Suite 90m² với phòng khách riêng biệt.'),
      ],
    ),
  ];

  // Hàm tìm khách sạn theo địa điểm
  static List<HotelModel> searchHotels(String location) {
    if (location.isEmpty || location.toLowerCase() == 'tất cả') {
      return _allHotels; // Trả về tất cả nếu không chọn địa điểm
    }
    return _allHotels.where((hotel) => hotel.location.toLowerCase() == location.toLowerCase()).toList();
  }

  // Hàm tìm khách sạn theo ID
  static HotelModel? getHotelById(String id) {
    try {
      return _allHotels.firstWhere((hotel) => hotel.id == id);
    } catch (e) {
      return null; // Không tìm thấy
    }
  }


  // ======================================================
  // #### DỮ LIỆU CHUYẾN BAY MẪU ####
  // Note: Logo hãng bay đã được sửa thành local assets
  // ======================================================
  static final List<FlightModel> _allFlights = _generateFlights();

  // Hàm tạo dữ liệu chuyến bay
  static List<FlightModel> _generateFlights() {
    List<FlightModel> flights = [];
    final List<Map<String, dynamic>> routes = [
      {'from': 'TP. Hồ Chí Minh', 'to': 'Hà Nội', 'duration': '2h 10m', 'basePrice': 1800000},
      {'from': 'Hà Nội', 'to': 'TP. Hồ Chí Minh', 'duration': '2h 10m', 'basePrice': 1900000},
      {'from': 'TP. Hồ Chí Minh', 'to': 'Đà Nẵng', 'duration': '1h 20m', 'basePrice': 1200000},
      {'from': 'Đà Nẵng', 'to': 'TP. Hồ Chí Minh', 'duration': '1h 20m', 'basePrice': 1300000},
      {'from': 'Hà Nội', 'to': 'Đà Nẵng', 'duration': '1h 15m', 'basePrice': 1100000},
      {'from': 'Đà Nẵng', 'to': 'Hà Nội', 'duration': '1h 15m', 'basePrice': 1150000},
      {'from': 'TP. Hồ Chí Minh', 'to': 'Kiên Giang', 'duration': '1h 05m', 'basePrice': 900000}, // Thêm Phú Quốc
      {'from': 'Kiên Giang', 'to': 'TP. Hồ Chí Minh', 'duration': '1h 05m', 'basePrice': 950000},
      {'from': 'Hà Nội', 'to': 'Kiên Giang', 'duration': '2h 05m', 'basePrice': 1700000},
      {'from': 'Kiên Giang', 'to': 'Hà Nội', 'duration': '2h 05m', 'basePrice': 1750000},
      {'from': 'Hà Nội', 'to': 'Khánh Hòa', 'duration': '1h 50m', 'basePrice': 1600000}, // Thêm Nha Trang
      {'from': 'Khánh Hòa', 'to': 'Hà Nội', 'duration': '1h 50m', 'basePrice': 1650000},
    ];

    final List<Map<String, String>> airlines = [
      {'name': 'Vietnam Airlines', 'logo': 'assets/images/airlines/logo_vn.png', 'prefix': 'VN'}, // <-- SỬA
      {'name': 'VietJet Air', 'logo': 'assets/images/airlines/logo_vj.png', 'prefix': 'VJ'}, // <-- SỬA
      {'name': 'Bamboo Airways', 'logo': 'assets/images/airlines/logo_qh.png', 'prefix': 'QH'}, // <-- SỬA
      {'name': 'Vietravel Airlines', 'logo': 'assets/images/airlines/logo_vu.png', 'prefix': 'VU'}, // <-- SỬA
    ];

    final DateTime startDate = DateTime(2025, 11, 16);
    final DateTime endDate = DateTime(2025, 11, 30);
    final int days = endDate.difference(startDate).inDays;

    for (int i = 0; i <= days; i++) {
      DateTime currentDate = startDate.add(Duration(days: i));
      for (var route in routes) {
        for (var airline in airlines) {
          // Tạo 5 chuyến bay mẫu cho mỗi hãng/tuyến/ngày
          for (int j = 0; j < 5; j++) {
            int hour = 6 + j * 3; // 06:00, 09:00, 12:00, 15:00, 18:00
            int minute = (i * 5 + j * 10) % 60; // 00, 15, 30, 45, ...
            double price = route['basePrice'] + (route['basePrice'] * 0.1 * (j - 2)) + (i * 10000); // Giá thay đổi

            DateTime departureTime = DateTime(currentDate.year, currentDate.month, currentDate.day, hour, minute);
            // Giả lập thời gian đến
            List<String> durationParts = route['duration'].split(' ');
            int hours = int.parse(durationParts[0].replaceAll('h', ''));
            int minutes = int.parse(durationParts[1].replaceAll('m', ''));
            DateTime arrivalTime = departureTime.add(Duration(hours: hours, minutes: minutes));

            flights.add(FlightModel(
              id: '${airline['prefix']}${hour}${minute}${i}${j}',
              airlineLogoUrl: airline['logo']!,
              airlineName: airline['name']!,
              flightNumber: '${airline['prefix']}${100 + i + j}',
              departureTime: departureTime,
              departureAirport: route['from'],
              arrivalTime: arrivalTime,
              arrivalAirport: route['to'],
              duration: route['duration'],
              price: price.roundToDouble(),
            ));
          }
        }
      }
    }
    return flights;
  }

  // Hàm tìm chuyến bay
  static List<FlightModel> searchFlights(String from, String to, DateTime date) {
    String searchDate = DateFormat('yyyy-MM-dd').format(date);
    return _allFlights.where((flight) {
      String flightDate = DateFormat('yyyy-MM-dd').format(flight.departureTime);
      return flight.departureAirport.toLowerCase() == from.toLowerCase() &&
          flight.arrivalAirport.toLowerCase() == to.toLowerCase() &&
          flightDate == searchDate;
    }).toList();
  }

  // Hàm tìm chuyến bay theo ID (cần cho checkout)
  static FlightModel? getFlightById(String id) {
    try {
      return _allFlights.firstWhere((flight) => flight.id == id);
    } catch (e) {
      return null; // Không tìm thấy
    }
  }
}