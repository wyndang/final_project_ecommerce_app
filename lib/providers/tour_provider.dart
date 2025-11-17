import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:final_project/models/appwrite_review.dart';
// THAY ĐỔI IMPORT:
import 'package:final_project/models/appwrite_tour.dart';
import 'package:intl/intl.dart';

// Helper function (Giữ nguyên)
String _normalizeTextForSearch(String text) {
  String normalizedText = text.toLowerCase();
  normalizedText = normalizedText.replaceAll(RegExp(r'[àáạảãâầấậẩẫăằắặẳẵ]'), 'a');
  normalizedText = normalizedText.replaceAll(RegExp(r'[èéẹẻẽêềếệểễ]'), 'e');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ìíịỉĩ]'), 'i');
  normalizedText = normalizedText.replaceAll(RegExp(r'[òóọỏõôồốộổỗơờớợởỡ]'), 'o');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ùúụủũưừứựửữ]'), 'u');
  normalizedText = normalizedText.replaceAll(RegExp(r'[ỳýỵỷỹ]'), 'y');
  normalizedText = normalizedText.replaceAll(RegExp(r'[đ]'), 'd');
  return normalizedText.trim();
}

// THAY ĐỔI TÊN CLASS:
class TourProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  // THAY ĐỔI TÊN BIẾN:
  List<AppwriteTour> _tours = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 0;
  final int _toursPerPage = 12; // Đổi tên
  bool _hasMoreTours = true; // Đổi tên
  int _totalTours = 0; // Đổi tên

  String? _activeCategoryId;
  String? _activeSearchQuery;
  String? _normalizedSearchQuery;
  String? _activeSectionKey;
  List<String> _selectedBrands = [];
  RangeValues _currentPriceRange = const RangeValues(0, 50000000);
  double _minPossiblePrice = 0;
  double _maxPossiblePrice = 50000000;
  double _selectedRating = 0;
  String _currentSortOrder = 'name_asc';
  String? _selectedLocation; // <-- TÍNH NĂNG MỚI

  // THÊM: State cho Categories
  List<AppwriteCategory> _categories = []; // THÊM

  // THAY ĐỔI GETTER:
  List<AppwriteTour> get tours => [..._tours];
  List<AppwriteCategory> get categories => _categories; // THÊM GETTER
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreTours => _hasMoreTours; // Đổi tên
  String? get error => _error;
  int get totalTours => _totalTours; // Đổi tên
  int get toursFetchedCount => _tours.length; // Đổi tên

  String? get activeCategoryId => _activeCategoryId;
  String? get activeSearchQuery => _activeSearchQuery;
  String? get activeSectionKey => _activeSectionKey;
  String? get activeLocation => _selectedLocation; // <-- TÍNH NĂNG MỚI
  List<String> get selectedBrands => _selectedBrands;
  RangeValues get currentPriceRange => _currentPriceRange;
  double get minPossiblePrice => _minPossiblePrice;
  double get maxPossiblePrice => _maxPossiblePrice;
  double get selectedRating => _selectedRating;
  String get currentSortOrder => _currentSortOrder;

  TourProvider({required AppwriteService appwriteService})
      : _appwriteService = appwriteService;

  void _resetTourStateForNewFilter() { // Đổi tên
    _tours = []; // Đổi tên
    _currentPage = 0;
    _hasMoreTours = true; // Đổi tên
    _totalTours = 0; // Đổi tên
    _error = null;
  }

  // listEquals (Giữ nguyên)
  bool listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // setFilterAndSortParameters (Cập nhật)
  void setFilterAndSortParameters({
    String? categoryId,
    String? searchQuery,
    String? sectionKey,
    String? location, // <-- TÍNH NĂNG MỚI
    List<String>? brands,
    RangeValues? priceRange,
    double? rating,
    String? sortOrder,
    bool initialLoad = false,
    bool clearCategory = false,
    bool clearSearch = false,
    bool clearSection = false,
    bool clearLocation = false, // <-- TÍNH NĂNG MỚI
  }) {
    developer.log(
        "setFilterAndSortParameters called with: cat=$categoryId, search=$searchQuery, section=$sectionKey, location=$location, brands=$brands, price=$priceRange, rating=$rating, sort=$sortOrder, initial=$initialLoad",
        name: "TourProvider.SetParams"); // Đổi tên log

    bool mainFiltersActuallyChanged =
        (categoryId != null && _activeCategoryId != categoryId) || (clearCategory && _activeCategoryId != null) ||
            (searchQuery != null && _activeSearchQuery != searchQuery) || (clearSearch && _activeSearchQuery != null) ||
            (sectionKey != null && _activeSectionKey != sectionKey) || (clearSection && _activeSectionKey != null) ||
            (location != null && _selectedLocation != location) || // <-- TÍNH NĂNG MỚI
            (clearLocation && _selectedLocation != null) || // <-- TÍNH NĂNG MỚI
            (brands != null && !listEquals(_selectedBrands, brands)) ||
            (priceRange != null && _currentPriceRange != priceRange) ||
            (rating != null && _selectedRating != rating);

    bool sortOrderActuallyChanged = (sortOrder != null && _currentSortOrder != sortOrder);

    if (searchQuery != null || clearSearch) {
      _activeSearchQuery = clearSearch ? null : searchQuery;
      _normalizedSearchQuery = (clearSearch || searchQuery == null || searchQuery.isEmpty) ? null : _normalizeTextForSearch(searchQuery);
      if (_activeSearchQuery != null && !clearSearch) {
        _activeCategoryId = null; _activeSectionKey = null;
        // === ĐÃ SỬA: Xóa _selectedLocation = null; ===
      }
    }
    if (categoryId != null || clearCategory) {
      _activeCategoryId = clearCategory ? null : categoryId;
      if (_activeCategoryId != null && !clearCategory) {
        _activeSearchQuery = null; _normalizedSearchQuery = null; _activeSectionKey = null;
        // === ĐÃ SỬA: Xóa _selectedLocation = null; ===
      }
    }
    if (sectionKey != null || clearSection) {
      _activeSectionKey = clearSection ? null : sectionKey;
      if (_activeSectionKey != null && !clearSection) {
        _activeSearchQuery = null; _normalizedSearchQuery = null; _activeCategoryId = null;
        // === ĐÃ SỬA: Xóa _selectedLocation = null; ===
      }
    }

    // <-- TÍNH NĂNG MỚI: Thêm khối logic cho location
    if (location != null || clearLocation) {
      _selectedLocation = clearLocation ? null : location;
      if (_selectedLocation != null && !clearLocation) {
        // Tạm thời không clear các filter khác khi chọn location
        // _activeSearchQuery = null; _normalizedSearchQuery = null; _activeCategoryId = null; _activeSectionKey = null;
      }
    }
    // <-- Kết thúc khối mới

    if (brands != null) _selectedBrands = List.from(brands);
    if (priceRange != null) _currentPriceRange = priceRange;
    if (rating != null) _selectedRating = rating;
    if (sortOrder != null) _currentSortOrder = sortOrder;

    developer.log(
        "Filters changed: main=$mainFiltersActuallyChanged, sort=$sortOrderActuallyChanged, initialLoad=$initialLoad",
        name: "TourProvider.SetParams.ChangeDetection"); // Đổi tên log

    if (mainFiltersActuallyChanged || (sortOrderActuallyChanged && !initialLoad) || (initialLoad && _tours.isEmpty)) { // Đổi tên
      developer.log("Triggering fetchTours due to filter/sort change or initial load.", name: "TourProvider.SetParams"); // Đổi tên
      _resetTourStateForNewFilter(); // Đổi tên
      fetchTours(refresh: true); // Đổi tên
    } else {
      if(mainFiltersActuallyChanged || sortOrderActuallyChanged) {
        notifyListeners();
      }
    }
  }

  // updatePriceRangeBounds (Giữ nguyên)
  void updatePriceRangeBounds(double min, double max) {
    bool changed = false;
    if (_minPossiblePrice != min) {
      _minPossiblePrice = min;
      changed = true;
    }
    if (_maxPossiblePrice != max) {
      _maxPossiblePrice = max;
      changed = true;
    }
    bool currentRangeIsDefaultOrInvalid =
        (_currentPriceRange.start == 0 && _currentPriceRange.end == 50000000) ||
            _currentPriceRange.start < _minPossiblePrice ||
            _currentPriceRange.end > _maxPossiblePrice ||
            _currentPriceRange.start > _currentPriceRange.end;
    if (changed || currentRangeIsDefaultOrInvalid) {
      _currentPriceRange = RangeValues(_minPossiblePrice, _maxPossiblePrice);
      notifyListeners();
    } else if (changed) {
      notifyListeners();
    }
  }

  // THAY ĐỔI HÀM NÀY:
  Future<void> fetchTours({bool refresh = false}) async { // Đổi tên
    if (refresh) {
      if (_isLoading && !refresh) {
        developer.log("FetchTours: Already refreshing. Aborting.", name: "TourProvider.Fetch"); // Đổi tên
        return;
      }
      _isLoading = true;
    } else {
      if (_isLoading || _isLoadingMore || !_hasMoreTours) { // Đổi tên
        developer.log("FetchTours: Loading, loading more, or no more products. Aborting. isLoading: $_isLoading, isLoadingMore: $_isLoadingMore, hasMore: $_hasMoreTours", name: "TourProvider.Fetch"); // Đổi tên
        return;
      }
      _isLoadingMore = true;
    }
    _error = null;
    notifyListeners();

    try {
      List<String> queries = [];

      // 1. Bộ lọc chính (Giữ nguyên logic)
      if (_normalizedSearchQuery != null && _normalizedSearchQuery!.isNotEmpty) {
        queries.add(aw.Query.search('name', _normalizedSearchQuery!));
        developer.log("Applying search query on 'name': $_normalizedSearchQuery", name: "TourProvider.Fetch.QueryLogic");
      } else if (_activeCategoryId != null && _activeCategoryId != 'cat0' && _activeCategoryId!.isNotEmpty) {
        queries.add(aw.Query.equal('categoryId', _activeCategoryId!)); // SỬA LỖI: Dùng 'categoryId'
        developer.log("Applying category filter: $_activeCategoryId", name: "TourProvider.Fetch.QueryLogic");
      } else if (_activeSectionKey != null) {
        developer.log("Applying section filter: $_activeSectionKey", name: "TourProvider.Fetch.QueryLogic");
        // (Logic cho sections)
      } else {
        developer.log("No primary filter (search, category, section) active.", name: "TourProvider.Fetch.QueryLogic");
      }

      // 2. Các bộ lọc phụ

      // (Brand - đã bỏ)
      if (_selectedBrands.isNotEmpty) {
        developer.log("Ignoring brand filter as it's removed for Tours.", name: "TourProvider.Fetch.QueryLogic");
      }

      // (Price - giữ nguyên)
      if (!(_currentPriceRange.start == _minPossiblePrice && _currentPriceRange.end == _maxPossiblePrice) && _currentPriceRange.start <= _currentPriceRange.end) {
        queries.add(aw.Query.between('price', _currentPriceRange.start.round(), _currentPriceRange.end.round()));
        developer.log("Applying price filter: ${_currentPriceRange.start.round()} - ${_currentPriceRange.end.round()}", name: "TourProvider.Fetch.QueryLogic");
      }

      // (Rating - giữ nguyên)
      if (_selectedRating > 0) {
        queries.add(aw.Query.greaterThanEqual('rating', _selectedRating));
        developer.log("Applying rating filter: >= $_selectedRating", name: "TourProvider.Fetch.QueryLogic");
      }

      // <-- TÍNH NĂNG MỚI: Thêm logic lọc location
      if (_selectedLocation != null && _selectedLocation!.isNotEmpty) {
        // THAY ĐỔI: Dùng Query.search để tìm kiếm "chứa" (contains)
        queries.add(aw.Query.search('location', _selectedLocation!));
        developer.log("Applying location (contains) filter: $_selectedLocation", name: "TourProvider.Fetch.QueryLogic");
      }
      // <-- Kết thúc khối mới

      // 3. Sắp xếp
      if (_activeSectionKey != "New Products") {
        if (_currentSortOrder == 'name_desc') queries.add(aw.Query.orderDesc('name'));
        else if (_currentSortOrder == 'price_asc') queries.add(aw.Query.orderAsc('price'));
        else if (_currentSortOrder == 'price_desc') queries.add(aw.Query.orderDesc('price'));
        else if (_currentSortOrder == 'rating_desc') queries.add(aw.Query.orderDesc('rating')); // <-- TÍNH NĂNG MỚI
        else if (_currentSortOrder == 'discountPercentage_desc') queries.add(aw.Query.orderDesc('discountPercentage'));
        else queries.add(aw.Query.orderAsc('name')); // Mặc định
      }
      // === KẾT THÚC SỬA LỖI ===

      // 4. Phân trang
      final offset = _currentPage * _toursPerPage; // Đổi tên
      queries.add(aw.Query.limit(_toursPerPage)); // Đổi tên
      queries.add(aw.Query.offset(offset));

      developer.log("TourProvider: FINAL Queries: $queries. Page: $_currentPage", name: "TourProvider.Fetch.Query");

      final response = await _appwriteService.getToursWithTotal(queriesFromProvider: queries);
      final List<AppwriteTour> fetchedTours = (response['tours'] as List<dynamic>? ?? []).cast<AppwriteTour>();
      _totalTours = response['total'] as int? ?? 0; // Đổi tên

      if (refresh) {
        _tours = fetchedTours; // Đổi tên
      } else {
        final existingIds = _tours.map((p) => p.id).toSet(); // Đổi tên
        _tours.addAll(fetchedTours.where((p) => !existingIds.contains(p.id))); // Đổi tên
      }

      _currentPage++;
      _hasMoreTours = _tours.length < _totalTours; // Đổi tên

      developer.log("TourProvider: Fetched ${fetchedTours.length} tours. Total in DB: $_totalTours. Current list size: ${_tours.length}. Page: $_currentPage. HasMore: $_hasMoreTours", name: "TourProvider.Fetch.Result"); // Đổi tên

    } catch (e) {
      _error = "Không thể tải các tour: ${e.toString()}"; // Đổi tên
      developer.log("TourProvider fetchTours Error: $e, Stacktrace: ${StackTrace.current}", name: 'TourProvider.Error'); // Đổi tên
      if(refresh) _tours = []; // Đổi tên
      _hasMoreTours = false; // Đổi tên
    }

    if (refresh) _isLoading = false;
    if (!refresh) _isLoadingMore = false;
    notifyListeners();
  }

  // TẠO MỚI: Hàm fetchCategories
  Future<void> fetchCategories() async {
    if (_categories.isNotEmpty) return; // Chỉ fetch 1 lần
    try {
      _categories = await _appwriteService.getCategories();
      notifyListeners();
    } catch (e) {
      developer.log("TourProvider fetchCategories Error: $e", name: 'TourProvider.Error');
    }
  }

  // === THÊM MỚI: Hàm findById để sửa lỗi ===
  AppwriteTour? findById(String id) {
    try {
      return _tours.firstWhere((tour) => tour.id == id);
    } catch (e) {
      developer.log("TourProvider.findById: Tour $id không có trong cache.", name: 'TourProvider.Cache');
      return null;
    }
  }

  // === THÊM MỚI: Hàm addTour để hoàn thiện logic cache ===
  void addTour(AppwriteTour tour) {
    if (!_tours.any((t) => t.id == tour.id)) {
      _tours.insert(0, tour);
      developer.log("TourProvider.addTour: Tour ${tour.id} đã được thêm vào cache.", name: 'TourProvider.Cache');
    }
  }
}