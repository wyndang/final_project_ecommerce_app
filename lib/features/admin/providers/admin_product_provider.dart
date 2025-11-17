// final_project/lib/features/admin/providers/admin_product_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'dart:developer' as developer;
import 'package:appwrite/models.dart' as aw_models;
import 'package:image_picker/image_picker.dart';
import 'package:final_project/main.dart' as main_constants;
import 'dart:math' as math;

class AdminProductProvider with ChangeNotifier {
  final AppwriteService _appwriteService;

  AdminProductProvider(this._appwriteService);

  // --- START: THAY ĐỔI BIẾN STATE ---
  List<AppwriteProduct> _products = [];
  bool _isLoadingProducts = false;
  bool _isLoadingMore = false;
  String? _productError;
  int _productsTotalFromServer = 0;
  bool _hasMoreProducts = true;
  int _currentPage = 0;
  final int _productsPerPage = 20;

  String _currentSearchQuery = '';
  String? _currentCategoryIdFilter;

  List<AppwriteProduct> get products => _products;
  bool get isLoadingProducts => _isLoadingProducts;
  bool get isLoadingMore => _isLoadingMore;
  String? get productError => _productError;
  int get productsTotalOnServer => _productsTotalFromServer;
  bool get hasMoreProducts => _hasMoreProducts;
  // --- END: THAY ĐỔI BIẾN STATE ---

  List<AppwriteCategory> _categories = [];
  bool _isLoadingCategories = false;
  String? _categoryError;

  List<AppwriteCategory> get categories => _categories;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoryError => _categoryError;

  // --- START: SỬA LẠI HOÀN TOÀN HÀM FETCH ---
  Future<void> fetchProducts({bool refresh = false}) async {
    if (refresh) {
      if (_isLoadingProducts) return;
      _isLoadingProducts = true;
      _currentPage = 0;
      _products = [];
      _hasMoreProducts = true;
    } else {
      if (_isLoadingProducts || _isLoadingMore || !_hasMoreProducts) return;
      _isLoadingMore = true;
    }

    _productError = null;
    notifyListeners();

    try {
      final responseMap = await _appwriteService.adminListProducts(
        offset: _currentPage * _productsPerPage,
        limit: _productsPerPage,
        searchQuery: _currentSearchQuery.isNotEmpty ? _currentSearchQuery : null,
        categoryIdFilter: _currentCategoryIdFilter,
      );

      final List<AppwriteProduct> fetchedProducts = (responseMap['products'] as List<dynamic>?)
          ?.whereType<AppwriteProduct>().toList() ?? [];
      _productsTotalFromServer = responseMap['total'] as int? ?? 0;

      if (refresh) {
        _products = fetchedProducts;
      } else {
        final existingIds = _products.map((p) => p.id).toSet();
        _products.addAll(fetchedProducts.where((p) => !existingIds.contains(p.id)));
      }

      _currentPage++;
      _hasMoreProducts = _products.length < _productsTotalFromServer;

      developer.log("AdminProductProvider: Fetched ${fetchedProducts.length} products. Total on server: $_productsTotalFromServer. Current list size: ${_products.length}. HasMore: $_hasMoreProducts", name: 'AdminProductProvider');

    } catch (e) {
      _productError = e.toString().replaceFirst("Exception: ", "");
      developer.log('Error fetching products (server-side): $_productError', name: 'AdminProductProvider');
    } finally {
      if(refresh) _isLoadingProducts = false;
      if(!refresh) _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> fetchMoreProducts() async {
    await fetchProducts(refresh: false);
  }

  void updateAndFetch({String? searchQuery, String? categoryId}) {
    bool hasChanged = false;
    if (searchQuery != null && _currentSearchQuery != searchQuery) {
      _currentSearchQuery = searchQuery;
      hasChanged = true;
    }
    if (_currentCategoryIdFilter != categoryId) {
      _currentCategoryIdFilter = categoryId;
      hasChanged = true;
    }

    if (hasChanged) {
      fetchProducts(refresh: true);
    }
  }
  // --- END: SỬA LẠI HOÀN TOÀN HÀM FETCH ---

  Future<void> fetchCategories() async {
    if (_isLoadingCategories || _categories.isNotEmpty) return;
    _isLoadingCategories = true;
    _categoryError = null;
    notifyListeners();
    try {
      _categories = await _appwriteService.getCategories();
    } catch (e) {
      _categoryError = e.toString().replaceFirst("Exception: ", "");
    }
    _isLoadingCategories = false;
    notifyListeners();
  }

  Future<bool> addProduct(Map<String, dynamic> productData) async {
    _productError = null;
    final aw_models.Document? newProductDoc = await _appwriteService.adminCreateProduct(productData);
    if (newProductDoc != null) {
      await fetchProducts(refresh: true);
      return true;
    }
    _productError = "Không thể tạo sản phẩm. Vui lòng thử lại.";
    return false;
  }

  Future<bool> updateProduct(String productDocumentId, Map<String, dynamic> productUpdateData) async {
    _productError = null;
    final aw_models.Document? updatedProductDoc = await _appwriteService.adminUpdateProduct(productDocumentId, productUpdateData);
    if (updatedProductDoc != null) {
      await fetchProducts(refresh: true);
      return true;
    }
    _productError = "Không thể cập nhật sản phẩm. Vui lòng thử lại.";
    return false;
  }

  Future<bool> deleteProduct(String productDocumentId) async {
    _productError = null;
    try {
      final success = await _appwriteService.adminDeleteProduct(productDocumentId);
      if (success) {
        _products.removeWhere((p) => p.id == productDocumentId);
        _productsTotalFromServer = math.max(0, _productsTotalFromServer - 1);
        notifyListeners();
        return true;
      }
      _productError = "Không thể xoá sản phẩm khỏi cơ sở dữ liệu.";
      return false;
    } catch (e) {
      _productError = e.toString().replaceFirst("Exception: ", "");
      return false;
    }
  }

  Future<String?> uploadProductImage(XFile imageFile) async {
    _productError = null;
    try {
      final file = await _appwriteService.uploadImageToBucket(imageFile, main_constants.PRODUCT_IMAGES_BUCKET_ID);
      return file.$id;
    } catch (e) {
      _productError = "Lỗi tải ảnh sản phẩm lên: ${e.toString().replaceFirst("Exception: ", "")}";
      developer.log(_productError!, name: "AdminProductProvider.ImageUpload.Error");
      notifyListeners();
      return null;
    }
  }

  String getProductImageViewUrl(String fileIdOrUrl) {
    if (fileIdOrUrl.startsWith('http://') || fileIdOrUrl.startsWith('https://')) {
      return fileIdOrUrl;
    }
    return _appwriteService.getImageViewUrl(main_constants.PRODUCT_IMAGES_BUCKET_ID, fileIdOrUrl);
  }

  Future<void> deleteProductImage(String fileIdOrUrl) async {
    if (fileIdOrUrl.startsWith('http://') || fileIdOrUrl.startsWith('https://')) {
      developer.log("Skipping deletion of full URL from storage: $fileIdOrUrl", name: "AdminProductProvider.ImageDelete");
      return;
    }
    try {
      await _appwriteService.deleteImageFromBucket(main_constants.PRODUCT_IMAGES_BUCKET_ID, fileIdOrUrl);
    } catch (e) {
      developer.log("Lỗi xóa ảnh sản phẩm trong provider: $e", name: "AdminProductProvider.ImageDelete.Error");
    }
  }
}