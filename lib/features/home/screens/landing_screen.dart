// lib/features/home/screens/landing_screen.dart
import 'package:final_project/widgets/web_footer.dart'; // <-- 1. Import tệp footer
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- THÊM IMPORT ĐỂ DÙNG CLIPBOARD
import 'package:carousel_slider/carousel_slider.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:final_project/providers/chat_provider.dart';
import 'package:final_project/features/partnership/screens/partnership_screen.dart';
import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/auth_provider.dart';
// import 'package:final_project/providers/cart_provider.dart'; // Tạm thời không dùng
import 'package:final_project/providers/tour_provider.dart'; // THAY ĐỔI
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart'; // Vẫn giữ để không lỗi
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/orders/screens/order_history_screen.dart';
import 'package:final_project/features/support/screens/support_chat_screen.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

// ======================================================
// #### BƯỚC 1: THÊM CÁC IMPORT CHO BLOG ####
// ======================================================
import 'package:final_project/models/blog_articles.dart';
import 'package:final_project/features/blog/data/dummy_articles.dart';
import 'package:final_project/features/blog/screens/blog_list_screen.dart';
import 'package:final_project/features/blog/screens/blog_detail_screen.dart';
// ======================================================

// #### BẮT ĐẦU: THÊM MỤC ĐÁNH GIÁ (IMPORT) ####
// Import model AppwriteReview
import 'package:final_project/models/appwrite_review.dart';
// Import màn hình list review (sẽ tạo ở bước 2)
import 'package:final_project/features/reviews/screens/review_list_screen.dart';
// #### KẾT THÚC: THÊM MỤC ĐÁNH GIÁ (IMPORT) ####

// ======================================================
// #### SỬA LỖI: THÊM IMPORT TourCard WIDGET ####
// ======================================================
import 'package:final_project/widgets/tour_card.dart';
// ======================================================

// ======================================================
// #### THÊM CÁC IMPORT MỚI CHO ĐẶT VÉ / KHÁCH SẠN ####
// ======================================================
import 'package:final_project/features/checkout_mock/screens/mock_checkout_screen.dart';
import 'package:final_project/features/checkout_mock/screens/mock_success_screen.dart';
import 'package:final_project/features/flights/models/flight_model.dart';
import 'package:final_project/features/flights/screens/flight_results_screen.dart';
import 'package:final_project/features/flights/screens/flight_search_screen.dart';
import 'package:final_project/features/hotels/models/hotel_model.dart';
import 'package:final_project/features/hotels/screens/hotel_detail_screen.dart';
import 'package:final_project/features/hotels/screens/hotel_results_screen.dart';
import 'package:final_project/features/hotels/screens/hotel_search_screen.dart';
import 'package:final_project/providers/mock_booking_provider.dart';
import 'package:final_project/utils/dummy_data.dart';
// ======================================================

// ======================================================
// #### BẮT ĐẦU: IMPORT CHO TÍNH NĂNG MỚI ####
// ======================================================
import 'package:final_project/widgets/blurred_container.dart'; // Import blurred_container
// ======================================================


// ======================================================
// #### BẮT ĐẦU: DỮ LIỆU MÃ ƯU ĐÃI (ĐÃ SỬA LỖI) ####
// ======================================================
// (Helper class cho dữ liệu - ĐÃ DI CHUYỂN RA NGOÀI CLASS)
class _CouponData {
  final String code;
  final String title;
  final String condition;

  _CouponData({required this.code, required this.title, required this.condition});
}

// (Danh sách dữ liệu - ĐÃ DI CHUYỂN RA NGOÀI CLASS)
final List<_CouponData> _dummyCoupons = [
  _CouponData(
    code: 'NQKH0',
    title: 'Giảm 10,000đ',
    condition: 'Áp dụng cho mọi đơn hàng tour từ 200,000đ.',
  ),
  _CouponData(
    code: 'NHUQU',
    title: 'Giảm 100,000đ',
    condition: 'Cho đơn hàng khách sạn từ 1,500,000đ.',
  ),
  _CouponData(
    code: 'NOHK2',
    title: 'Giảm 50,000đ',
    condition: 'Áp dụng cho lần đặt vé máy bay đầu tiên.',
  ),
];
// ======================================================
// #### KẾT THÚC: DỮ LIỆU MÃ ƯU ĐÃI ####
// ======================================================


const double kMobileLayoutBreakpoint = 768.0;

// ======================================================
// #### ĐỊNH NGHĨA CÁC TRẠNG THÁI HIỂN THỊ MỚI ####
// ======================================================
enum LandingPageSection {
  home,         // Trang chủ (carousel, list, v.v.)
  tourGrid,     // Lưới sản phẩm tour (logic cũ của bạn)
  blog,         // Màn hình Blog (từ file cũ)

  flightSearch, // Màn hình TÌM KIẾM chuyến bay
  flightResults,// Màn hình KẾT QUẢ chuyến bay

  hotelSearch,  // Màn hình TÌM KIẾM khách sạn
  hotelResults, // Màn hình KẾT QUẢ khách sạn
  hotelDetail,  // Màn hình CHI TIẾT khách sạn

  mockCheckout, // Màn hình CHECKOUT mô phỏng
  mockSuccess,  // Màn hình THÀNH CÔNG mô phỏng

  partnership,  // <<< SỬA: THÊM DÒNG NÀY
}
// ======================================================


class LandingScreen extends StatefulWidget {
  static const String routeName = '/';
  final String? initialSearchQuery;
  final String? initialCategoryId;
  final String? initialCategoryName;
  final int initialMobileTabIndex;

  // ======================================================
  // #### THÊM MỚI: NHẬN LOẠI BOOKING BAN ĐẦU ####
  // ======================================================
  final String? initialBookingType;

  const LandingScreen({
    super.key,
    this.initialSearchQuery,
    this.initialCategoryId,
    this.initialCategoryName,
    this.initialMobileTabIndex = 0,
    this.initialBookingType, // Thêm vào constructor
  });

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final double _maxContentWidth = 1200.0;
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  late AppwriteService _appwriteService;
  bool _isLoadingHomepageProducts = true;
  // THAY ĐỔI STATE: Dùng AppwriteTour
  List<AppwriteTour> _carouselTours = [];

  // #### BƯỚC 1: THÊM BIẾN MỚI ####
  List<AppwriteTour> _allToursSection = [];
  // #### KẾT THÚC BƯỚC 1 ####

  // XÓA BỎ 3 LIST TOUR
  // List<AppwriteTour> _newTours = [];
  // List<AppwriteTour> _bestSellerTours = [];
  // List<AppwriteTour> _promotionalTours = [];

  // ----
  int _currentCarouselIndex = 0;

  // ======================================================
  // #### THAY THẾ `_isShowingProductGrid` BẰNG STATE MỚI ####
  // ======================================================
  LandingPageSection _currentSection = LandingPageSection.home;
  // bool _isShowingProductGrid = false; // <-- ĐƯỢỢC THAY THẾ
  // ======================================================

  String? _currentGridTitleForDisplay = "Tours"; // Đổi tên
  String? _currentlySelectedCategoryIdOnLanding;
  // List<String> _availableBrands = []; // XÓA BỎ Brand
  bool _didProcessRouteArgs = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // ======================================================
  // #### SỬA ĐỔI: CONTROLLER GẮN VÀO CUSTOMSCROLLVIEW ####
  // ======================================================
  final ScrollController _scrollController = ScrollController();
  // ======================================================

  final List<String> imgListPlaceholder = [
    'https://via.placeholder.com/800x400/1A1A1A/FFFFFF?Text=Trải+Nghiệm+GoLoca',
    'https://via.placeholder.com/800x400/222222/FFFFFF?Text=Khám+Phá+Bản+Địa',
    'https://via.placeholder.com/800x350/101010/FFFFFF?Text=Du+Lịch+Bền+Vững',
  ];
  static const double PRODUCT_IMAGE_ASPECT_RATIO = 700 / 500;
  // FIX OVERFLOW: Tăng chiều cao ước tính cho phần text
  static const double TOUR_CARD_TEXT_SECTION_HEIGHT_ESTIMATE = 120.0;
  final double _tourCardHeightForHorizontalList = 300;

  // ======================================================
  // #### XÓA BỎ: _spacingAfterHeader (Không cần nữa) ####
  // ======================================================
  // final double _spacingAfterHeader = 10.0;
  // ======================================================

  int _currentMobileTabIndex = 0;

  String? _activeSearchQuery;
  String? _activeCategoryId;
  String? _activeSectionKey;

  // ======================================================
  // #### CÁC BIẾN STATE MỚI CHO ĐẶT VÉ ####
  // ======================================================
  List<FlightModel> _flightResults = [];
  List<HotelModel> _hotelResults = [];
  HotelModel? _selectedHotel;
  DateTime _checkInDate = DateTime.now(); // Lưu ngày check-in/out
  DateTime _checkOutDate = DateTime.now().add(Duration(days: 1));
  // ======================================================

  // ======================================================
  // #### CÁC BIẾN STATE MỚI CHO MỤC KHÁCH SẠN ####
  // ======================================================
  List<HotelModel> _homepageHotels = [];
  List<String> _hotelLocations = [];
  String _selectedHotelLocation = 'Tất cả';
  // ======================================================


