// lib/features/admin/providers/admin_booking_provider.dart

import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_booking.dart';

class AdminBookingProvider with ChangeNotifier {
  final AppwriteService _appwriteService;

  List<AppwriteBooking> _bookings = [];
  bool _isLoading = false; // Dùng cho tải trang
  bool _isInitialLoading = false; // Dùng cho lần tải đầu tiên
  String? _error;
  int _totalBookings = 0;
  final int _limit = 25; // Số lượng booking trên mỗi trang
  int _currentPage = 0; // Trang hiện tại (0-indexed)
  String _currentSearchQuery = '';

  // Getters cho trạng thái danh sách
  List<AppwriteBooking> get bookings => _bookings;
  bool get isLoading => _isLoading; // Trạng thái tải trang
  bool get isInitialLoading => _isInitialLoading; // Trạng thái tải lần đầu
  String? get error => _error;
  int get totalBookings => _totalBookings;
  int get bookingsPerPage => _limit; // Cho UI Paginator
  int get currentPage => _currentPage; // Cho UI Paginator
  bool get hasMore => _bookings.length < _totalBookings; // Vẫn hữu ích
  int get bookingsFetchedCount => _bookings.length;

  // Getters cho trạng thái chi tiết
  AppwriteBooking? _currentBookingDetail;
  bool _isLoadingDetail = false;
  AppwriteBooking? get currentBookingDetail => _currentBookingDetail;
  bool get isLoadingDetail => _isLoadingDetail;

  AdminBookingProvider({required AppwriteService appwriteService})
      : _appwriteService = appwriteService;

  // *** HÀM FETCHBOOKINGS: Logic Phân trang & Tìm kiếm (Giữ nguyên từ code của bạn) ***
  Future<void> fetchBookings({
    int page = 0, // Nhận tham số 'page' từ Paginator
    String? statusFilter,
    String? startDate,
    String? endDate,
    bool isSearch = false, // Cờ để biết có phải là tìm kiếm mới không
  }) async {
    _currentPage = page; // Cập nhật trang hiện tại

    // Xử lý tìm kiếm mới (luôn reset về trang 0)
    if (isSearch) {
      _currentPage = 0;
    }

    _isLoading = true;
    _error = null;

    // Chỉ hiển thị loading ban đầu khi ở trang 0
    if (_currentPage == 0) {
      _isInitialLoading = true;
    }
    notifyListeners();

    try {
      final aw_models.DocumentList documentList =
      await _appwriteService.adminListBookingsDirect(
        limit: _limit,
        offset: _currentPage * _limit, // Tính offset từ trang
        search: _currentSearchQuery.isEmpty ? null : _currentSearchQuery,
        status: statusFilter,
        startDate: startDate,
        endDate: endDate,
        orderField: '\$createdAt',
        orderType: 'DESC',
      );

      // THAY THẾ danh sách (Logic phân trang dạng thay trang)
      _bookings = documentList.documents
          .map((doc) => AppwriteBooking.fromAppwrite(doc))
          .toList();

      _totalBookings = documentList.total;
      _error = null; // Xóa lỗi cũ nếu thành công
    } catch (e) {
      developer.log('Error fetching bookings (admin): $e',
          name: "AdminBookingProvider");
      _error = e.toString();
      _bookings = []; // Xóa danh sách nếu có lỗi
      _totalBookings = 0;
    } finally {
      _isLoading = false;
      _isInitialLoading = false;
      notifyListeners();
    }
  }

  // SỬA: Hàm tìm kiếm
  void setSearchQueryAndFetch(String query) {
    _currentSearchQuery = query;
    notifyListeners();
    // Gọi lại fetchBookings với page = 0 và cờ isSearch
    fetchBookings(page: 0, isSearch: true);
  }

  // --- CÁC HÀM KHÁC ---

  Future<void> adminGetBookingDetail(String bookingId) async {
    _isLoadingDetail = true;
    _currentBookingDetail = null;
    _error = null;
    notifyListeners();
    try {
      // Dùng hàm getSpecificBookingDetails (alias cho getBookingDetails)
      _currentBookingDetail =
      await _appwriteService.getSpecificBookingDetails(bookingId);
      _error = null;
    } catch (e) {
      _error = e.toString();
      developer.log("Error fetching booking detail (admin): $e",
          name: "AdminBookingProvider");
    }
    _isLoadingDetail = false;
    notifyListeners();
  }

