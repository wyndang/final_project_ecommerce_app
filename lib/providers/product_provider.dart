// final_project/lib/providers/product_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:intl/intl.dart'; // Import intl cho NumberFormat nếu bạn dùng String utils

// Helper function để chuẩn hóa chuỗi cho tìm kiếm (có thể đặt ở file utils)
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


class ProductProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  List<AppwriteProduct> _products = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 0;
  final int _productsPerPage = 12;
  bool _hasMoreProducts = true;
  int _totalProducts = 0;

  String? _activeCategoryId;
  String? _activeSearchQuery; // Lưu từ khóa gốc từ người dùng
  String? _normalizedSearchQuery; // Lưu từ khóa đã chuẩn hóa để query
  String? _activeSectionKey;
  List<String> _selectedBrands = [];
  RangeValues _currentPriceRange = const RangeValues(0, 50000000);
  double _minPossiblePrice = 0;
  double _maxPossiblePrice = 50000000;
  double _selectedRating = 0;
  String _currentSortOrder = 'name_asc';

  List<AppwriteProduct> get products => [..._products];
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreProducts => _hasMoreProducts;
  String? get error => _error;
  int get totalProducts => _totalProducts;
  int get productsFetchedCount => _products.length;

  String? get activeCategoryId => _activeCategoryId;
  String? get activeSearchQuery => _activeSearchQuery;
  String? get activeSectionKey => _activeSectionKey;
  List<String> get selectedBrands => _selectedBrands;
  RangeValues get currentPriceRange => _currentPriceRange;
  double get minPossiblePrice => _minPossiblePrice;
  double get maxPossiblePrice => _maxPossiblePrice;
  double get selectedRating => _selectedRating;
  String get currentSortOrder => _currentSortOrder;

  ProductProvider({required AppwriteService appwriteService})
      : _appwriteService = appwriteService;

  void _resetProductStateForNewFilter() {
    _products = [];
    _currentPage = 0;
    _hasMoreProducts = true;
    _totalProducts = 0;
    _error = null;
  }

  bool listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return false; // Fix: return false if loops finishes
  }

  void setFilterAndSortParameters({
    String? categoryId,
    String? searchQuery,
    String? sectionKey,
    List<String>? brands,
    RangeValues? priceRange,
    double? rating,
    String? sortOrder,
    bool initialLoad = false,
    bool clearCategory = false,
    bool clearSearch = false,
    bool clearSection = false,
  }) {
    developer.log(
        "setFilterAndSortParameters called with: cat=$categoryId, search=$searchQuery, section=$sectionKey, brands=$brands, price=$priceRange, rating=$rating, sort=$sortOrder, initial=$initialLoad, clearCat=$clearCategory, clearSearch=$clearSearch, clearSec=$clearSection",
        name: "ProductProvider.SetParams");
    developer.log(
        "Current state before update: _cat=$_activeCategoryId, _searchQuery gốc=$_activeSearchQuery, _normalizedSearch=$_normalizedSearchQuery, _section=$_activeSectionKey, _brands=$_selectedBrands, _sort=$_currentSortOrder",
        name: "ProductProvider.SetParams.StateBefore");

    bool mainFiltersActuallyChanged =
        (categoryId != null && _activeCategoryId != categoryId) || (clearCategory && _activeCategoryId != null) ||
            (searchQuery != null && _activeSearchQuery != searchQuery) || (clearSearch && _activeSearchQuery != null) || // Kiểm tra _activeSearchQuery thay vì _normalizedSearchQuery cho thay đổi từ UI
            (sectionKey != null && _activeSectionKey != sectionKey) || (clearSection && _activeSectionKey != null) ||
            (brands != null && !listEquals(_selectedBrands, brands)) ||
            (priceRange != null && _currentPriceRange != priceRange) ||
            (rating != null && _selectedRating != rating);

    bool sortOrderActuallyChanged = (sortOrder != null && _currentSortOrder != sortOrder);

    if (searchQuery != null || clearSearch) {
      _activeSearchQuery = clearSearch ? null : searchQuery;
      _normalizedSearchQuery = (clearSearch || searchQuery == null || searchQuery.isEmpty) ? null : _normalizeTextForSearch(searchQuery);
      if (_activeSearchQuery != null && !clearSearch) {
        _activeCategoryId = null; _activeSectionKey = null;
      }
    }
    if (categoryId != null || clearCategory) {
      _activeCategoryId = clearCategory ? null : categoryId;
      if (_activeCategoryId != null && !clearCategory) {
        _activeSearchQuery = null; _normalizedSearchQuery = null; _activeSectionKey = null;
      }
    }
    if (sectionKey != null || clearSection) {
      _activeSectionKey = clearSection ? null : sectionKey;
      if (_activeSectionKey != null && !clearSection) {
        _activeSearchQuery = null; _normalizedSearchQuery = null; _activeCategoryId = null;
      }
    }

    if (brands != null) _selectedBrands = List.from(brands);
    if (priceRange != null) _currentPriceRange = priceRange;
    if (rating != null) _selectedRating = rating;
    if (sortOrder != null) _currentSortOrder = sortOrder;

    developer.log(
        "State after update: _cat=$_activeCategoryId, _searchQuery gốc=$_activeSearchQuery, _normalizedSearch=$_normalizedSearchQuery, _section=$_activeSectionKey, _brands=$_selectedBrands, _sort=$_currentSortOrder",
        name: "ProductProvider.SetParams.StateAfter");
    developer.log(
        "Filters changed: main=$mainFiltersActuallyChanged, sort=$sortOrderActuallyChanged, initialLoad=$initialLoad",
        name: "ProductProvider.SetParams.ChangeDetection");

    if (mainFiltersActuallyChanged || (sortOrderActuallyChanged && !initialLoad) || (initialLoad && _products.isEmpty)) {
      developer.log("Triggering fetchProducts due to filter/sort change or initial load.", name: "ProductProvider.SetParams");
      _resetProductStateForNewFilter();
      fetchProducts(refresh: true);
    } else {
      if(mainFiltersActuallyChanged || sortOrderActuallyChanged) {
        notifyListeners();
      }
    }
  }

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

  Future<void> fetchProducts({bool refresh = false}) async {
    if (refresh) {
      if (_isLoading && !refresh) {
        developer.log("FetchProducts: Already refreshing. Aborting.", name: "ProductProvider.Fetch");
        return;
      }
      _isLoading = true;
    } else {
      if (_isLoading || _isLoadingMore || !_hasMoreProducts) {
        developer.log("FetchProducts: Loading, loading more, or no more products. Aborting. isLoading: $_isLoading, isLoadingMore: $_isLoadingMore, hasMore: $_hasMoreProducts", name: "ProductProvider.Fetch");
        return;
      }
      _isLoadingMore = true;
    }
    _error = null;
    notifyListeners();

    try {
      List<String> queries = [];

      // 1. Bộ lọc chính (Search, Category, hoặc Section)
      // Ưu tiên Search, sau đó Category, rồi mới đến Section
      // Đảm bảo chỉ một trong số này được áp dụng làm bộ lọc chính
      if (_normalizedSearchQuery != null && _normalizedSearchQuery!.isNotEmpty) {
        // QUAN TRỌNG: Giả sử bạn tìm kiếm trên trường 'name' VÀ trường này có index 'fulltext' trên Appwrite
        queries.add(aw.Query.search('name', _normalizedSearchQuery!));
        developer.log("Applying search query on 'name': $_normalizedSearchQuery", name: "ProductProvider.Fetch.QueryLogic");
      } else if (_activeCategoryId != null && _activeCategoryId != 'cat0' && _activeCategoryId!.isNotEmpty) {
        queries.add(aw.Query.equal('categoryId', _activeCategoryId!));
        developer.log("Applying category filter: $_activeCategoryId", name: "ProductProvider.Fetch.QueryLogic");
      } else if (_activeSectionKey != null) {
        developer.log("Applying section filter: $_activeSectionKey", name: "ProductProvider.Fetch.QueryLogic");
        if (_activeSectionKey == "New Products") queries.add(aw.Query.equal('isNew', true));
        else if (_activeSectionKey == "Best Sellers") queries.add(aw.Query.equal('isBestSeller', true));
        else if (_activeSectionKey == "Promotional Products") {
          queries.add(aw.Query.equal('isPromotional', true));
          queries.add(aw.Query.greaterThan('discountPercentage', 0));
        }
      } else {
        developer.log("No primary filter (search, category, section) active.", name: "ProductProvider.Fetch.QueryLogic");
      }

      // 2. Các bộ lọc phụ (Brand, Price, Rating) - LUÔN được áp dụng nếu có giá trị
      if (_selectedBrands.isNotEmpty) {
        queries.add(aw.Query.equal('brand', _selectedBrands));
        developer.log("Applying brand filter: $_selectedBrands", name: "ProductProvider.Fetch.QueryLogic");
      }
      if (!(_currentPriceRange.start == _minPossiblePrice && _currentPriceRange.end == _maxPossiblePrice) && _currentPriceRange.start <= _currentPriceRange.end) {
        queries.add(aw.Query.between('price', _currentPriceRange.start.round(), _currentPriceRange.end.round()));
        developer.log("Applying price filter: ${_currentPriceRange.start.round()} - ${_currentPriceRange.end.round()}", name: "ProductProvider.Fetch.QueryLogic");
      }
      if (_selectedRating > 0) {
        queries.add(aw.Query.greaterThanEqual('rating', _selectedRating));
        developer.log("Applying rating filter: >= $_selectedRating", name: "ProductProvider.Fetch.QueryLogic");
      }

      // 3. Sắp xếp
      if (_currentSortOrder == 'name_desc') queries.add(aw.Query.orderDesc('name'));
      else if (_currentSortOrder == 'price_asc') queries.add(aw.Query.orderAsc('price'));
      else if (_currentSortOrder == 'price_desc') queries.add(aw.Query.orderDesc('price'));
      else if (_currentSortOrder == 'discountPercentage_desc') queries.add(aw.Query.orderDesc('discountPercentage'));
      else queries.add(aw.Query.orderAsc('name')); // Mặc định

      // 4. Phân trang
      final offset = _currentPage * _productsPerPage;
      queries.add(aw.Query.limit(_productsPerPage));
      queries.add(aw.Query.offset(offset));

      developer.log("ProductProvider: FINAL Queries: $queries. Page: $_currentPage", name: "ProductProvider.Fetch.Query");

      // SỬA LỖI: Đổi tên hàm sang alias Tour và lấy key 'tours'
      final response = await _appwriteService.getToursWithTotal(queriesFromProvider: queries);
      final List<AppwriteProduct> fetchedProducts = response['tours'] as List<AppwriteProduct>? ?? [];
      _totalProducts = response['total'] as int? ?? 0;

      if (refresh) {
        _products = fetchedProducts;
      } else {
        final existingIds = _products.map((p) => p.id).toSet();
        _products.addAll(fetchedProducts.where((p) => !existingIds.contains(p.id)));
      }

      _currentPage++;
      _hasMoreProducts = _products.length < _totalProducts;

      developer.log("ProductProvider: Fetched ${fetchedProducts.length} products. Total in DB: $_totalProducts. Current list size: ${_products.length}. Page: $_currentPage. HasMore: $_hasMoreProducts", name: "ProductProvider.Fetch.Result");

    } catch (e) {
      _error = "Không thể tải sản phẩm: ${e.toString()}";
      developer.log("ProductProvider fetchProducts Error: $e, Stacktrace: ${StackTrace.current}", name: 'ProductProvider.Error');
      if(refresh) _products = [];
      _hasMoreProducts = false;
    }

    if (refresh) _isLoading = false;
    if (!refresh) _isLoadingMore = false;
    notifyListeners();
  }
}