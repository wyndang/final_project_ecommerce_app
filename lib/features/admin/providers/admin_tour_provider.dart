// final_project/lib/features/admin/providers/admin_tour_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
// THAY ĐỔI: Dùng AppwriteTour
import 'package:final_project/models/appwrite_tour.dart'; // THAY ĐỔI
import 'package:appwrite/models.dart' as aw_models; // Thêm import cho Document nếu cần
// THÊM: Import cho Category
import 'package:final_project/models/appwrite_category.dart';

class AdminTourProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  // SỬA: Dùng AppwriteTour
  List<AppwriteTour> _tours = [];
  bool _isLoading = false;
  String? _error;
  int _totalTours = 0;
  final int _toursPerPage = 25;

  // THÊM: State cho Pagination và Filtering
  int _currentPage = 0;
  bool _isLoadingMore = false;
  String? _currentSearchQuery;
  String? _currentCategoryIdFilter;

  // THÊM: State cho Categories
  List<AppwriteCategory> _categories = [];
  bool _isLoadingCategories = false;

  List<AppwriteTour> get tours => _tours; // SỬA: AppwriteTour
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalTours => _totalTours;
  int get toursPerPage => _toursPerPage;

  // THÊM: Getters mới theo yêu cầu từ tour_management_screen.dart
  List<AppwriteCategory> get categories => _categories;
  bool get isLoadingCategories => _isLoadingCategories;
  bool get isLoadingTours => _isLoading; // Alias cho isLoading khi load trang đầu
  bool get isLoadingMore => _isLoadingMore;
  String? get productError => _error; // Alias cho error
  int get toursTotalOnServer => _totalTours; // Alias cho totalTours
  bool get hasMoreTours => _tours.length < _totalTours; // Logic kiểm tra còn dữ liệu không

  AdminTourProvider({required AppwriteService appwriteService})
      : _appwriteService = appwriteService;

  Future<void> fetchTours({bool refresh = false, int page = 0, String? searchQuery}) async {
    if (refresh || _tours.isEmpty) {
      _isLoading = true;
      if (refresh) {
        _tours = [];
        _currentPage = 0;
        _currentSearchQuery = searchQuery; // Cập nhật search query khi refresh
      }
      notifyListeners();
    }

    // Nếu không phải refresh và tours đã có dữ liệu, thoát (tránh double fetch)
    if (!refresh && _tours.isNotEmpty) return;

    final int offset = _currentPage * _toursPerPage;

    try {
      // SỬA LỖI 1: Truyền String? (Phụ thuộc vào việc AppwriteService.adminListTours đã được sửa)
      final response = await _appwriteService.adminListTours(
        offset: offset,
        limit: _toursPerPage,
        searchQuery: _currentSearchQuery,
        categoryId: _currentCategoryIdFilter,
      );

      // SỬA LỖI: Lấy trực tiếp List<AppwriteTour> và cast an toàn
      final newTours = (response['tours'] as List<dynamic>)
          .cast<AppwriteTour>(); // SỬA CAST sang AppwriteTour

      if (refresh) {
        _tours = newTours;
      } else {
        _tours.addAll(newTours);
      }

      _totalTours = response['total'] as int;
      _error = null;
    } catch (e) {
      _error = e.toString();
      developer.log("Error fetching tours (admin): $e", name: "AdminTourProvider");
    }
    _isLoading = false;
    notifyListeners();
  }

  // THÊM: fetchMoreTours (Cho infinite scrolling)
  Future<void> fetchMoreTours() async {
    if (_isLoading || _isLoadingMore || !hasMoreTours) return;

    _isLoadingMore = true;
    _currentPage++;
    notifyListeners();

    try {
      final offset = _currentPage * _toursPerPage;
      // SỬA LỖI 2: Truyền String?
      final response = await _appwriteService.adminListTours(
        offset: offset,
        limit: _toursPerPage,
        searchQuery: _currentSearchQuery,
        categoryId: _currentCategoryIdFilter,
      );

      final newTours = (response['tours'] as List<dynamic>).cast<AppwriteTour>(); // SỬA CAST sang AppwriteTour
      _tours.addAll(newTours);
      _totalTours = response['total'] as int;
      _error = null;
    } catch (e) {
      _error = e.toString();
      developer.log("Error fetching more tours (admin): $e", name: "AdminTourProvider");
      _currentPage--; // Quay lại trang cũ nếu lỗi
    }
    _isLoadingMore = false;
    notifyListeners();
  }

  // THÊM: fetchCategories (Cho filter dropdown)
  Future<void> fetchCategories() async {
    if (_categories.isNotEmpty && !_isLoadingCategories) return;
    _isLoadingCategories = true;
    notifyListeners();

    try {
      // Giả định AppwriteService có phương thức adminListCategories hoặc dùng getCategories()
      // SỬA TẠM: Dùng getCategories có sẵn trong AppwriteService.dart
      final rawCategories = await _appwriteService.getCategories();
      _categories = rawCategories;

      _error = null;
    } catch (e) {
      _error = e.toString();
      developer.log("Error fetching categories (admin): $e", name: "AdminTourProvider");
    }
    _isLoadingCategories = false;
    notifyListeners();
  }

  // THÊM: updateAndFetch (Dùng cho search/filter)
  Future<void> updateAndFetch({String? searchQuery, String? categoryId}) async {
    _currentSearchQuery = searchQuery;
    _currentCategoryIdFilter = categoryId;
    await fetchTours(refresh: true);
  }

  // THÊM: getProductImageViewUrl (Dùng cho hiển thị ảnh)
  // SỬA LỖI 3: Chấp nhận String? và xử lý null/empty
  String getProductImageViewUrl(String? fileId) {
    if (fileId == null || fileId.isEmpty) {
      return ''; // FIX: Trả về chuỗi rỗng nếu ID là null hoặc rỗng
    }
    return _appwriteService.getProductImageViewUrl(fileId);
  }

  Future<bool> adminCreateTour(Map<String, dynamic> tourData) async {
    try {
      // SỬA: Dùng alias adminCreateTour
      final doc = await _appwriteService.adminCreateTour(tourData);

      // Nếu thành công và trả về Document, ta có thể tạo AppwriteTour và thêm vào danh sách
      if (doc != null) {
        // Có thể cần fetch lại toàn bộ hoặc chỉ thêm vào local list
        fetchTours(refresh: true);
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> adminUpdateTour(String tourDocumentId, Map<String, dynamic> tourUpdateData) async {
    try {
      // SỬA: Dùng alias adminUpdateTour
      await _appwriteService.adminUpdateTour(tourDocumentId, tourUpdateData);

      // Tải lại danh sách (nên là tải lại chi tiết 1 tour nếu cần, nhưng refresh là cách an toàn)
      fetchTours(refresh: true);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> adminDeleteTour(String tourDocumentId) async {
    try {
      // SỬA: Dùng alias adminDeleteTour
      await _appwriteService.adminDeleteTour(tourDocumentId);
      _tours.removeWhere((tour) => tour.id == tourDocumentId);
      _totalTours--;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}