  // #### BẮT ĐẦU: THÊM MỤC ĐÁNH GIÁ (DUMMY DATA) ####
  // Thêm dữ liệu code cứng cho đánh giá
  static final List<AppwriteReview> _dummyHomepageReviews = [
    AppwriteReview(
      id: 'review1',
      productId: 'tour123',
      userId: 'user1',
      userName: 'Trần Văn An',
      comment: 'Trải nghiệm tuyệt vời, cảnh đẹp và hướng dẫn viên rất am hiểu văn hóa địa phương. Rất đáng tiền! Chắc chắn sẽ giới thiệu cho bạn bè và gia đình. Mong GoLoca sẽ có thêm nhiều tour như thế này nữa.',
      rating: 5.0,
      // ======================================================
      // #### BẮT ĐẦU SỬA LỖI 2: THAY THẾ 'assets/' BẰNG URL MẠNG ####
      // ======================================================
      images: [
        'https://picsum.photos/id/40/600/400', // Thay thế 'assets/images/reviews/danhgia_01.jpg'
        'https://picsum.photos/id/41/600/400'  // Thay thế 'assets/images/reviews/danhgia_02.jpg'
      ],
      // ======================================================
      // #### KẾT THÚC SỬA LỖI 2 ####
      // ======================================================
      createdAt: DateTime.now().subtract(Duration(days: 3)),
    ),
    AppwriteReview(
      id: 'review2',
      productId: 'tour456',
      userId: 'user2',
      userName: 'Lê Thị Bình',
      comment: 'Dịch vụ tốt, đồ ăn ngon. Tuy nhiên thời gian tham quan hơi ngắn. Sẽ quay lại nếu có dịp.',
      rating: 4.0,
      images: [], // Đánh giá không có ảnh
      createdAt: DateTime.now().subtract(Duration(days: 5)),
    ),
    AppwriteReview(
      id: 'review3',
      productId: 'tour789',
      userId: 'user3',
      userName: 'Nguyễn Hữu Cảnh',
      comment: 'Tôi rất thích cách GoLoca tổ chức tour, rất chuyên nghiệp. Khách sạn ở vị trí trung tâm, tiện lợi. Đây là một đoạn text dài để kiểm tra khả năng cuộn của dialog. Hy vọng mọi thứ hiển thị tốt mà không bị lỗi. Cần phải kiểm tra kỹ trên cả mobile và web.',
      rating: 4.5,
      // ======================================================
      // #### BẮT ĐẦU SỬA LỖI 2: THAY THẾ 'assets/' BẰNG URL MẠNG ####
      // ======================================================
      images: [
        'https://picsum.photos/id/42/600/400', // Thay thế 'assets/images/reviews/danhgia_03.jpg'
        'https://picsum.photos/id/43/600/400', // Thay thế 'assets/images/reviews/danhgia_04.jpg'
        'https://picsum.photos/id/44/600/400'  // Thay thế 'assets/images/reviews/danhgia_05.jpg'
      ],
      // ======================================================
      // #### KẾT THÚC SỬA LỖI 2 ####
      // ======================================================
      createdAt: DateTime.now().subtract(Duration(days: 10)),
    ),
    AppwriteReview(
      id: 'review4',
      productId: 'tour123',
      userId: 'user4',
      userName: 'Phạm Thu Hà',
      comment: 'Một chuyến đi đáng nhớ! Cảm ơn GoLoca đã mang đến trải nghiệm chân thực và ý nghĩa.',
      rating: 5.0,
      images: [],
      createdAt: DateTime.now().subtract(Duration(days: 1)),
    ),
    AppwriteReview(
      id: 'review5',
      productId: 'tour456',
      userId: 'user5',
      userName: 'Võ Minh Tuấn',
      comment: 'Tour rất vui, mình đã kết bạn được với nhiều người. Đồ ăn địa phương rất ngon, khác hẳn nhà hàng.',
      rating: 4.5,
      // ======================================================
      // #### BẮT ĐẦU SỬA LỖI 2: THAY THẾ 'assets/' BẰNG URL MẠNG ####
      // ======================================================
      images: [
        'https://picsum.photos/id/45/600/400' // Thay thế 'assets/images/reviews/danhgia_06.jpg'
      ],
      // ======================================================
      // #### KẾT THÚC SỬA LỖI 2 ####
      // ======================================================
      createdAt: DateTime.now().subtract(Duration(days: 7)),
    ),
  ];
  // #### KẾT THÚC: THÊM MỤC ĐÁNH GIÁ (DUMMY DATA) ####


  // ======================================================
  // #### SỬA LỖI: DỮ LIỆU MÃ ƯU ĐÃI ĐÃ ĐƯỢC DI CHUYỂN RA NGOÀI ####
  // ======================================================


  @override
  void initState() {
    super.initState();
    _appwriteService = Provider.of<AppwriteService>(context, listen: false);
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);
    _currentMobileTabIndex = widget.initialMobileTabIndex;

    // ======================================================
    // #### TẢI DỮ LIỆU KHÁCH SẠN ####
    // ======================================================
    // Lấy tất cả khách sạn ban đầu
    _homepageHotels = DummyDataService.searchHotels('Tất cả');
    // Trích xuất các địa điểm duy nhất từ danh sách khách sạn
    var locations = _homepageHotels.map((h) => h.location).toSet().toList();
    locations.sort();
    // Thêm "Tất cả" vào đầu danh sách
    _hotelLocations = ['Tất cả', ...locations];
    // ======================================================

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _activeSearchQuery = widget.initialSearchQuery;
      _activeCategoryId = widget.initialCategoryId;

      if (widget.initialMobileTabIndex != null) {
        _currentMobileTabIndex = widget.initialMobileTabIndex!;
      }

      // ======================================================
      // #### SỬA: XỬ LÝ `initialBookingType` TỪ CONSTRUCTOR ####
      // ======================================================
      if (widget.initialBookingType != null) {
        _handleBookingPressed(widget.initialBookingType!);
      }
      // ======================================================

      _loadAllInitialData();
      // _extractBrandsAndPriceRangeFromAllProductsInternal(); // XÓA BỎ Brand

