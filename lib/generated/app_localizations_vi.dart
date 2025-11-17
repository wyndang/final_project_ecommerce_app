// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get popularCategories => 'Danh Mục Phổ Biến';

  @override
  String get searchProductsHint => 'Tìm kiếm sản phẩm...';

  @override
  String get management => 'Quản lý';

  @override
  String get login => 'Đăng Nhập';

  @override
  String get register => 'Đăng Ký';

  @override
  String get myOrders => 'Đơn Hàng Của Tôi';

  @override
  String get pending => 'Chờ xử lý';

  @override
  String get processing => 'Đang xử lý';

  @override
  String get shipped => 'Đã giao hàng';

  @override
  String get rating => 'Đánh giá';

  @override
  String get productListTitle => 'Sản phẩm';

  @override
  String resultsFor(String query) {
    return 'Kết quả cho: \'$query\'';
  }

  @override
  String get noProductsFound => 'Không tìm thấy sản phẩm nào.';

  @override
  String get filterAndSort => 'Lọc & Sắp xếp';

  @override
  String get addressBook => 'Sổ Địa Chỉ';

  @override
  String get addNewAddress => 'Thêm Địa Chỉ Mới';

  @override
  String get confirmDeletion => 'Xác Nhận Xóa';

  @override
  String deleteAddressConfirmation(String recipient, String address) {
    return 'Bạn có chắc muốn xóa địa chỉ \"$recipient - $address\" không?';
  }

  @override
  String get cancel => 'Hủy';

  @override
  String get delete => 'Xóa';

  @override
  String get setAsDefault => 'Đặt làm mặc định';

  @override
  String get shippingAddress => 'Địa Chỉ Giao Hàng';

  @override
  String get manage => 'Quản lý';

  @override
  String get noDefaultAddress => 'Chưa có địa chỉ mặc định. Quản lý ngay!';

  @override
  String get viewAllOrders => 'Xem tất cả đơn hàng';

  @override
  String get accountSecurity => 'Bảo Mật Tài Khoản';

  @override
  String get logOut => 'Đăng Xuất';

  @override
  String get yourCart => 'Giỏ Hàng Của Bạn';

  @override
  String get orderSummary => 'Tóm Tắt Đơn Hàng';

  @override
  String proceedToCheckout(int itemCount) {
    return 'Tiến Hành Thanh Toán ($itemCount)';
  }

  @override
  String get editAddress => 'Chỉnh Sửa Địa Chỉ';

  @override
  String get addANewAddress => 'Thêm Địa Chỉ Mới';

  @override
  String get orderDetails => 'Chi Tiết Đơn Hàng';

  @override
  String orderNumber(String orderId) {
    return 'Đơn hàng #$orderId';
  }

  @override
  String get review => 'Đánh giá';

  @override
  String get appTitle => 'Du Lịch Bụi';

  @override
  String get home => 'Trang Chủ';

  @override
  String get products => 'Sản Phẩm';

  @override
  String get tours => 'Tours';

  @override
  String get blog => 'Blog';

  @override
  String get logout => 'Đăng Xuất';

  @override
  String get adminPanel => 'Trang Admin';

  @override
  String get myProfile => 'Hồ Sơ Của Tôi';

  @override
  String get cart => 'Giỏ Hàng';

  @override
  String get heroTitle => 'Khám Phá Thế Giới';

  @override
  String get heroSubtitle => 'Tìm kiếm tour du lịch, sản phẩm và hơn thế nữa';

  @override
  String get featuredTours => 'Tours Nổi Bật';

  @override
  String get ourProducts => 'Sản Phẩm Của Chúng Tôi';

  @override
  String get recentBlogPosts => 'Bài Viết Mới Nhất';

  @override
  String get viewAll => 'Xem Tất Cả';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mật khẩu';

  @override
  String get forgotPassword => 'Quên mật khẩu?';

  @override
  String get loginSuccess => 'Đăng nhập thành công!';

  @override
  String loginFailed(Object error) {
    return 'Đăng nhập thất bại: $error';
  }

  @override
  String get name => 'Họ và Tên';

  @override
  String get confirmPassword => 'Xác nhận mật khẩu';

  @override
  String get passwordsDoNotMatch => 'Mật khẩu không khớp';

  @override
  String get registrationSuccess => 'Đăng ký thành công!';

  @override
  String registrationFailed(Object error) {
    return 'Đăng ký thất bại: $error';
  }

  @override
  String get productDetails => 'Chi Tiết Sản Phẩm';

  @override
  String get addToCart => 'Thêm vào giỏ';

  @override
  String get tourDetails => 'Chi Tiết Tour';

  @override
  String get bookNow => 'Đặt Ngay';

  @override
  String get reviews => 'Đánh Giá';

  @override
  String get shoppingCart => 'Giỏ Hàng';

  @override
  String get checkout => 'Thanh Toán';

  @override
  String get total => 'Tổng Cộng';

  @override
  String get emptyCart => 'Giỏ hàng của bạn đang trống.';

  @override
  String get continueShopping => 'Tiếp tục mua sắm';

  @override
  String get orderHistory => 'Lịch Sử Đơn Hàng';

  @override
  String get orderDate => 'Ngày Đặt';

  @override
  String get status => 'Trạng Thái';

  @override
  String get price => 'Giá';

  @override
  String get quantity => 'Số lượng';

  @override
  String get supportChat => 'Hỗ Trợ Trực Tuyến';

  @override
  String get typeYourMessage => 'Nhập tin nhắn của bạn...';

  @override
  String get profile => 'Hồ Sơ';

  @override
  String get updateProfile => 'Cập Nhật Hồ Sơ';

  @override
  String get addresses => 'Địa Chỉ';

  @override
  String get save => 'Lưu';

  @override
  String get street => 'Đường';

  @override
  String get city => 'Thành Phố';

  @override
  String get state => 'Tỉnh/Bang';

  @override
  String get zipCode => 'Mã ZIP';

  @override
  String get country => 'Quốc Gia';

  @override
  String get phoneNumber => 'Số Điện Thoại';

  @override
  String get adminDashboard => 'Bảng Điều Khiển Admin';

  @override
  String get userManagement => 'Quản Lý Người Dùng';

  @override
  String get productManagement => 'Quản Lý Sản Phẩm';

  @override
  String get tourManagement => 'Quản Lý Tour';

  @override
  String get orderManagement => 'Quản Lý Đơn Hàng';

  @override
  String get bookingManagement => 'Quản Lý Đặt Chỗ';

  @override
  String get couponManagement => 'Quản Lý Mã Giảm Giá';

  @override
  String get adminSupport => 'Hỗ Trợ (Admin)';

  @override
  String get simpleDashboard => 'Bảng Điều Khiển Đơn Giản';

  @override
  String get advancedDashboard => 'Bảng Điều Khiển Nâng Cao';

  @override
  String get users => 'Người Dùng';

  @override
  String get orders => 'Đơn Hàng';

  @override
  String get bookings => 'Đặt Chỗ';

  @override
  String get totalRevenue => 'Tổng Doanh Thu';

  @override
  String get recentOrders => 'Đơn Hàng Gần Đây';

  @override
  String get customer => 'Khách Hàng';

  @override
  String get revenue => 'Doanh Thu';

  @override
  String get salesOverTime => 'Doanh Số Theo Thời Gian';

  @override
  String get customerDemographics => 'Nhân Khẩu Học Khách Hàng';

  @override
  String get topProducts => 'Sản Phẩm Hàng Đầu';

  @override
  String get allUsers => 'Tất Cả Người Dùng';

  @override
  String get actions => 'Hành Động';

  @override
  String get edit => 'Sửa';

  @override
  String get makeAdmin => 'Đặt làm Admin';

  @override
  String get removeAdmin => 'Xóa quyền Admin';

  @override
  String get allProducts => 'Tất Cả Sản Phẩm';

  @override
  String get addNewProduct => 'Thêm Sản Phẩm Mới';

  @override
  String get productName => 'Tên Sản Phẩm';

  @override
  String get description => 'Mô Tả';

  @override
  String get imageUrl => 'URL Hình Ảnh';

  @override
  String get category => 'Danh Mục';

  @override
  String get allTours => 'Tất Cả Tours';

  @override
  String get addNewTour => 'Thêm Tour Mới';

  @override
  String get tourName => 'Tên Tour';

  @override
  String get location => 'Địa Điểm';

  @override
  String get duration => 'Thời Gian';

  @override
  String get allOrders => 'Tất Cả Đơn Hàng';

  @override
  String get orderID => 'Mã Đơn Hàng';

  @override
  String get allBookings => 'Tất Cả Đặt Chỗ';

  @override
  String get bookingID => 'Mã Đặt Chỗ';

  @override
  String get tour => 'Tour';

  @override
  String get bookingDate => 'Ngày Đặt';

  @override
  String get allCoupons => 'Tất Cả Mã Giảm Giá';

  @override
  String get addNewCoupon => 'Thêm Mã Giảm Giá Mới';

  @override
  String get code => 'Mã';

  @override
  String get discount => 'Giảm Giá';

  @override
  String get expiresAt => 'Ngày Hết Hạn';

  @override
  String get viewDetails => 'Xem Chi Tiết';

  @override
  String get updateStatus => 'Cập Nhật Trạng Thái';

  @override
  String get delivered => 'Đã nhận hàng';

  @override
  String get cancelled => 'Đã hủy';

  @override
  String get confirmed => 'Đã xác nhận';

  @override
  String get completed => 'Đã hoàn thành';

  @override
  String get applyCoupon => 'Áp Dụng Mã';

  @override
  String get couponApplied => 'Đã áp dụng mã giảm giá!';

  @override
  String get invalidCoupon => 'Mã giảm giá không hợp lệ hoặc đã hết hạn.';

  @override
  String get placeOrder => 'Đặt Hàng';

  @override
  String get orderSuccess => 'Đặt hàng thành công!';

  @override
  String get orderFailed => 'Đặt hàng thất bại. Vui lòng thử lại.';

  @override
  String get thankYouForYourOrder => 'Cảm ơn bạn đã đặt hàng!';

  @override
  String get yourOrderNumberIs => 'Mã đơn hàng của bạn là';

  @override
  String get backToHome => 'Về Trang Chủ';

  @override
  String get profileUpdatedSuccess => 'Cập nhật hồ sơ thành công!';

  @override
  String get profileUpdatedFailed => 'Cập nhật hồ sơ thất bại.';

  @override
  String get passwordResetEmailSent => 'Email đặt lại mật khẩu đã được gửi.';

  @override
  String get passwordResetFailed => 'Gửi email thất bại.';

  @override
  String get resetPassword => 'Đặt Lại Mật Khẩu';

  @override
  String get sendResetLink => 'Gửi Link Đặt Lại';

  @override
  String get search => 'Tìm kiếm...';

  @override
  String get noResultsFound => 'Không tìm thấy kết quả.';

  @override
  String get featuredImage => 'Hình ảnh nổi bật';

  @override
  String get selectDate => 'Chọn ngày';

  @override
  String get availableDates => 'Ngày có sẵn';

  @override
  String get numberOfPeople => 'Số người';

  @override
  String get readMore => 'Đọc thêm';

  @override
  String get submitReview => 'Gửi Đánh Giá';

  @override
  String get yourRating => 'Đánh giá của bạn';

  @override
  String get yourReview => 'Bài đánh giá của bạn';

  @override
  String get reviewSubmitted => 'Gửi đánh giá thành công!';

  @override
  String get reviewFailed => 'Gửi đánh giá thất bại.';

  @override
  String get bookFlight => 'Đặt Vé Máy Bay';

  @override
  String get bookHotel => 'Đặt Khách Sạn';

  @override
  String get flightBooking => 'Tìm Kiếm Chuyến Bay';

  @override
  String get hotelBooking => 'Tìm Kiếm Khách Sạn';

  @override
  String get searchFlights => 'Tìm Chuyến Bay';

  @override
  String get searchHotels => 'Tìm Khách Sạn';

  @override
  String get flightResults => 'Kết Quả Chuyến Bay';

  @override
  String get hotelResults => 'Kết Quả Khách Sạn';

  @override
  String get from => 'Điểm đi';

  @override
  String get to => 'Điểm đến';

  @override
  String get departureDate => 'Ngày đi';

  @override
  String get returnDate => 'Ngày về (Không bắt buộc)';

  @override
  String get passengers => 'Số hành khách';

  @override
  String get checkInDate => 'Ngày nhận phòng';

  @override
  String get checkOutDate => 'Ngày trả phòng';

  @override
  String get guests => 'Số khách';

  @override
  String get searchLocation => 'Thành phố, địa điểm, hoặc khách sạn';

  @override
  String get bookRoom => 'Đặt Phòng';
}
