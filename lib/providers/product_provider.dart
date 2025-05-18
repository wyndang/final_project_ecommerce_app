// lib/providers/product_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'dart:developer' as developer;

import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_product.dart';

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
  String? _activeSearchQuery;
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
    notifyListeners(); // Thông báo để UI biết reset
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
  }) {
    bool filtersChanged = _activeCategoryId != categoryId ||
        _activeSearchQuery != searchQuery ||
        _activeSectionKey != sectionKey ||
        !listEquals(_selectedBrands, brands ?? _selectedBrands) ||
        _currentPriceRange != (priceRange ?? _currentPriceRange) ||
        _selectedRating != (rating ?? _selectedRating) ||
        _currentSortOrder != (sortOrder ?? _currentSortOrder);

    _activeCategoryId = categoryId;
    _activeSearchQuery = searchQuery;
    _activeSectionKey = sectionKey;
    _selectedBrands = brands ?? _selectedBrands;
    _currentPriceRange = priceRange ?? _currentPriceRange;
    _selectedRating = rating ?? _selectedRating;
    _currentSortOrder = sortOrder ?? _currentSortOrder;

    if (filtersChanged) {
      _resetProductStateForNewFilter(); // Reset trước khi fetch mới
      fetchProducts(refresh: true); // Gọi fetch với refresh
    } else if (initialLoad && _products.isEmpty) {
      fetchProducts(refresh: true);
    }
    // Không cần notifyListeners() ở đây nữa vì _resetProductStateForNewFilter và fetchProducts sẽ làm
  }

  void updatePriceRangeBounds(double min, double max) {
    _minPossiblePrice = min;
    _maxPossiblePrice = max;
    if (_currentPriceRange.start < _minPossiblePrice || _currentPriceRange.end > _maxPossiblePrice || (_currentPriceRange.start == 0 && _currentPriceRange.end == 50000000)) {
      _currentPriceRange = RangeValues(_minPossiblePrice, _maxPossiblePrice);
    }
    notifyListeners();
  }

  Future<void> fetchProducts({bool refresh = false}) async {
    if (refresh) {
      // _resetProductStateForNewFilter() đã được gọi trong setFilterAndSortParameters nếu cần
      // Nếu gọi trực tiếp fetchProducts(refresh:true) thì cần reset ở đây
      if (_isLoading) return; // Tránh gọi chồng chéo nếu đang loading cho refresh
      _products = [];
      _currentPage = 0;
      _hasMoreProducts = true;
      _totalProducts = 0;
      _error = null;
      _isLoading = true;
    } else if (_isLoading || _isLoadingMore || !_hasMoreProducts) {
      return;
    }

    if (!refresh) {
      _isLoadingMore = true;
    }
    // _error = null; // Đã reset ở trên nếu là refresh
    notifyListeners();

    try {
      List<String> queries = [];
      if (_activeSearchQuery != null && _activeSearchQuery!.isNotEmpty) {
        queries.add(aw.Query.search('name', _activeSearchQuery!));
      } else if (_activeCategoryId != null && _activeCategoryId != 'cat0') {
        queries.add(aw.Query.equal('categoryId', _activeCategoryId!));
      } else if (_activeSectionKey != null) {
        if (_activeSectionKey == "New Products") queries.add(aw.Query.equal('isNew', true));
        else if (_activeSectionKey == "Best Sellers") queries.add(aw.Query.equal('isBestSeller', true));
        else if (_activeSectionKey == "Promotional Products") queries.add(aw.Query.equal('isPromotional', true));
      }

      if (_selectedBrands.isNotEmpty) queries.add(aw.Query.equal('brand', _selectedBrands));

      if (_currentPriceRange.start > _minPossiblePrice || _currentPriceRange.end < _maxPossiblePrice) {
        if (_currentPriceRange.start == _minPossiblePrice && _currentPriceRange.end == _maxPossiblePrice) {
          // Không thêm query giá nếu nó bao trùm toàn bộ khoảng giá có thể
        } else {
          queries.add(aw.Query.between('price', _currentPriceRange.start.round(), _currentPriceRange.end.round()));
        }
      }

      if (_selectedRating > 0) queries.add(aw.Query.greaterThanEqual('rating', _selectedRating));

      if (_currentSortOrder == 'name_desc') queries.add(aw.Query.orderDesc('name'));
      else if (_currentSortOrder == 'price_asc') queries.add(aw.Query.orderAsc('price'));
      else if (_currentSortOrder == 'price_desc') queries.add(aw.Query.orderDesc('price'));
      else queries.add(aw.Query.orderAsc('name'));

      final offset = _currentPage * _productsPerPage;
      queries.add(aw.Query.limit(_productsPerPage));
      queries.add(aw.Query.offset(offset));

      developer.log("Fetching products with queries: $queries, Page: $_currentPage", name: "ProductProvider");

      // SỬA: Gọi đúng tên tham số `queriesFromProvider`
      final response = await _appwriteService.getProductsWithTotal(queriesFromProvider: queries);

      final List<AppwriteProduct> fetchedProducts = response['products'] ?? [];
      _totalProducts = response['total'] ?? 0;

      if (refresh) {
        _products = fetchedProducts;
      } else {
        _products.addAll(fetchedProducts);
      }

      _currentPage++;
      _hasMoreProducts = _products.length < _totalProducts;

    } catch (e) {
      _error = "Không thể tải sản phẩm: ${e.toString()}";
      developer.log("ProductProvider fetchProducts Error: $e", name: 'ProductProvider.Error');
    }

    if (refresh) _isLoading = false;
    if (!refresh) _isLoadingMore = false;
    notifyListeners();
  }

  bool listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