      // Load categories để hiển thị trên header và section mới
      tourProvider.fetchCategories();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);

    // ======================================================
    // #### SỬA: CHỈ PAGINATE KHI Ở TRẠNG THÁI tourGrid ####
    // ======================================================
    if (_currentSection == LandingPageSection.tourGrid &&
        // _currentMobileTabIndex == 0 && // Bỏ check mobile tab
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        tourProvider.hasMoreTours && // Đổi
        !tourProvider.isLoadingMore &&
        !tourProvider.isLoading) {
      tourProvider.fetchTours(); // Đổi
      developer.log("LandingScreen (Grid View): Reached end of scroll, fetching more tours.", name: "LandingScreen.Pagination"); // Đổi
    }
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_didProcessRouteArgs) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      if (args != null) {
        final categoryId = args['initialCategoryId'] as String?;
        final categoryName = args['initialCategoryName'] as String?;
        final searchQuery = args['initialSearchQuery'] as String?;
        // ======================================================
        // #### SỬA: XỬ LÝ `initialBookingType` TỪ ROUTE ARGS ####
        // ======================================================
        final bookingType = args['initialBookingType'] as String?;
        // ======================================================

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (categoryId != null && categoryName != null) {
            _switchToProductGridMode(categoryId: categoryId, categoryName: categoryName);
          } else if (searchQuery != null) {
            _switchToProductGridMode(searchQuery: searchQuery);
            // ======================================================
            // #### SỬA: XỬ LÝ BOOKING TYPE TỪ ROUTE ARGS ####
            // ======================================================
          } else if (bookingType != null) {
            _handleBookingPressed(bookingType);
            // ======================================================
          }
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (widget.initialCategoryId != null && widget.initialCategoryName != null) {
            _switchToProductGridMode(categoryId: widget.initialCategoryId!, categoryName: widget.initialCategoryName!);
          } else if (widget.initialSearchQuery != null) {
            _switchToProductGridMode(searchQuery: widget.initialSearchQuery!);
          } else {
            _loadHomepageProductsInternal();
          }
        });
      }
      _didProcessRouteArgs = true;
    }
  }

  Future<void> _loadAllInitialData() async {
    if (!mounted) return;

    // SỬA: Đơn giản hóa điều kiện
    if (_carouselTours.isNotEmpty && !_isLoadingHomepageProducts) {
      return;
    }
    setState(() { _isLoadingHomepageProducts = true; });
    try {
      await Future.wait([
        _loadHomepageProductsInternal(),
      ]);
    } catch (e) {
      developer.log("LandingScreen: Error loading initial data...: $e", name: "LandingScreen.Error");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error loading data: ${e.toString().substring(0, math.min(e.toString().length, 100))}")));
    }
    if (mounted) {
      setState(() { _isLoadingHomepageProducts = false; });
    }
  }

  Future<void> _loadHomepageProductsInternal() async {
    // SỬA: Tải carousel tours VÀ all tours section
    final results = await Future.wait([
      _appwriteService.getToursWithTotal(queriesFromProvider: [aw.Query.limit(5), aw.Query.orderDesc('\$createdAt')]), // 0: Carousel
      // #### BƯỚC 2: THÊM LỆNH GỌI API MỚI (TỐI ĐA 10 TOUR) ####
      _appwriteService.getToursWithTotal(queriesFromProvider: [aw.Query.limit(10), aw.Query.orderDesc('\$createdAt')]), // 1: All Tours Section
      // #### KẾT THÚC BƯỚC 2 ####
    ]);
    if (mounted) {
      setState(() {
        _carouselTours = (results[0]['tours'] as List<dynamic>? ?? []).cast<AppwriteTour>();
        // #### BƯỚC 2: CẬP NHẬT STATE ####
        _allToursSection = (results[1]['tours'] as List<dynamic>? ?? []).cast<AppwriteTour>();
        // #### KẾT THÚC BƯỚC 2 ####
      });
    }
    // Lưu ý: Dữ liệu review và hotel là code cứng nên không cần tải ở đây.
  }

  // XÓA BỎ: Hàm `_extractBrandsAndPriceRangeFromAllProductsInternal`

  // ======================================================
  // #### CÁC HÀM QUẢN LÝ STATE VÀ NAVIGATE MỚI ####
  // ======================================================

  // Hàm chuyển đổi nội dung chính
  void _navigateToSection(LandingPageSection section) {
    if (mounted) {
      setState(() {
        _currentSection = section;
      });
      // Khi chuyển section, cuộn lên đầu (ngoại trừ khi quay lại grid)
      if (section != LandingPageSection.tourGrid && _scrollController.hasClients && _scrollController.offset > 0) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    }
  }

  // Xử lý khi nhấn nút booking trên header
  void _handleBookingPressed(String type) {
    if (type == 'flights') {
      _navigateToSection(LandingPageSection.flightSearch);
    } else if (type == 'hotels') {
      _navigateToSection(LandingPageSection.hotelSearch);
    }
  }

  // ======================================================
  // #### THÊM MỚI: XỬ LÝ KHI NHẤN NÚT HỢP TÁC ####
  // ======================================================
  void _handlePartnershipPressed() {
    // SỬA: Thay vì pushNamed, chúng ta điều hướng section
    // Navigator.pushNamed(context, PartnershipScreen.routeName);
    _navigateToSection(LandingPageSection.partnership);
  }
  // ======================================================

  // == Xử lý luồng Khách sạn ==
  void _handleHotelSearch(String location, DateTime checkIn, DateTime checkOut) {
    setState(() {
      _hotelResults = DummyDataService.searchHotels(location);
      _checkInDate = checkIn;
      _checkOutDate = checkOut;
    });
    _navigateToSection(LandingPageSection.hotelResults);
  }

  void _handleHotelSelected(HotelModel hotel) {
    setState(() {
      _selectedHotel = hotel;
    });
    _navigateToSection(LandingPageSection.hotelDetail);
  }

  void _handleHotelBooking(HotelModel hotel, int quantity) {
    // quantity ở đây là số đêm
    final bookingProvider = context.read<MockBookingProvider>();
    bookingProvider.startBooking(MockBookingItem(
      item: hotel,
      quantity: quantity,
      checkIn: _checkInDate,
      checkOut: _checkOutDate,
    ));
    _navigateToSection(LandingPageSection.mockCheckout);
  }

  // == Xử lý luồng Chuyến bay ==
  void _handleFlightSearch(String from, String to, DateTime date) {
    setState(() {
      _flightResults = DummyDataService.searchFlights(from, to, date);
    });
    _navigateToSection(LandingPageSection.flightResults);
  }

  void _handleFlightBooking(FlightModel flight, int quantity) {
    final bookingProvider = context.read<MockBookingProvider>();
    bookingProvider.startBooking(MockBookingItem(
      item: flight,
      quantity: quantity, // quantity ở đây là số vé
    ));
    _navigateToSection(LandingPageSection.mockCheckout);
  }

  // == Xử lý luồng Checkout Mô phỏng ==
  void _handleCheckoutSuccess() {
    _navigateToSection(LandingPageSection.mockSuccess);
  }

  void _handleBackToHome() {
    _navigateToSection(LandingPageSection.home);
  }
  // ======================================================

  // ======================================================
  // #### HÀM MỚI: XỬ LÝ LỌC KHÁCH SẠN ####
  // ======================================================
  void _onHotelLocationSelected(String location) {
    setState(() {
      _selectedHotelLocation = location;
      // Lọc danh sách khách sạn hiển thị trên trang chủ
      _homepageHotels = DummyDataService.searchHotels(location);
    });
  }
  // ======================================================


  // ======================================================
  // #### CẬP NHẬT CÁC HÀM CHUYỂN ĐỔI LOGIC CŨ ####
  // ======================================================
  void _switchToProductGridMode({String? categoryId, String? categoryName, String? searchQuery, String? sectionKey}) {
    if (!mounted) return;
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);
    String title = "Tours"; // Đổi

    // SỬA: Không dùng setState, chỉ gọi _navigateToSection
    // setState(() {
    _navigateToSection(LandingPageSection.tourGrid); // <-- SỬA

    if (searchQuery != null && searchQuery.isNotEmpty) {
      title = "Kết quả cho: '$searchQuery'"; // Đổi
      _currentGridTitleForDisplay = title;
      _activeSearchQuery = searchQuery;
      _activeCategoryId = null;
      _activeSectionKey = null;
      _currentlySelectedCategoryIdOnLanding = null; // SỬA: Đặt là null khi search
    } else if (categoryId != null && categoryId.isNotEmpty) {
      title = categoryName ?? "Tours"; // Đổi
      if (categoryId == 'cat0') title = "Tất cả Tour"; // Đổi
      _currentGridTitleForDisplay = title;
      _activeCategoryId = categoryId;
      _activeSearchQuery = null;
      _activeSectionKey = null;
      _currentlySelectedCategoryIdOnLanding = categoryId;
    } else if (sectionKey != null) {
      // XÓA 3 SECTION KHỎI LOGIC NÀY
      _currentGridTitleForDisplay = title;
      _activeSectionKey = sectionKey;
      _activeCategoryId = null;
      _activeSearchQuery = null;
      _currentlySelectedCategoryIdOnLanding = null; // SỬA: Đặt là null
    }
    _currentMobileTabIndex = 0;
    // });

    tourProvider.setFilterAndSortParameters(
        categoryId: _activeCategoryId,
        searchQuery: _activeSearchQuery,
        sectionKey: _activeSectionKey,
        clearCategory: searchQuery != null || sectionKey != null,
        clearSearch: categoryId != null || sectionKey != null,
        clearSection: categoryId != null || searchQuery != null,
        // brands: tourProvider.selectedBrands, // XÓA
        priceRange: tourProvider.currentPriceRange,
        rating: tourProvider.selectedRating,
        sortOrder: tourProvider.currentSortOrder, // Xóa logic sort đặc biệt
        initialLoad: true
    );
    developer.log("Switched to Grid Mode. Title: $_currentGridTitleForDisplay. Category ID passed to Header: $_currentlySelectedCategoryIdOnLanding. Provider state: cat=${tourProvider.activeCategoryId}, search=${tourProvider.activeSearchQuery}, section=${tourProvider.activeSectionKey}", name: "LandingScreen.SwitchMode");
  }

  void _switchToLandingMode() {
    if (!mounted) return;
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);

    // SỬA: Chỉ gọi _navigateToSection
    // setState(() {
    _navigateToSection(LandingPageSection.home); // <-- SỬA
    // _isShowingProductGrid = false; // <-- THAY THẾ
    _currentGridTitleForDisplay = null;
    _currentlySelectedCategoryIdOnLanding = null;
    _activeCategoryId = null;
    _activeSearchQuery = null;
    _activeSectionKey = null;
    _currentMobileTabIndex = 0;
    // });

    // THAY ĐỔI: Dùng TourProvider và xóa 'brands'
    tourProvider.setFilterAndSortParameters(
        clearCategory: true,
        clearSearch: true,
        clearSection: true,
        // brands: [], // XÓA
        priceRange: RangeValues(tourProvider.minPossiblePrice, tourProvider.maxPossiblePrice),
        rating: 0,
        sortOrder: 'name_asc',
        initialLoad: false
    );

    // SỬA: Chỉ kiểm tra carouselTours
    if (_carouselTours.isEmpty) {
      _loadHomepageProductsInternal();
    }
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
    developer.log("Switched to Landing Mode. Selected Category ID for Header: $_currentlySelectedCategoryIdOnLanding", name: "LandingScreen.SwitchMode");
  }
  // ======================================================


  // ======================================================
  // #### SỬA LỖI: XÓA CÁC HÀM BỊ TRÙNG LẶP ####
  // ======================================================
  // XÓA HÀM: _buildProductCardImage
  // XÓA HÀM: _buildTourCard
  // ======================================================


  // --- START: MODIFIED _buildImageCarouselSection() ---
  Widget _buildImageCarouselSection(ThemeData theme) {
    if (_isLoadingHomepageProducts && _carouselTours.isEmpty) { // Đổi
      return Container(
        height: 220 + 8 + 16,
        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    final List<Widget> carouselImageWidgets;
    final itemsForDots = _carouselTours.isNotEmpty ? _carouselTours : imgListPlaceholder; // Đổi
    if (_carouselTours.isNotEmpty) { // Đổi
      carouselImageWidgets = _carouselTours.map((tour) { // Đổi
        String imageUrl = imgListPlaceholder[0];
        if (tour.images.isNotEmpty) { // Đổi
          bool isFullUrl = tour.images.first.startsWith('http://') || tour.images.first.startsWith('https://');
          imageUrl = isFullUrl ? tour.images.first : _appwriteService.getProductImageViewUrl(tour.images.first); // Dùng hàm cũ
        }
        return InkWell(
            onTap: () => Navigator.pushNamed(context, ProductDetailScreen.routeName, arguments: {'appwriteTour': tour, 'appwriteProductId': tour.id}), // Đổi
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 5.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.0),
                image: DecorationImage(
                  image: NetworkImage(imageUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(Colors.pinkAccent.withOpacity(0.2), BlendMode.darken),
                  onError: (exception, stackTrace) {
                    developer.log("Carousel Image Error: $imageUrl, $exception", name:"LandingScreen.Carousel");
                  },
                ),
              ),
              child: Stack(children: [
                Positioned(
                  bottom: 10, left: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.lightBlueAccent.withOpacity(0.2), Colors.black.withOpacity(0.7)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12.0))
                    ),
                    child: Text(tour.name, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500, shadows: [Shadow(blurRadius: 3.0, color: Colors.black.withOpacity(0.6))]), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center), // Đổi
                  ),
                ),
              ],
              ),
            )
        );
      }).toList();
    } else {
      carouselImageWidgets = imgListPlaceholder.map((imgUrl) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 5.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.0),
          image: DecorationImage(image: NetworkImage(imgUrl), fit: BoxFit.fitHeight),
        ),
      )).toList();
    }
    return Column(
      children: [
        Container(
          child: CarouselSlider(
            items: carouselImageWidgets,
            options: CarouselOptions(
                height: 220,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 4),
                aspectRatio: 16 / 9,
                viewportFraction: 0.5,
                enlargeCenterPage: true,
                enlargeFactor: 0.3,
                onPageChanged: (index, reason) {
                  if (mounted) setState(() => _currentCarouselIndex = index);
                }
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: itemsForDots.asMap().entries.map((entry) {
            return Container(
              width: _currentCarouselIndex == entry.key ? 9.0 : 7.0,
              height: _currentCarouselIndex == entry.key ? 9.0 : 7.0,
              margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 3.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (theme.colorScheme.onBackground).withOpacity(_currentCarouselIndex == entry.key ? 0.9 : 0.4),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
// --- END: MODIFIED _buildImageCarouselSection() ---
// --- XÓA: Hàm `_buildHorizontalProductSection` không còn cần thiết

// THAY ĐỔI: `_buildFilterAndSortPanel` (ĐÃ DỊCH VÀ CẬP NHẬT)
  Widget _buildFilterAndSortPanel(ThemeData theme, TourProvider tourProvider) { // Đổi
    return SingleChildScrollView(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Sắp xếp", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: tourProvider.currentSortOrder, // Đổi
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: 'name_asc', child: Text("Tên: A-Z", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'name_desc', child: Text("Tên: Z-A", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'price_asc', child: Text("Giá: Tăng dần", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'price_desc', child: Text("Giá: Giảm dần", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'rating_desc', child: Text("Đánh giá: Cao nhất", style: theme.textTheme.bodyMedium)), // <-- TÍNH NĂNG MỚI (Đã dịch)
            ],
            onChanged: (value) {
              if (value != null) {
                tourProvider.setFilterAndSortParameters(sortOrder: value); // Đổi
              }
            },
          ),

          // --- TÍNH NĂNG MỚI: LỌC THEO ĐỊA ĐIỂM (Đã dịch) ---
          const SizedBox(height: 20),
          Text("Lọc theo Địa điểm", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: tourProvider.activeLocation,
            hint: Text("Chọn địa điểm", style: theme.textTheme.bodyMedium),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              isDense: true,
            ),
            items: [
              // Trong ứng dụng thực tế, danh sách này nên đến từ provider hoặc constants
              DropdownMenuItem(value: 'Hà Nội', child: Text("Hà Nội", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Đà Nẵng', child: Text("Đà Nẵng", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'TP. Hồ Chí Minh', child: Text("TP. Hồ Chí Minh", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Hội An', child: Text("Hội An", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Phú Quốc', child: Text("Phú Quốc", style: theme.textTheme.bodyMedium)),
            ],
            onChanged: (value) {
              tourProvider.setFilterAndSortParameters(location: value);
            },
          ),
          // --- KẾT THÚC KHỐI MỚI ---

          const SizedBox(height: 20),
          Text("Lọc theo Giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          Text(
            "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(tourProvider.currentPriceRange.start)} đ - " // Đổi
                "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(tourProvider.currentPriceRange.end)} đ", // Đổi
            style: theme.textTheme.bodyMedium,
          ),
          if (tourProvider.minPossiblePrice < tourProvider.maxPossiblePrice) // Đổi
            RangeSlider(
              values: tourProvider.currentPriceRange, // Đổi
              min: tourProvider.minPossiblePrice, // Đổi
              max: tourProvider.maxPossiblePrice, // Đổi
              divisions: (tourProvider.maxPossiblePrice > tourProvider.minPossiblePrice && (tourProvider.maxPossiblePrice - tourProvider.minPossiblePrice) > 100000) ? 100 : null, // Đổi
              labels: RangeLabels(
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(tourProvider.currentPriceRange.start.round()), // Đổi
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(tourProvider.currentPriceRange.end.round()), // Đổi
              ),
              onChanged: (RangeValues values) => tourProvider.setFilterAndSortParameters(priceRange: values), // Đổi
              activeColor: theme.colorScheme.primary,
              inactiveColor: theme.colorScheme.primary.withOpacity(0.3),
            )
          else if (!_isLoadingHomepageProducts)
            Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang cập nhật khoảng giá...", style: TextStyle(color: Colors.grey))), // DỊCH
          const SizedBox(height: 20),
          Text("Lọc theo Đánh giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              int starValue = index + 1;
              return IconButton(
                icon: Icon(
                  starValue <= tourProvider.selectedRating ? Icons.star_rounded : Icons.star_border_rounded, // Đổi
                  color: starValue <= tourProvider.selectedRating ? Colors.amberAccent.shade700 : theme.iconTheme.color?.withOpacity(0.7), // Đổi
                  size: 24,
                ),
                onPressed: () {
                  double newRating = (tourProvider.selectedRating == starValue.toDouble()) ? 0 : starValue.toDouble(); // Đổi
                  tourProvider.setFilterAndSortParameters(rating: newRating); // Đổi
                },
              );
            }),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              tourProvider.setFilterAndSortParameters( // Đổi
                priceRange: RangeValues(tourProvider.minPossiblePrice, tourProvider.maxPossiblePrice), // Đổi
                rating: 0,
                sortOrder: 'name_asc',
                clearLocation: true, // <-- TÍNH NĂNG MỚI
                categoryId: tourProvider.activeCategoryId, // Đổi
                searchQuery: tourProvider.activeSearchQuery, // Đổi
                sectionKey: tourProvider.activeSectionKey, // Đổi
              );
            },
            child: const Text("Xoá bộ lọc"), // DỊCH
            style: theme.elevatedButtonTheme.style?.copyWith(
              backgroundColor: MaterialStateProperty.all(theme.colorScheme.surface.withOpacity(0.8)),
              foregroundColor: MaterialStateProperty.all(theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

// ======================================================
// #### SỬA: CẬP NHẬT DIALOG CHO YÊU CẦU MỚI ####
// ======================================================
  void _showMobileFilterDialog(ThemeData theme, TourProvider tourProvider) { // Đổi
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // SỬA: Để thấy bo góc của Container
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          // ======================================================
          // #### BẮT ĐẦU SỬA LỖI (THEO YÊU CẦU) ####
          // ======================================================
          decoration: BoxDecoration(
            color: theme.cardColor, // SỬA: Nền trắng (hoặc màu thẻ)
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          // ======================================================
          // #### KẾT THÚC SỬA LỖI ####
          // ======================================================
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(10)),
              ),
              Text("Lọc & Sắp xếp", style: theme.textTheme.titleLarge), // DỊCH
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  child: _buildFilterAndSortPanel(theme, tourProvider), // Đổi
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Xem kết quả"), // DỊCH
                style: theme.elevatedButtonTheme.style?.copyWith(minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48))),
              ),
            ],
          ),
        ),
      ),
    );
  }
// ======================================================
// #### KẾT THÚC SỬA DIALOG ####
// ======================================================

// --- NEW WIDGETS ---
  Widget _buildValuePropositionSection(ThemeData theme) {
    // Giá trị cốt lõi: Đảm bảo chất lượng (Quy trình 5 bước) và Hỗ trợ
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      constraints: BoxConstraints(maxWidth: _maxContentWidth),
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildValueItem(theme, Icons.verified_user_outlined, 'Đã Thẩm Định 5 Bước', 'Cam kết chất lượng trải nghiệm bản địa.'),
          _buildValueItem(theme, Icons.support_agent_outlined, 'Hỗ Trợ 24/7', 'Phản hồi nhanh chóng mọi tình huống.'),
          _buildValueItem(theme, Icons.eco_outlined, 'Du Lịch Bền Vững', 'Góp phần bảo tồn văn hóa và môi trường.'),
        ],
      ),
    );
  }

  Widget _buildValueItem(ThemeData theme, IconData icon, String title, String subtitle) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          children: [
            Icon(icon, size: 30, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center, maxLines: 1),
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center, maxLines: 2),
          ],
        ),
      ),
    );
  }
