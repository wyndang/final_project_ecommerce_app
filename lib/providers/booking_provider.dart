// final_project/lib/providers/booking_provider.dart
import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
// ĐÃ SỬA: Sử dụng AppwriteBooking
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:appwrite/models.dart' as aw_models;
// XÓA: Import AppwriteOrder và OrderItem không cần thiết ở đây nữa
// import 'package:final_project/models/appwrite_order.dart';
// import 'package:final_project/models/appwrite_order_item.dart';

// SỬA: Dùng AppwriteBooking
class BookingProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  // SỬA: Dùng AppwriteBooking
  List<AppwriteBooking> _bookings = [];
  AppwriteBooking? _currentBookingDetail;
  // XÓA các biến status history, order items

  bool _isLoadingBookings = false;
  bool _isLoadingMoreBookings = false;
  String? _error;
  int _currentPage = 0;
  final int _bookingsPerPage = 10;
  bool _hasMoreBookings = true;
  int _totalBookings = 0;

  bool _isLoadingBookingDetailPrivate = false;

  // SỬA: Dùng AppwriteBooking
  List<AppwriteBooking> get bookings => [..._bookings];
  AppwriteBooking? get currentBookingDetail => _currentBookingDetail;
  bool get isLoadingBookings => _isLoadingBookings;
  bool get isLoadingMoreBookings => _isLoadingMoreBookings;
  bool get hasMoreBookings => _hasMoreBookings;
  String? get error => _error;
  int get totalBookings => _totalBookings;
  int get bookingsFetchedCount => _bookings.length;

  bool get isLoadingBookingDetail => _isLoadingBookingDetailPrivate;

  BookingProvider({
    required AppwriteService appwriteService,
    required AuthProvider authProvider,
  })  : _appwriteService = appwriteService,
        _authProvider = authProvider {
    _authProvider.addListener(_handleAuthChange);
  }

  void _handleAuthChange() {
    if (!_authProvider.isLoggedIn) {
      _resetBookingState();
    }
  }

  void _resetBookingState() {
    _bookings = [];
    _currentBookingDetail = null;
    _error = null;
    _currentPage = 0;
    _hasMoreBookings = true;
    _isLoadingBookings = false;
    _isLoadingMoreBookings = false;
    _totalBookings = 0;
    _isLoadingBookingDetailPrivate = false;
    notifyListeners();
  }


  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChange);
    super.dispose();
  }

  Future<void> _fetchBookingsInternal({bool refresh = false, String? statusFilter}) async {
    final offset = refresh ? 0 : _currentPage * _bookingsPerPage;

    // Sử dụng hàm getBookingsForUserPaginated từ service (đây là alias cho getOrdersForUserPaginated)
    final aw_models.DocumentList bookingDocuments =
    await _appwriteService.getBookingsForUserPaginated(
      _authProvider.currentUser!.$id,
      _bookingsPerPage,
      offset,
      statusFilter: statusFilter,
    );

    if (refresh) {
      _totalBookings = bookingDocuments.total;
    }

    if (bookingDocuments.documents.isEmpty) {
      if (refresh) _bookings = [];
      _hasMoreBookings = false;
      return;
    }

    // SỬA: Map sang AppwriteBooking (sử dụng AppwriteBooking.fromAppwrite)
    final List<AppwriteBooking> fetchedBookings = bookingDocuments.documents
        .map((doc) => AppwriteBooking.fromAppwrite(doc))
        .toList();

    if (refresh) {
      _bookings = fetchedBookings;
      _currentPage = 0; // Đặt lại trang về 0 khi làm mới
    } else {
      // Chỉ thêm những booking chưa có trong list
      final existingIds = _bookings.map((b) => b.id).toSet();
      fetchedBookings.removeWhere((b) => existingIds.contains(b.id));
      _bookings.addAll(fetchedBookings);
    }

    _currentPage++;
    _hasMoreBookings = _bookings.length < _totalBookings;
  }

  Future<void> fetchUserBookings({bool refresh = false, String? statusFilter}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _bookings = [];
      _error = "User is not logged in.";
      if (refresh) _isLoadingBookings = false;
      notifyListeners();
      return;
    }

    if ((refresh && _isLoadingBookings) || (!refresh && (_isLoadingMoreBookings || !_hasMoreBookings))) {
      return;
    }

    if (refresh) {
      _resetBookingState(); // Đặt lại toàn bộ state khi refresh
      _isLoadingBookings = true;
    } else {
      _isLoadingMoreBookings = true;
    }
    _error = null;
    notifyListeners();

    try {
      await _fetchBookingsInternal(refresh: refresh, statusFilter: statusFilter);
    } catch (e) {
      _error = "Could not load booking history: ${e.toString()}";
      if (refresh) _bookings = [];
      developer.log("BookingProvider fetchUserBookings Error: $e", name: 'BookingProvider.Error');
    } finally {
      if (refresh) {
        _isLoadingBookings = false;
      } else {
        _isLoadingMoreBookings = false;
      }
      notifyListeners();
    }
  }

  Future<void> fetchMoreUserBookings({String? statusFilter}) async {
    if (_isLoadingMoreBookings || !_hasMoreBookings || !_authProvider.isLoggedIn) {
      return;
    }
    // Gọi fetchUserBookings với refresh = false
    await fetchUserBookings(refresh: false, statusFilter: statusFilter);
  }

  // #### HÀM ĐÃ SỬA (Dùng getBookingDetails từ service) ####
  Future<void> fetchBookingDetail(String bookingId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _currentBookingDetail = null;
      _error = "User is not logged in.";
      notifyListeners();
      return;
    }
    _isLoadingBookingDetailPrivate = true;
    _error = null;
    notifyListeners();

    try {
      // Gọi hàm 'getBookingDetails' (hàm này lấy từ collection ORDERS và map sang AppwriteBooking)
      _currentBookingDetail = await _appwriteService.getBookingDetails(bookingId, userId: _authProvider.currentUser!.$id);
    } catch (e) {
      _error = "Could not load booking details: ${e.toString()}";
      _currentBookingDetail = null;
      developer.log("BookingProvider fetchBookingDetail Error for $bookingId: $e", name: 'BookingProvider.Error');
    }
    _isLoadingBookingDetailPrivate = false;
    notifyListeners();
  }
  // #### KẾT THÚC SỬA ####

  void clearBookingDetail() {
    _currentBookingDetail = null;
    notifyListeners();
  }

  Future<bool> cancelBooking(String bookingId, String reason) async {
    // Tải chi tiết booking nếu nó chưa có hoặc không khớp
    if (_currentBookingDetail == null || _currentBookingDetail!.id != bookingId) {
      await fetchBookingDetail(bookingId);
      if (_currentBookingDetail == null) {
        _error = "Invalid booking to cancel.";
        notifyListeners();
        return false;
      }
    }

    // Kiểm tra lại trạng thái sau khi fetch
    if (_currentBookingDetail!.status.toLowerCase() == 'cancelled') {
      _error = "Booking đã được hủy trước đó.";
      notifyListeners();
      return false;
    }

    _isLoadingBookingDetailPrivate = true;
    _error = null;
    notifyListeners();

    try {
      // Dùng alias updateBooking (hàm này trỏ đúng collectionId)
      await _appwriteService.updateBooking(bookingId, {
        'status': 'cancelled',
        'cancellationReason': reason,
      });

      // Tải lại chi tiết booking sau khi hủy
      await fetchBookingDetail(bookingId);

      // Cập nhật lại list booking
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1 && _currentBookingDetail != null) {
        _bookings[index] = _currentBookingDetail!;
      }

      return true;
    } catch (e) {
      _error = "Error cancelling booking: ${e.toString()}";
      developer.log(_error!, name: "BookingProvider.Error");
      return false;
    } finally {
      _isLoadingBookingDetailPrivate = false;
      notifyListeners();
    }
  }

  // TẠO MỚI: Hàm để tạo Booking (thay thế cho `createOrder` từ `cartProvider`)
  // SỬA: Trả về AppwriteBooking
  Future<AppwriteBooking?> createBooking({
    required String status,
    required String tourId,
    required String tourName,
    required double price,
    required int numberOfPeople,
    required String bookingDate, // Phải ở định dạng "YYYY-MM-DD"
    required double totalAmount,
    required int slotsPerDay,
    String? couponCode,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _error = "User is not logged in.";
      notifyListeners();
      return null;
    }

    try {
      // Sử dụng đúng các key như trong model appwrite_booking.dart
      final orderData = {
        'user_id': _authProvider.currentUser!.$id, // snake_case
        'tourId': tourId,
        'tourName': tourName,
        'price': price,
        'numberOfPeople': numberOfPeople,
        'bookingDate': bookingDate,
        'totalAmount': totalAmount,
        'status': status,
        'slotsPerDay': slotsPerDay,
        'couponCode': couponCode,
        'isReviewed': false, // Khởi tạo giá trị
      };

      // Gọi hàm createBooking (alias của createOrder)
      final orderDocument = await _appwriteService.createBooking(
        appwriteUserId: _authProvider.currentUser!.$id,
        customerEmail: _authProvider.currentUser!.email,
        orderData: orderData,
      );

      // =================================================================
      // #### LOGIC TRỪ SLOT ĐÃ ĐƯỢC GỠ BỎ KHỎI ĐÂY ####
      // =================================================================


      // Chuyển Document thành AppwriteBooking
      final newBooking = AppwriteBooking.fromAppwrite(orderDocument);

      _bookings.insert(0, newBooking); // Thêm vào đầu danh sách
      _totalBookings++;
      notifyListeners();
      return newBooking; // Trả về đối tượng AppwriteBooking

    } catch (e) {
      _error = "Failed to create booking: ${e.toString()}";
      developer.log(_error!, name: "BookingProvider.Error");
      return null; // Trả về null khi lỗi
    }
  }

  // === SỬA LỖI: THÊM HÀM NÀY VÀO ===
  /// Tạo booking (cho cả Tour và Product Order) từ một Map đã chuẩn bị
  Future<AppwriteBooking?> createBookingFromMap(Map<String, dynamic> bookingDataPayload) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _error = "User is not logged in.";
      notifyListeners();
      return null;
    }

    try {
      // Đảm bảo user_id và email được thêm vào (và các trường khác)
      final Map<String, dynamic> finalOrderData = {
        ...bookingDataPayload,
        'user_id': _authProvider.currentUser!.$id, // snake_case
        'isReviewed': bookingDataPayload['isReviewed'] ?? false,
        'status': bookingDataPayload['status'] ?? 'pending',
        'isTourBooking': bookingDataPayload['isTourBooking'] ?? false,
      };

      // Gọi hàm createBooking (alias của createOrder)
      final orderDocument = await _appwriteService.createBooking(
        appwriteUserId: _authProvider.currentUser!.$id,
        customerEmail: _authProvider.currentUser!.email,
        orderData: finalOrderData,
      );

      // Chuyển Document thành AppwriteBooking
      final newBooking = AppwriteBooking.fromAppwrite(orderDocument);

      _bookings.insert(0, newBooking); // Thêm vào đầu danh sách
      _totalBookings++;
      notifyListeners();
      return newBooking; // Trả về đối tượng AppwriteBooking

    } catch (e) {
      _error = "Failed to create booking from map: ${e.toString()}";
      developer.log(_error!, name: "BookingProvider.Error");
      return null; // Trả về null khi lỗi
    }
  }
// === KẾT THÚC HÀM MỚI ===
}