  // =================================================================
  // #### HÀM ĐÃ SỬA ĐỔI ĐỂ TRỪ SLOT ####
  // =================================================================
  Future<bool> adminUpdateBookingStatus({
    required String bookingId,
    required String newStatus,
  }) async {
    bool success = false;
    _error = null; // Xóa lỗi cũ

    // 1. Tìm booking object từ state hiện tại
    AppwriteBooking? booking;
    if (_currentBookingDetail?.id == bookingId) {
      booking = _currentBookingDetail;
    } else {
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        booking = _bookings[index];
      }
    }

    // 2. Nếu không tìm thấy, fetch nó (Quan trọng: Cần thông tin cũ để so sánh)
    if (booking == null) {
      developer.log("Booking $bookingId not in local state, fetching...", name: "AdminBookingProvider");
      _isLoadingDetail = true; // Dùng cờ loading của detail
      notifyListeners();
      try {
        // Dùng hàm getSpecificBookingDetails (alias của getBookingDetails)
        booking = await _appwriteService.getSpecificBookingDetails(bookingId);
        if (booking == null) {
          throw Exception("Booking $bookingId not found.");
        }
      } catch (e) {
        _error = "Failed to fetch booking details before update: $e";
        _isLoadingDetail = false;
        notifyListeners();
        return false; // Thất bại vì không lấy được booking
      } finally {
        _isLoadingDetail = false;
        // Sẽ notify ở cuối hàm chính
      }
    }

    // --- Tại đây, chúng ta chắc chắn có 'booking' object ---

    // 3. Lấy trạng thái cũ và mới (chuẩn hóa)
    final String oldStatus = booking.status;
    final String lowerOldStatus = oldStatus.toLowerCase().trim();
    final String lowerNewStatus = newStatus.toLowerCase().trim();

    // 3a. Kiểm tra nếu trạng thái không đổi
    if (lowerOldStatus == lowerNewStatus) {
      _error = "Booking đã ở trạng thái '$newStatus'.";
      notifyListeners();
      return false;
    }

    // 4. Kiểm tra điều kiện trừ slot
    // CHỈ trừ khi chuyển TỪ 'đã xác nhận' -> TỚI 'đã thanh toán'
    // (Thêm cả 'confirmed' và 'paid' để phòng trường hợp dùng tiếng Anh)
    bool shouldUpdateSlots =
        (lowerOldStatus == 'đã xác nhận' || lowerOldStatus == 'confirmed') &&
            (lowerNewStatus == 'đã thanh toán' || lowerNewStatus == 'paid');

    try {
      developer.log("Admin: Updating status to '$newStatus' for $bookingId.", name: "AdminBookingProvider");

      // 5. Gọi API update status (luôn luôn thực hiện)
      await _appwriteService.updateBooking(bookingId, {'status': newStatus});
      success = true;

      // 6. (IF CONDITION MET) Gọi API để trừ slot
      if (shouldUpdateSlots) {
        developer.log(
            "CONDITION MET: ($oldStatus -> $newStatus). Triggering slot update for Tour ${booking.tourId}, Date: ${booking.bookingDate}",
            name: "AdminBookingProvider.SlotUpdate"
        );
        try {
          // Lấy thông tin từ booking object đã fetch
          await _appwriteService.updateTourAvailability(
            tourId: booking.tourId,
            bookingDate: booking.bookingDate, // format YYYY-MM-DD
            peopleToBook: booking.numberOfPeople,
          );
          developer.log(
              "Slot update successful for Tour ${booking.tourId}.",
              name: "AdminBookingProvider.SlotUpdate"
          );
        } catch (slotError) {
          // Lỗi nghiêm trọng: Status đã update nhưng slot chưa update.
          developer.log(
              "CRITICAL: Status updated to '$newStatus' but FAILED to update slots for Tour ${booking.tourId}. Error: $slotError",
              name: "AdminBookingProvider.SlotUpdate.Error"
          );
          // Gán lỗi này để admin thấy
          _error = "Cập nhật trạng thái thành công, nhưng GẶP LỖI khi trừ slot: $slotError";
        }
      } else {
        developer.log(
            "CONDITION NOT MET: ($oldStatus -> $newStatus). Skipping slot update.",
            name: "AdminBookingProvider.SlotUpdate"
        );
      }

      // 7. Cập nhật UI (Optimistic Update)
      if (_currentBookingDetail?.id == bookingId) {
        _currentBookingDetail!.status = newStatus;
      }
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        _bookings[index].status = newStatus;
      }

      // Chỉ xóa lỗi chung nếu không có lỗi trừ slot
      if(_error == null) _error = null;

    } catch (e) {
      developer.log("Error updating status: $e", name: "AdminBookingProvider");
      _error = e.toString();
      success = false;
    }
    notifyListeners();
    return success;
  }
}