// ======================================================
// #### BẮT ĐẦU: XÓA BỎ _buildThemeCategorySection ####
// ======================================================
// Widget _buildThemeCategorySection(ThemeData theme, TourProvider provider) {
//   ... (Toàn bộ hàm này đã bị xóa) ...
// }
// ======================================================
// #### KẾT THÚC: XÓA BỎ _buildThemeCategorySection ####
// ======================================================


// ======================================================
// #### BẮT ĐẦU: WIDGET MÃ ƯU ĐÃI (THAY THẾ) ####
// ======================================================

// Widget cho từng card ưu đãi
  Widget _buildCouponCard(ThemeData theme, _CouponData coupon) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      color: Color(0xFFA7E0F3), // Màu nền nổi bật
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween, // Đẩy nội dung
          children: [
            // 1. Tiêu đề và điều kiện
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coupon.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  coupon.condition,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer.withOpacity(0.8),
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 2. Mã và nút Copy
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3))
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Mã
                  Flexible(
                    child: Text(
                      coupon.code,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: Colors.white.withOpacity(0.8),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Nút Copy
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: coupon.code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Đã sao chép mã: ${coupon.code}'),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(10),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(40, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      "COPY",
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

// Widget cho cả section (responsive)
  Widget _buildCouponSection(ThemeData theme) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isMobile = screenWidth < kMobileLayoutBreakpoint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 20.0, _headerPaddingHorizontal, 10.0),
          child: Text(
            "Mã Ưu Đãi",
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),

        if (isMobile)
        // Layout Mobile: Cuộn ngang
          Container(
            height: 145, // Chiều cao cố định cho card
            margin: const EdgeInsets.only(bottom: 10),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
              itemCount: _dummyCoupons.length,
              itemBuilder: (context, index) {
                return Container(
                  width: 280, // Chiều rộng cố định cho card mobile
                  margin: const EdgeInsets.only(right: 12),
                  child: _buildCouponCard(theme, _dummyCoupons[index]),
                );
              },
            ),
          )
        else
        // Layout Web/Tablet: Dàn 3 cột
          Container(
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            margin: const EdgeInsets.only(bottom: 20),
            // ======================================================
            // #### SỬA LỖI: THAY THẾ .map().toList() BẰNG for...in ####
            // ======================================================
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final coupon in _dummyCoupons)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0), // Khoảng cách giữa các card
                      child: _buildCouponCard(theme, coupon),
                    ),
                  ),
              ],
            ),
            // ======================================================
            // #### KẾT THÚC SỬA LỖI ####
            // ======================================================
          ),
      ],
    );
  }

// ======================================================
// #### KẾT THÚC: WIDGET MÃ ƯU ĐÃI (THAY THẾ) ####
// ======================================================


// ======================================================
// #### BƯỚC 2: CẬP NHẬT _buildStorytellingSection ####
// ======================================================
  Widget _buildStorytellingSection(ThemeData theme) {
    // SỬA: Lấy tối đa 7 bài viết
    final articlesToShow = DUMMY_ARTICLES.take(7).toList();

    if (articlesToShow.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 20.0, _headerPaddingHorizontal, 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Tạp Chí GoLoca", // Tiêu đề ngắn
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  // Điều hướng đến trang Blog List
                  // SỬA: Không dùng Navigator.pushNamed
                  _navigateToSection(LandingPageSection.blog);
                },
                child: Text(
                    "Xem tất cả",
                    style: TextStyle(
                        decoration: TextDecoration.underline,
                        color: Colors.grey[700], // Màu xám đậm hơn cho theme sáng
                        fontSize: 12
                    )
                ),
              ),
            ],
          ),
        ),

        Container(
          height: 220, // Chiều cao của card
          margin: const EdgeInsets.only(top: 10, bottom: 20),
          child: ListView.builder( // Dùng ListView.builder
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            itemCount: articlesToShow.length, // SỬA: Dùng độ dài của list
            itemBuilder: (context, index) {
              final article = articlesToShow[index];
              // Gọi hàm _buildStoryCard mới
              return _buildStoryCard(theme, article);
            },
          ),
        )
      ],
    );
  }

// ======================================================
// #### BƯỚC 3: CẬP NHẬT _buildStoryCard ####
// ======================================================
  Widget _buildStoryCard(ThemeData theme, BlogArticle article) {
    return Container(
      width: 250, // Chiều rộng của card
      margin: const EdgeInsets.only(right: 15),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: InkWell( // Bọc trong InkWell
          onTap: () {
            // Điều hướng đến trang chi tiết bài viết
            // SỬA: Không dùng Navigator.pushNamed
            // Tạm thời chưa hỗ trợ chi tiết blog trong landing_screen
            // Bạn có thể mở rộng enum để hỗ trợ
            developer.log("Hiển thị chi tiết Blog (chưa hỗ trợ trong LandingScreen)", name: "LandingScreen");
            Navigator.pushNamed(
                context,
                BlogDetailScreen.routeName,
                arguments: article.id // Truyền ID
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Image.network( // Dùng Image.network
                  article.featuredImageUrl, // Dùng ảnh từ data
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[300], // Màu nền sáng
                      child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey))
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        article.title, // Dùng title từ data
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis
                    ),
                    const SizedBox(height: 4),
                    Text(
                        article.excerpt, // Dùng excerpt từ data
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey[700]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
// --- END NEW WIDGETS ---

// ======================================================
// #### BƯỚC 3: HÀM WIDGET MỚI CHO TẤT CẢ TOUR ####
// ======================================================
  Widget _buildAllToursSection(ThemeData theme) {
    if (_isLoadingHomepageProducts && _allToursSection.isEmpty) {
      // Hiển thị skeleton/loading
      return Container(
        height: 320, // Chiều cao ước tính
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_allToursSection.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 20.0, _headerPaddingHorizontal, 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Tất Cả Tours", // Tiêu đề
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  // Link qua thiết kế có sẵn (chế độ grid view)
                  _switchToProductGridMode(
                      categoryId: 'cat0', // 'cat0' để hiển thị tất cả
                      categoryName: 'Tất cả Tour'
                  );
                },
                child: Text(
                    "Xem tất cả",
                    style: TextStyle(
                        decoration: TextDecoration.underline,
                        color: Colors.grey[700],
                        fontSize: 12
                    )
                ),
              ),
            ],
          ),
        ),

        // ListView cuộn ngang
        Container(
          height: 320, // Chiều cao cố định cho ListView (bao gồm card)
          margin: const EdgeInsets.only(top: 10, bottom: 20),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            itemCount: _allToursSection.length,
            itemBuilder: (context, index) {
              final tour = _allToursSection[index];
              // ======================================================
              // #### SỬA LỖI: THAY THẾ HÀM NỘI BỘ BẰNG WIDGET ####
              // ======================================================
              return Container(
                // ======================================================
                // #### YÊU CẦU: TĂNG CHIỀU RỘNG CARD ####
                // ======================================================
                width: 250, // <-- TĂNG TỪ 210 LÊN 250
                // ======================================================
                margin: const EdgeInsets.only(right: 15),
                child: TourCard(
                  tour: tour,
                ),
              );
              // ======================================================
            },
          ),
        )
      ],
    );
  }
// ======================================================
// #### KẾT THÚC BƯỚC 3 ####
// ======================================================


// #### BẮT ĐẦU: THÊM MỤC ĐÁNH GIÁ (WIDGETS) ####

// Widget helper để hiển thị sao đánh giá
  Widget _buildRatingStars(double? rating) {
    if (rating == null || rating == 0) return const SizedBox.shrink();
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;

    List<Widget> stars = List.generate(fullStars, (index) {
      return Icon(Icons.star_rounded, size: 16, color: Colors.amber[700]);
    });

    if (hasHalfStar) {
      stars.add(Icon(Icons.star_half_rounded, size: 16, color: Colors.amber[700]));
    }

    int remainingStars = 5 - stars.length;
    if (remainingStars > 0) {
      stars.addAll(List.generate(remainingStars, (index) {
        return Icon(Icons.star_border_rounded, size: 16, color: Colors.amber[700]);
      }));
    }

    return Row(mainAxisSize: MainAxisSize.min, children: stars);
  }

// Widget cho từng card đánh giá (tương tự _buildStoryCard)
  Widget _buildReviewCard(ThemeData theme, AppwriteReview review) {
    // 1. Thêm dòng này để lấy service (Cần 'context' có sẵn)
    // Bạn cần đảm bảo 'context' có thể truy cập được ở đây.
    // Nếu hàm này được gọi từ một hàm build() khác, 'context' đã có sẵn.
    // Giả sử 'context' đã có, nếu không bạn cần truyền 'context' vào hàm này.
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);

    return Container(
      width: 250, // Chiều rộng cố định
      margin: const EdgeInsets.only(right: 15),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: InkWell(
          // #### THAY ĐỔI: Thêm onTap để gọi Dialog ####
          onTap: () {
            _showReviewDetailDialog(context, theme, review);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Phần ảnh (nếu có) hoặc icon quote (nếu không)
              Expanded(
                child: (review.images.isNotEmpty)
                    ? Builder( // Sử dụng Builder để có context
                    builder: (context) {
                      // #### BẮT ĐẦU SỬA LỖI ####
                      final String imagePath = review.images.first;

                      // Kiểm tra xem đây là asset cục bộ hay URL mạng
                      if (imagePath.startsWith('assets/')) {
                        // Nếu là asset, dùng Image.asset
                        return Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                              color: Colors.grey[300],
                              child: const Center(child: Icon(Icons.broken_image, color: Colors.grey))),
                        );
                      } else {
                        // Nếu không, giữ logic cũ (cho Appwrite hoặc placeholder URL)
                        final imageUrl = (imagePath.startsWith('http'))
                            ? imagePath
                            : appwriteService.getProductImageViewUrl(imagePath);

                        return Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                              color: Colors.grey[300],
                              child: const Center(child: Icon(Icons.broken_image, color: Colors.grey))),
                        );
                      }
                      // #### KẾT THÚC SỬA LỖI ####
                    }
                )
                    : Container( // Nếu không có ảnh, hiển thị icon trích dẫn
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  width: double.infinity,
                  child: Center(
                    child: Icon(
                      Icons.format_quote_rounded,
                      size: 40,
                      color: theme.colorScheme.primary.withOpacity(0.7),
                    ),
                  ),
                ),
              ),

              // Phần nội dung text
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tên và sao
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            review.userName,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _buildRatingStars(review.rating),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Nội dung bình luận
                    Text(
                      review.comment,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: Colors.grey[700]),
                      maxLines: 2, // Giới hạn 2 dòng
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
// Widget cho cả section (tương tự _buildStorytellingSection)
  Widget _buildHomepageReviewsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 20.0, _headerPaddingHorizontal, 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Đánh Giá Chân Thực", // Tiêu đề
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                // #### THAY ĐỔI: Điều hướng đến trang list review ####
                onPressed: () {
                  Navigator.pushNamed(context, ReviewListScreen.routeName);
                },
                child: Text(
                    "Xem tất cả",
                    style: TextStyle(
                        decoration: TextDecoration.underline,
                        color: Colors.grey[700],
                        fontSize: 12
                    )
                ),
              ),
            ],
          ),
        ),

        // ListView cuộn ngang
        Container(
          height: 220, // Chiều cao của card (bằng Tạp chí)
          margin: const EdgeInsets.only(top: 10, bottom: 20),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            itemCount: _dummyHomepageReviews.length,
            itemBuilder: (context, index) {
              final review = _dummyHomepageReviews[index];
              return _buildReviewCard(theme, review);
            },
          ),
        )
      ],
    );
  }

// #### HÀM MỚI: Hiển thị Dialog chi tiết review ####
  void _showReviewDetailDialog(BuildContext context, ThemeData theme, AppwriteReview review) {
    // Thêm dòng này để lấy AppwriteService
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          // Tiêu đề: Tên + Sao
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  review.userName,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
              ),
              _buildRatingStars(review.rating),
            ],
          ),
          // Nội dung: Comment + Lưới ảnh (có thể cuộn)
          content: Container(
            width: double.maxFinite, // Chiếm tối đa chiều rộng dialog
            // Giới hạn chiều cao
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
            child: SingleChildScrollView( // Cho phép cuộn
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Bình luận
                  Text(
                    review.comment,
                    style: theme.textTheme.bodyMedium,
                  ),
                  // Lưới ảnh (nếu có)
                  if (review.images.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true, // Quan trọng khi lồng cuộn
                      physics: const NeverScrollableScrollPhysics(), // Quan trọng khi lồng cuộn
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, // Lưới 2 cột
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: review.images.length,
                      itemBuilder: (context, index) {
                        // #### BẮT ĐẦU SỬA LỖI ####
                        final String imagePath = review.images[index];

                        return ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: (imagePath.startsWith('assets/'))
                              ? Image.asset( // Dùng Image.asset
                            imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: Colors.grey[200],
                                  child: Icon(Icons.broken_image, color: Colors.grey[600]),
                                ),
                          )
                              : Image.network( // Dùng Image.network
                            // Kiểm tra xem nó là URL đầy đủ (như placeholder) hay là ID Appwrite
                            (imagePath.startsWith('http'))
                                ? imagePath
                                : appwriteService.getProductImageViewUrl(imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: Colors.grey[200],
                                  child: Icon(Icons.broken_image, color: Colors.grey[600]),
                                ),
                          ),
                        );
                        // #### KẾT THÚC SỬA LỖI ####
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Nút đóng
          actions: [
            TextButton(
              child: const Text("Đóng"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
// #### KẾT THÚC: THÊM MỤC ĐÁNH GIÁ (WIDGETS) ####

// ======================================================
// #### BẮT ĐẦU: CÁC WIDGET MỚI CHO YÊU CẦU ####
// ======================================================

// Widget cho card khách sạn (tương tự _buildStoryCard)
  Widget _buildHotelStoryCard(ThemeData theme, HotelModel hotel) {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

    return Container(
      width: 250, // Chiều rộng của card (giống Tạp chí)
      margin: const EdgeInsets.only(right: 15),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: InkWell(
          onTap: () {
            // Sử dụng lại hàm đã có để điều hướng
            _handleHotelSelected(hotel);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Hero(
                  // Thêm Hero tag để khớp với HotelCard
                  tag: 'hotel_${hotel.id}',
                  child: Image.asset( // Sửa thành Image.asset
                    hotel.imageUrl, // Dùng ảnh từ data
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[300],
                        child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey))
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        hotel.name, // Dùng title từ data
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis
                    ),
                    const SizedBox(height: 4),
                    Text(
                      // Hiển thị giá
                        'Từ ${formatter.format(hotel.pricePerNight)}/đêm',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: theme.colorScheme.secondary, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

// Widget cho cả mục khách sạn
  Widget _buildHotelSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Tiêu đề và nút "Xem tất cả"
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 20.0, _headerPaddingHorizontal, 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Khách Sạn Nổi Bật",
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  // Điều hướng đến trang tìm kiếm khách sạn
                  _handleBookingPressed('hotels');
                },
                child: Text(
                    "Xem tất cả",
                    style: TextStyle(
                        decoration: TextDecoration.underline,
                        color: Colors.grey[700],
                        fontSize: 12
                    )
                ),
              ),
            ],
          ),
        ),

        // 2. Các nút lọc địa điểm
        Container(
          height: 36,
          margin: const EdgeInsets.only(top: 10, bottom: 10),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            itemCount: _hotelLocations.length,
            itemBuilder: (context, index) {
              final location = _hotelLocations[index];
              final bool isSelected = location == _selectedHotelLocation;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(location),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                  ),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    _onHotelLocationSelected(location);
                  },
                  backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  selectedColor: theme.colorScheme.primary,
                  checkmarkColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                    side: BorderSide(
                      color: isSelected ? Colors.transparent : theme.dividerColor,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // 3. Danh sách card khách sạn
        Container(
          height: 220, // Chiều cao của card (bằng Tạp chí)
          margin: const EdgeInsets.only(top: 10, bottom: 20),
          child: _homepageHotels.isEmpty
              ? Center(child: Text("Không tìm thấy khách sạn.", style: TextStyle(color: Colors.grey[600])))
              : ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            itemCount: _homepageHotels.length,
            itemBuilder: (context, index) {
              final hotel = _homepageHotels[index];
              return _buildHotelStoryCard(theme, hotel);
            },
          ),
        )
      ],
    );
  }
  // Widget cho một bước thẩm định
  Widget _buildVettedStep(ThemeData theme, IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

// Widget cho cả mục "Thẩm định 5 bước"
  Widget _buildVettedProcessSection(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
      padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal + 8, vertical: 24),
      margin: const EdgeInsets.only(top: 20, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Quy trình Thẩm định 5 bước GoLoca Vetted",
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildVettedStep(
              theme,
              Icons.admin_panel_settings_outlined,
              "Bước 1: Kiểm tra pháp lý & Năng lực",
              "Xác minh đối tác có đầy đủ giấy phép, không vi phạm các quy tắc về lao động hay môi trường."
          ),
          _buildVettedStep(
              theme,
              Icons.visibility_outlined,
              "Bước 2: Thẩm định trải nghiệm (ẩn danh)",
              "Đội ngũ chuyên gia của GoLoca tham gia tour như một du khách bình thường để đánh giá khách quan nhất."
          ),
          _buildVettedStep(
              theme,
              Icons.eco_outlined,
              "Bước 3: Đánh giá tác động bền vững",
              "Phân tích tour có mang lại lợi ích cho cộng đồng không và có gây hại cho môi trường không."
          ),
          _buildVettedStep(
              theme,
              Icons.health_and_safety_outlined,
              "Bước 4: Phân tích an toàn",
              "Kiểm tra trang thiết bị (áo phao, xe cộ), phương án dự phòng và các kịch bản xử lý khủng hoảng."
          ),
          _buildVettedStep(
              theme,
              Icons.task_alt_outlined,
              "Bước 5: Phê duyệt và giám sát liên tục",
              "Sau khi lên kệ, chúng tôi vẫn tiếp tục giám sát chất lượng qua phản hồi của khách hàng."
          ),
        ],
      ),
    );
  }

// Widget cho mục "Theo dõi chúng tôi"
  Widget _buildFollowUsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 10.0, _headerPaddingHorizontal, 10.0),
          child: Text(
            "Theo dõi chúng tôi",
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center, // SỬA: Thêm để căn giữa
            children: [
              _SocialLogoItem(
                label: "Facebook",
                imagePath: 'assets/images/logo/facebook.png',
              ),
              _SocialLogoItem(
                label: "TikTok",
                imagePath: 'assets/images/logo/tiktok.png',
              ),
              _SocialLogoItem(
                label: "Instagram",
                imagePath: 'assets/images/logo/instagram.png',
              ),
              _SocialLogoItem(
                label: "Twitter",
                imagePath: 'assets/images/logo/twitter.png',
              ),
            ],
          ),
        ),
      ],
    );
  }

// Widget cho nút "Hợp tác"
  Widget _buildPartnerButton(ThemeData theme) {
    // ======================================================
    // #### SỬA: BƯỚC 1: ĐỊNH NGHĨA BO GÓC ####
    // ======================================================
    // Bạn có thể thay đổi số 30.0 này để bo góc nhiều/ít theo ý muốn
    final BorderRadius buttonBorderRadius = BorderRadius.circular(30.0);
    // ======================================================

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal, vertical: 24.0),
      child: Center(
        child: InkWell(
          onTap: () {
            // ======================================================
            // SỬA: DÙNG HÀM NAVIGATE ĐÃ CÓ
            // ======================================================
            _handlePartnershipPressed();
            // ======================================================
          },
          // ======================================================
          // #### SỬA: BƯỚC 2: ÁP DỤNG BO GÓC CHO INKWELL ####
          // ======================================================
          borderRadius: buttonBorderRadius, // <-- Áp dụng cho hiệu ứng nhấn
          child: BlurredContainer(
            // ======================================================
            // #### SỬA: BƯỚC 3: ÁP DỤNG BO GÓC CHO VIỀN NÚT ####
            // ======================================================
            borderRadius: buttonBorderRadius, // <-- Áp dụng cho viền thực tế
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 24.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.handshake_outlined,
                    color: theme.colorScheme.onSurface,
                    size: 20.0,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Hợp tác với chúng tôi",
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

// ======================================================
// #### KẾT THÚC: CÁC WIDGET MỚI CHO YÊU CẦU ####
// ======================================================


// XÓA: _buildSliverHomepageContent

// ======================================================
// #### BẮT ĐẦU: REFACTOR NỘI DUNG CHÍNH (SLIVERS) ####
// ======================================================

  /// SỬA: Đổi tên từ `_buildHomepageContent` sang `_buildHomepageSlivers`
  /// Giờ đây nó trả về một List<Widget> (là các sliver)
  List<Widget> _buildHomepageSlivers(ThemeData currentTheme, TourProvider tourProvider) {
    return [
      // Bọc từng widget nội dung trong SliverToBoxAdapter
      // Bọc trong Center và Container để giữ max-width

      // 1. Carousel
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            child: _buildImageCarouselSection(currentTheme),
          ),
        ),
      ),

      // 2. Value Proposition Section (NEW)
      SliverToBoxAdapter(
        child: _buildValuePropositionSection(currentTheme),
      ),

      // 3. Coupon Section (THAY THẾ)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildCouponSection(currentTheme),
          ),
        ),
      ),

      // 4. All Tours Section
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildAllToursSection(currentTheme),
          ),
        ),
      ),

      // 5. Storytelling/Blog Section (Đã CẬP NHẬT)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildStorytellingSection(currentTheme),
          ),
        ),
      ),

      // 6. Hotel Section (NEW - Yêu cầu: Dưới Tạp chí)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildHotelSection(currentTheme),
          ),
        ),
      ),

      // 7. Homepage Reviews Section (Để sau Khách sạn)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildHomepageReviewsSection(currentTheme),
          ),
        ),
      ),

      // 8. Vetted Process Section (NEW - Yêu cầu: Dưới Khách sạn)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildVettedProcessSection(currentTheme),
          ),
        ),
      ),

      // 9. Follow Us Section (NEW - Yêu cầu: Tiếp theo)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildFollowUsSection(currentTheme),
          ),
        ),
      ),

      // 10. Partner Button (NEW - Yêu cầu: Tiếp theo)
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildPartnerButton(currentTheme),
          ),
        ),
      ),

      // 11. Footer
      SliverToBoxAdapter(
        child: const WebFooter(), // <-- THÊM VÀO
      ),
    ];
  }


  /// SỬA: Đổi tên từ `_buildProductGridContent` sang `_buildProductGridSlivers`
  /// Giờ đây nó trả về một List<Widget> (là các sliver)
  ///
  /// #### SỬA LỖI CẤU TRÚC ####
  /// Xóa bỏ hoàn toàn logic `isWebView` bị lỗi (nguyên nhân gây lỗi header).
  /// Cả web và mobile giờ đây dùng chung 1 cấu trúc sliver,
  /// vốn đã responsive nhờ `_buildProductGridSliver`.
  List<Widget> _buildProductGridSlivers(ThemeData theme, TextTheme textTheme, CardThemeData cardTheme, TourProvider tourProvider) { // Đổi
    // ======================================================
    // #### KHÔI PHỤC BỘ LỌC: BƯỚC 1 ####
    // Kiểm tra xem có nên hiển thị bộ lọc bên (desktop) hay không.
    // Logic này phải GIỐNG HỆT logic trong hàm `build()`.
    bool isWebView = MediaQuery.of(context).size.width > 800;
    bool showDesktopFilter = isWebView && _currentSection == LandingPageSection.tourGrid;
    // ======================================================

    // 1. Sliver Grid (lấy từ hàm helper)
    final Widget gridSliver = _buildProductGridSliver(theme, tourProvider, showDesktopFilter); // <-- Truyền cờ vào

    // 2. Sliver Loading/End (lấy từ hàm helper)
    final Widget gridFooterSliver = SliverToBoxAdapter(
      child: Column(
        children: [
          if (tourProvider.isLoadingMore) // Đổi
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
            ),
          if (!tourProvider.hasMoreTours && tourProvider.tours.isNotEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore) // Đổi
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(child: Text("Đã hiển thị tất cả tour.", style: TextStyle(color: Colors.grey[600]))), // Đổi
            ),
        ],
      ),
    );

    // 3. TRẢ VỀ CẤU TRÚC SLIVER AN TOÀN (Giống logic mobile cũ)
    return [
      // 1. Tiêu đề và nút lọc (trong Sliver)
      SliverPadding(
        // ======================================================
        // #### KHÔI PHỤC BỘ LỌC: BƯỚC 2 ####
        // Thêm padding bên trái nếu bộ lọc desktop đang hiển thị
        padding: EdgeInsets.only(
            bottom: 12.0,
            left: _headerPaddingHorizontal + (showDesktopFilter ? 10 : 0), // <-- Sửa padding
            right: _headerPaddingHorizontal,
            top: 10.0
        ),
        // ======================================================
        sliver: SliverToBoxAdapter(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _currentGridTitleForDisplay ?? "Tours", // Đổi
                  style: textTheme.headlineSmall?.copyWith(fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // ======================================================
              // #### KHÔI PHỤC BỘ LỌC: BƯỚC 3 ####
              // Chỉ hiển thị nút lọc mobile khi KHÔNG ở desktop
              if (!isWebView) // <-- Giữ nguyên logic cũ
              // ======================================================
                TextButton.icon(
                  onPressed: () => _showMobileFilterDialog(theme, tourProvider), // Đổi
                  icon: Icon(Icons.filter_list_alt, size: 18, color: theme.colorScheme.onBackground.withOpacity(0.8)),
                  label: Text("Lọc & Sắp xếp", style: textTheme.labelSmall?.copyWith(color: theme.colorScheme.onBackground.withOpacity(0.8))), // DỊCH
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                ),
            ],
          ),
        ),
      ),

      // 2. Grid (Sliver)
      gridSliver,

      // 3. Footer (Sliver)
      gridFooterSliver,
    ];
  }


// THAY ĐỔI:
  Widget _buildProductGridSliver(ThemeData theme, TourProvider tourProvider, bool isDesktopFilterShowing) { // <-- Thêm tham số
    final tours = tourProvider.tours; // Đổi
    if (tourProvider.isLoading && tours.isEmpty) { // Đổi
      return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
    }
    if (tours.isEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore) { // Đổi
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Text(
              "Không tìm thấy tour nào cho\n'${_currentGridTitleForDisplay ?? "bộ lọc này"}'.", // Đổi
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebView = screenWidth > kMobileLayoutBreakpoint;
    // ======================================================
    // #### KHÔI PHỤC BỘ LỌC: BƯỚC 4 ####
    // Tính toán chiều rộng của bộ lọc (nếu đang hiển thị)
    double filterPanelWidth = isDesktopFilterShowing ? 280.0 + 12.0 : 0; // 280 content + 12 padding
    // ======================================================

    double availableWidthForGrid = math.min(screenWidth, _maxContentWidth) - (_headerPaddingHorizontal * 2);

    // ======================================================
    // #### KHÔI PHỤC BỘ LỌC: BƯỚC 5 ####
    // Trừ chiều rộng bộ lọc khỏi chiều rộng có sẵn
    if (isDesktopFilterShowing) {
      availableWidthForGrid -= filterPanelWidth;
    }
    // ======================================================

    int crossAxisCount = (availableWidthForGrid / 180).floor().clamp(2, 5);
    if (isWebView) {
      if (availableWidthForGrid > 800) crossAxisCount = 4;
      else if (availableWidthForGrid > 550) crossAxisCount = 3;
      else crossAxisCount = 2;
    } else {
      crossAxisCount = (screenWidth / 170).floor().clamp(2,3);
    }
    double cardSpacing = 10.0;
    double cardWidth = (availableWidthForGrid - (crossAxisCount - 1) * cardSpacing) / crossAxisCount;
    cardWidth = cardWidth > 0 ? cardWidth : 150;
    double imageHeight = cardWidth / PRODUCT_IMAGE_ASPECT_RATIO;
    double totalCardHeight = imageHeight + TOUR_CARD_TEXT_SECTION_HEIGHT_ESTIMATE; // Đổi
    double childAspectRatio = totalCardHeight > 0 ? cardWidth / totalCardHeight : 1.0;
    childAspectRatio = childAspectRatio > 0.1 ? childAspectRatio.clamp(0.55, 0.85) : 0.6;

    return SliverPadding(
      // ======================================================
      // #### KHÔI PHỤC BỘ LỌC: BƯỚC 6 ####
      // Thêm padding bên trái nếu bộ lọc desktop đang hiển thị
      padding: EdgeInsets.symmetric(
          horizontal: _headerPaddingHorizontal + (isDesktopFilterShowing ? 10 : 0), // <-- Sửa padding
          vertical: 10.0
      ),
      // ======================================================
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: cardSpacing,
          mainAxisSpacing: cardSpacing,
          childAspectRatio: childAspectRatio,
        ),
        delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) {
            if (index == tours.length && tourProvider.isLoadingMore) { // Đổi
              return const Center(child: CircularProgressIndicator(strokeWidth: 2.0));
            }
            if (index >= tours.length) return null; // Đổi
            // ======================================================
            // #### SỬA LỖI: THAY THẾ HÀM NỘI BỘ BẰNG WIDGET ####
            // ======================================================
            return TourCard(
              tour: tours[index],
            );
            // ======================================================
          },
          childCount: tours.length + (tourProvider.isLoadingMore && tourProvider.tours.isNotEmpty ? 1 : 0), // Đổi
        ),
      ),
    );
  }
// --- END: MODIFIED _buildProductGridSliver() ---

// ======================================================
// #### HÀM BUILD NỘI DUNG CHÍNH MỚI (TRẢ VỀ SLIVERS) ####
// ======================================================
  List<Widget> _buildCurrentSlivers(ThemeData currentTheme, TextTheme textTheme, CardThemeData cardTheme, TourProvider tourProvider) {
    // Hàm này trả về một List<Widget> (là các slivers)

    // Bọc các màn hình con (không phải sliver) trong SliverFillRemaining
    // để chúng chiếm toàn bộ không gian còn lại
    final Widget flightSearch = SliverFillRemaining(child: FlightSearchScreen(onSearch: _handleFlightSearch));
    final Widget flightResults = SliverFillRemaining(child: FlightResultsScreen(flights: _flightResults, onBookNow: _handleFlightBooking));
    final Widget hotelSearch = SliverFillRemaining(child: HotelSearchScreen(onSearch: _handleHotelSearch));
    final Widget hotelResults = SliverFillRemaining(child: HotelResultsScreen(hotels: _hotelResults, onHotelSelected: _handleHotelSelected, onBookNow: _handleHotelBooking));
    final Widget hotelDetail = SliverFillRemaining(child: _selectedHotel != null ? HotelDetailScreen(hotel: _selectedHotel!, onBookNow: _handleHotelBooking) : hotelResults); // Fallback
    final Widget blogList = SliverFillRemaining(child: BlogListScreen());

    // <<< THÊM MỚI >>>
    // PartnershipScreen là một màn hình đầy đủ (có Scaffold riêng),
    // chúng ta bọc nó trong SliverFillRemaining.
    final Widget partnershipScreen = SliverFillRemaining(
      hasScrollBody: false, // Vì PartnershipScreen có thể tự cuộn
      child: PartnershipScreen(),
    );
    // <<< KẾT THÚC THÊM MỚI >>>


    VoidCallback onBack;
    if (context.read<MockBookingProvider>().bookingItem?.item is FlightModel) {
      onBack = () => _navigateToSection(LandingPageSection.flightResults);
    } else {
      onBack = () => _navigateToSection(_selectedHotel != null ? LandingPageSection.hotelDetail : LandingPageSection.hotelResults);
    }
    final Widget mockCheckout = SliverFillRemaining(child: MockCheckoutScreen(onCheckoutSuccess: _handleCheckoutSuccess, onBack: onBack));
    final Widget mockSuccess = SliverFillRemaining(child: MockSuccessScreen(onBackToHome: _handleBackToHome));

    switch (_currentSection) {
    // --- Luồng Đặt vé máy bay ---
      case LandingPageSection.flightSearch:
        return [flightSearch];
      case LandingPageSection.flightResults:
        return [flightResults];

    // --- Luồng Đặt khách sạn ---
      case LandingPageSection.hotelSearch:
        return [hotelSearch];
      case LandingPageSection.hotelResults:
        return [hotelResults];
      case LandingPageSection.hotelDetail:
        return [hotelDetail];

    // --- Luồng Checkout Mô phỏng ---
      case LandingPageSection.mockCheckout:
        return [mockCheckout];
      case LandingPageSection.mockSuccess:
        return [mockSuccess];

    // --- Các mục cũ ---
      case LandingPageSection.blog:
        return [blogList];

    // --- THÊM MỚI ---
      case LandingPageSection.partnership:
        return [partnershipScreen];

    // --- Logic cũ ---
      case LandingPageSection.tourGrid:
      // Logic grid cũ (Đã là list slivers)
        return _buildProductGridSlivers(currentTheme, textTheme, cardTheme, tourProvider);

      case LandingPageSection.home:
      default:
      // Trang chủ mặc định (Đã là list slivers)
        return _buildHomepageSlivers(currentTheme, tourProvider);
    }
  }
// ======================================================
// #### KẾT THÚC: REFACTOR NỘI DUNG CHÍNH (SLIVERS) ####
// ======================================================


// GIỮ NGUYÊN: _buildBottomNavItems, _handleMobileTabTap

  List<BottomNavigationBarItem> _buildBottomNavItems(bool isAdmin) {
    List<BottomNavigationBarItem> items = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home_rounded),
        label: 'Trang chủ',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.receipt_long_outlined),
        activeIcon: Icon(Icons.receipt_long_rounded),
        label: 'Đơn hàng', // Sẽ đổi thành 'Lượt đặt'
      ),
    ];
    if (!isAdmin) {
      items.add(
        const BottomNavigationBarItem(
          icon: Icon(Icons.support_agent_outlined),
          activeIcon: Icon(Icons.support_agent_rounded),
          label: 'Hỗ trợ',
        ),
      );
    }
    return items;
  }

  void _handleMobileTabTap(int index, bool isAdmin) {
    final authP = Provider.of<AuthProvider>(context, listen: false);

    // ======================================================
    // #### SỬA LOGIC TAB TAP ####
    // ======================================================
    if (_currentMobileTabIndex == index && index == 0 && _currentSection != LandingPageSection.home) {
      _switchToLandingMode(); // Quay về home nếu đang ở section con
      return;
    }

    if (index == 0) {
      _switchToLandingMode(); // Chuyển về trang chủ
    }
    // ======================================================

    else if (index == 1) {
      if (!authP.isLoggedIn) {
        Navigator.pushNamed(context, LoginScreen.routeName);
        return;
      }
      Navigator.pushNamed(context, OrderHistoryScreen.routeName).then((_) {
        if (mounted) {
          setState(() {
            _currentMobileTabIndex = 0;
            _currentSection = LandingPageSection.home; // Quay về home
            _currentlySelectedCategoryIdOnLanding = null;
          });
        }
      });
    } else if (index == 2 && !isAdmin) {
      if (!authP.isLoggedIn) {
        Navigator.pushNamed(context, LoginScreen.routeName);
        return;
      }
      Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
      Navigator.of(context).pushNamed(SupportChatScreen.routeName).then((_) {
        if (mounted) {
          setState(() {
            _currentMobileTabIndex = 0;
            _currentSection = LandingPageSection.home; // Quay về home
            _currentlySelectedCategoryIdOnLanding = null;
          });
        }
      });
    }
  }

// ======================================================
// #### BẮT ĐẦU: HÀM BUILD() CHÍNH ĐÃ SỬA ĐỔI ####
// ======================================================
  @override
  Widget build(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    final CardThemeData cardTheme = currentTheme.cardTheme;
    // THAY ĐỔI: Dùng TourProvider
    final TourProvider tourProvider = Provider.of<TourProvider>(context);
    final AuthProvider authProvider = Provider.of<AuthProvider>(context);
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool showBottomNav = screenWidth < kMobileLayoutBreakpoint;

    // ======================================================
    // #### KHÔI PHỤC BỘ LỌC: BƯỚC 7 ####
    // Quyết định xem có nên hiển thị bố cục Desktop Grid đặc biệt không
    final bool isWebView = screenWidth > 800; // Định nghĩa breakpoint cho web
    final bool useDesktopGridRowLayout = isWebView && _currentSection == LandingPageSection.tourGrid;
    // ======================================================

    // ======================================================
    // #### BẮT ĐẦU SỬA LỖI 1: XÁC ĐỊNH LOẠI BOOKING HIỆN TẠI ####
    // ======================================================
    String? currentBookingType;
    if (_currentSection == LandingPageSection.flightSearch ||
        _currentSection == LandingPageSection.flightResults) {
      currentBookingType = 'flights';
    } else if (_currentSection == LandingPageSection.hotelSearch ||
        _currentSection == LandingPageSection.hotelResults ||
        _currentSection == LandingPageSection.hotelDetail) {
      currentBookingType = 'hotels';
    }
    // <<< SỬA: THÊM LOGIC CHO PARTNERSHIP >>>
    else if (_currentSection == LandingPageSection.partnership) {
      currentBookingType = 'partnership';
    }
    // Giữ trạng thái selected ngay cả khi đang ở trang checkout
    else if (_currentSection == LandingPageSection.mockCheckout) {
      final bookingItem = context.read<MockBookingProvider>().bookingItem;
      if (bookingItem?.item is FlightModel) {
        currentBookingType = 'flights';
      } else if (bookingItem?.item is HotelModel) {
        currentBookingType = 'hotels';
      }
    }
    // ======================================================
    // #### KẾT THÚC SỬA LỖI 1 ####
    // ======================================================

    // SỬA: Tạo delegate cho header
    final headerDelegate = AppHeaderSliverDelegate(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _switchToLandingMode,
      onSearchSubmitted: (query) => _switchToProductGridMode(searchQuery: query),
      onCategorySelected: (catId, catName) {
        tourProvider.fetchCategories(); // Đảm bảo categories được load
        _switchToProductGridMode(categoryId: catId, categoryName: catName);
      },
      onBookingPressed: _handleBookingPressed,
      // ======================================================
      // #### THÊM MỚI: TRUYỀN CALLBACK HỢP TÁC ####
      // ======================================================
      onPartnershipPressed: _handlePartnershipPressed,
      // ======================================================
      selectedBookingType: currentBookingType,
      selectedCategoryId: _currentSection == LandingPageSection.tourGrid
          ? _currentlySelectedCategoryIdOnLanding
          : null,
      onOrderHistoryPressed: kIsWeb && authProvider.isLoggedIn && screenWidth >= kDesktopWebBreakpoint ? () {
        Navigator.pushNamed(context, OrderHistoryScreen.routeName);
      } : null,
      onChatSupportPressed: (kIsWeb && screenWidth >= kDesktopWebBreakpoint && !authProvider.isAdmin)
          ? () {
        final authP = Provider.of<AuthProvider>(context, listen: false);
        if (!authP.isLoggedIn) {
          Navigator.pushNamed(context, LoginScreen.routeName);
          return;
        }
        Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
        Navigator.of(context).pushNamed(SupportChatScreen.routeName);
      }
          : null,
      tourProvider: tourProvider,
    );

    // ======================================================
    // #### KHÔI PHỤC BỘ LỌC: BƯỚC 8 ####
    // Tạo Header tĩnh (FixedHeaderPart)
    // Nó sẽ được dùng trong cả 2 bố cục
    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _switchToLandingMode,
      onSearchSubmitted: (query) => _switchToProductGridMode(searchQuery: query),
      onCategorySelected: (catId, catName) {
        tourProvider.fetchCategories(); // Đảm bảo categories được load
        _switchToProductGridMode(categoryId: catId, categoryName: catName);
      },
      onBookingPressed: _handleBookingPressed,
      onPartnershipPressed: _handlePartnershipPressed,
      selectedBookingType: currentBookingType,
      selectedCategoryId: _currentSection == LandingPageSection.tourGrid
          ? _currentlySelectedCategoryIdOnLanding
          : null,
      onOrderHistoryPressed: kIsWeb && authProvider.isLoggedIn && screenWidth >= kDesktopWebBreakpoint ? () {
        Navigator.pushNamed(context, OrderHistoryScreen.routeName);
      } : null,
      onChatSupportPressed: (kIsWeb && screenWidth >= kDesktopWebBreakpoint && !authProvider.isAdmin)
          ? () {
        final authP = Provider.of<AuthProvider>(context, listen: false);
        if (!authP.isLoggedIn) {
          Navigator.pushNamed(context, LoginScreen.routeName);
          return;
        }
        Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
        Navigator.of(context).pushNamed(SupportChatScreen.routeName);
      }
          : null,
      tourProvider: tourProvider,
    );
    // ======================================================

    return Scaffold(
      key: _scaffoldKey,
      // ======================================================
      // #### KHÔI PHỤC BỘ LỌC: BƯỚC 9 ####
      // Quyết định `appBar` và `body` dựa trên `useDesktopGridRowLayout`
      // ======================================================
      appBar: useDesktopGridRowLayout
          ? commonHeader // <-- Dùng Header CỐ ĐỊNH cho bố cục Row
          : null, // <-- Dùng Header CO GIÃN (Sliver) cho CustomScrollView

      body: useDesktopGridRowLayout
          ? _buildDesktopGridBody(currentTheme, textTheme, tourProvider) // <-- Trả về Row (Body MỚI)
          : _buildDefaultSliverBody(headerDelegate, currentTheme, textTheme, cardTheme, tourProvider), // <-- Trả về CustomScrollView (Body CŨ)

      bottomNavigationBar: showBottomNav
          ? BottomNavigationBar(
        backgroundColor: currentTheme.bottomNavigationBarTheme.backgroundColor ?? currentTheme.colorScheme.surface,
        selectedItemColor: currentTheme.bottomNavigationBarTheme.selectedItemColor ?? currentTheme.colorScheme.primary,
        unselectedItemColor: currentTheme.bottomNavigationBarTheme.unselectedItemColor ?? Colors.grey[600],
        selectedFontSize: 10,
        unselectedFontSize: 9.5,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentMobileTabIndex,
        onTap: (index) => _handleMobileTabTap(index, authProvider.isAdmin),
        items: _buildBottomNavItems(authProvider.isAdmin),
      )
          : null,
    );
  }
// ======================================================
// #### KẾT THÚC: HÀM BUILD() CHÍNH ĐÃ SỬA ĐỔI ####
// ======================================================

  // ======================================================
  // #### KHÔI PHỤC BỘ LỌC: BƯỚC 10 ####
  // Hàm build Body cho bố cục CustomScrollView (Hành vi cũ)
  // ======================================================
  Widget _buildDefaultSliverBody(AppHeaderSliverDelegate headerDelegate, ThemeData currentTheme, TextTheme textTheme, CardThemeData cardTheme, TourProvider tourProvider) {
    return CustomScrollView(
      controller: _scrollController, // Gắn controller chính ở đây
      slivers: [
        // 1. Header co giãn
        SliverPersistentHeader(
          delegate: headerDelegate,
          pinned: true, // Giữ header thu nhỏ ở trên cùng
        ),

        // 2. Nội dung (list các sliver)
        ..._buildCurrentSlivers(currentTheme, textTheme, cardTheme, tourProvider),
      ],
    );
  }

  // ======================================================
  // #### KHÔI PHỤC BỘ LỌC: BƯỚC 11 ####
  // Hàm build Body cho bố cục Row Desktop (Hành vi MỚI, copy từ product_list_screen)
  // ======================================================
  Widget _buildDesktopGridBody(ThemeData theme, TextTheme textTheme, TourProvider tourProvider) {
    // Tái sử dụng logic từ _buildProductGridView của product_list_screen
    // nhưng dùng _scrollController của LandingScreen
    final tours = tourProvider.tours;
    const double filterPanelWidth = 280.0;

    Widget gridViewWidget;

    if (tourProvider.isLoading && tours.isEmpty) {
      gridViewWidget = const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator()));
    } else if (tours.isEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore) {
      gridViewWidget = Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Text("Không tìm thấy tour.", style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[500]), textAlign: TextAlign.center),
        ),
      );
    } else {
      double screenWidth = MediaQuery.of(context).size.width;
      double availableWidthForGrid = math.min(screenWidth, _maxContentWidth) - filterPanelWidth - (_headerPaddingHorizontal * 2) - 20;

      int crossAxisCount = 2; // Giá trị an toàn
      if (availableWidthForGrid > 900) crossAxisCount = 4;
      else if (availableWidthForGrid > 600) crossAxisCount = 3;
      else crossAxisCount = 2;

      double cardSpacing = 10.0;
      double cardWidth = (availableWidthForGrid - (crossAxisCount - 1) * cardSpacing) / crossAxisCount;
      double imageHeight = cardWidth / PRODUCT_IMAGE_ASPECT_RATIO;
      double totalCardHeight = imageHeight + TOUR_CARD_TEXT_SECTION_HEIGHT_ESTIMATE;
      double childAspectRatio = (cardWidth / totalCardHeight).clamp(0.6, 0.9);

      gridViewWidget = GridView.builder(
        controller: _scrollController, // <-- Dùng controller của LandingScreen
        padding: const EdgeInsets.all(10.0),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: cardSpacing,
          mainAxisSpacing: cardSpacing,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: tours.length + (tourProvider.isLoadingMore ? 1 : 0),
        itemBuilder: (BuildContext context, int index) {
          if (index == tours.length && tourProvider.isLoadingMore) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2.0));
          }
          if (index >= tours.length) return const SizedBox.shrink();
          return TourCard(tour: tours[index]); // Dùng TourCard widget
        },
      );
    }

    // Đây là cấu trúc Row giống hệt product_list_screen
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Panel lọc
        Container(
          width: filterPanelWidth,
          padding: const EdgeInsets.all(12.0),
          margin: const EdgeInsets.only(top: 10, left:10, bottom:10),
          decoration: BoxDecoration(
            color: theme.cardTheme.color?.withOpacity(0.6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
          ),
          child: _buildFilterAndSortPanel(theme, tourProvider), // Hàm này đã có
        ),
        // 2. Nội dung
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                    top: 16.0,
                    bottom: 8.0,
                    left: 16.0, // Padding cố định cho web
                    right: _headerPaddingHorizontal + 6
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(_currentGridTitleForDisplay ?? "Tours", style: textTheme.headlineSmall?.copyWith(fontSize: 18), overflow: TextOverflow.ellipsis)),
                    // Không hiển thị nút lọc mobile ở đây (vì đây là layout desktop)
                  ],
                ),
              ),
              Expanded(
                child: gridViewWidget, // GridView đã tạo
              ),
              if (!tourProvider.hasMoreTours && tourProvider.tours.isNotEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: Text("Đã hiển thị tất cả tour.", style: TextStyle(color: Colors.grey))),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ======================================================
// #### BẮT ĐẦU: WIDGET PHỤ TRỢ CHO LOGO MẠNG XÃ HỘI ####
// (Sao chép từ _LogoItem trong web_footer.dart)
// ======================================================
class _SocialLogoItem extends StatelessWidget {
  final String label;
  final String? imagePath;
  final IconData? icon;

  const _SocialLogoItem({
    required this.label,
    this.imagePath,
    this.icon,
  }) : assert(imagePath != null || icon != null,
  'Cần cung cấp imagePath hoặc icon');

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: imagePath != null
            ? Image.asset(
          imagePath!,
          semanticLabel: label,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.error_outline,
            color: Colors.grey[600],
            semanticLabel: label,
          ),
        )
            : Icon(
          icon,
          color: Colors.grey[600],
          semanticLabel: label,
        ),
      ),
    );
  }
}
// ======================================================
// #### KẾT THÚC: WIDGET PHỤ TRỢ ####
// ======================================================