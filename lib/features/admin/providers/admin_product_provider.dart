// lib/features/admin/providers/admin_product_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'dart:developer' as developer;
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:final_project/main.dart' show PRODUCT_IMAGES_BUCKET_ID, CATEGORIES_COLLECTION_ID, APPWRITE_DATABASE_ID, PRODUCTS_COLLECTION_ID; // Import các hằng số cần thiết
import 'dart:math' as math;


class AdminProductProvider with ChangeNotifier {
  final AppwriteService _appwriteService;

  AdminProductProvider(this._appwriteService) {
    // fetchCategories(); // Có thể gọi ở initState của màn hình ProductManagementScreen
  }

  // === PRODUCTS STATE ===
  List<AppwriteProduct> _products = [];
  bool _isLoadingProducts = false;
  String? _productError;
  int _productsTotal = 0;
  int _productsCurrentPage = 0;
  final int _productsPerPage = 15;

  List<AppwriteProduct> get products => _products;
  bool get isLoadingProducts => _isLoadingProducts;
  String? get productError => _productError;
  int get productsTotal => _productsTotal;
  bool get hasMoreProducts => _products.length < _productsTotal;

  // === CATEGORIES STATE ===
  List<AppwriteCategory> _categories = [];
  bool _isLoadingCategories = false;
  String? _categoryError;

  List<AppwriteCategory> get categories => _categories;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoryError => _categoryError;

  // === PRODUCT METHODS ===
  Future<void> fetchProducts({String? searchQuery, bool refresh = false, String? categoryIdFilter}) async {
    if (refresh) {
      _productsCurrentPage = 0;
      _products = [];
      _productsTotal = 0;
    }
    if (_isLoadingProducts && !refresh) return;
    if (!hasMoreProducts && !refresh && _products.isNotEmpty && searchQuery == null && categoryIdFilter == null) return;

    _isLoadingProducts = true;
    _productError = null;
    if (_productsCurrentPage == 0 || refresh || searchQuery != null || categoryIdFilter != null) {
      notifyListeners();
    }

    try {
      final response = await _appwriteService.adminListProducts(
        offset: _productsCurrentPage * _productsPerPage,
        limit: _productsPerPage,
        searchQuery: searchQuery,
        categoryIdFilter: categoryIdFilter,
      );

      final List<dynamic> productsData = response['products'] as List<dynamic>;
      final List<AppwriteProduct> fetchedProducts = productsData.map((data) {
        Map<String, dynamic> docData = data;
        return AppwriteProduct.fromAppwrite(
            aw_models.Document(
                $id: docData['\$id'] ?? aw.ID.unique(),
                $collectionId: PRODUCTS_COLLECTION_ID,
                $databaseId: APPWRITE_DATABASE_ID,
                $createdAt: docData['\$createdAt'] ?? DateTime.now().toIso8601String(),
                $updatedAt: docData['\$updatedAt'] ?? DateTime.now().toIso8601String(),
                $permissions: (docData['\$permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
                data: docData
            )
        );
      }).toList();

      if (refresh) {
        _products = fetchedProducts;
      } else {
        final existingIds = _products.map((p) => p.id).toSet();
        _products.addAll(fetchedProducts.where((p) => !existingIds.contains(p.id)));
      }
      _productsTotal = response['total'] as int;
      if (fetchedProducts.isNotEmpty || refresh) {
        _productsCurrentPage++;
      }
    } catch (e) {
      _productError = e.toString();
      developer.log('Error fetching admin products: $_productError', name: 'AdminProductProvider');
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  Future<bool> addProduct(Map<String, dynamic> productData) async {
    _isLoadingProducts = true;
    _productError = null;
    notifyListeners();
    try {
      final aw_models.Document? newProductDoc = await _appwriteService.adminCreateProduct(productData);
      if (newProductDoc != null) {
        final newProduct = AppwriteProduct.fromAppwrite(newProductDoc);
        _products.insert(0, newProduct);
        _productsTotal++;
        notifyListeners();
        return true;
      }
      _productError = "Không thể tạo sản phẩm từ dữ liệu trả về.";
      notifyListeners();
      return false;
    } catch (e) {
      _productError = e.toString();
      developer.log('Error adding product: $_productError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    } finally {
      _isLoadingProducts = false;
    }
  }

  Future<bool> updateProduct(String productDocumentId, Map<String, dynamic> productUpdateData) async {
    _productError = null;
    try {
      final aw_models.Document? updatedProductDoc = await _appwriteService.adminUpdateProduct(productDocumentId, productUpdateData);
      if (updatedProductDoc != null) {
        final updatedProduct = AppwriteProduct.fromAppwrite(updatedProductDoc);
        final index = _products.indexWhere((p) => p.id == productDocumentId);
        if (index != -1) {
          _products[index] = updatedProduct;
        } else {
          _products.add(updatedProduct); // Hoặc fetchProducts(refresh: true)
        }
        notifyListeners();
        return true;
      }
      _productError = "Không thể cập nhật sản phẩm từ dữ liệu trả về.";
      notifyListeners();
      return false;
    } catch (e) {
      _productError = e.toString();
      developer.log('Error updating product $productDocumentId: $_productError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String productDocumentId) async {
    _productError = null;
    try {
      // Lấy thông tin sản phẩm để kiểm tra xem imageUrl có phải là File ID không trước khi xóa
      AppwriteProduct? productToDelete;
      try {
        productToDelete = _products.firstWhere((p) => p.id == productDocumentId);
      } catch (e) {
        // Nếu không tìm thấy trong list (ví dụ do phân trang), lấy từ server
        final doc = await _appwriteService.databases.getDocument(
            databaseId: APPWRITE_DATABASE_ID,
            collectionId: PRODUCTS_COLLECTION_ID,
            documentId: productDocumentId
        );
        productToDelete = AppwriteProduct.fromAppwrite(doc);
      }

      final success = await _appwriteService.adminDeleteProduct(productDocumentId);
      if (success) {
        // Nếu imageUrl của sản phẩm không phải là một URL đầy đủ (tức là nó là File ID) thì mới xóa khỏi Storage
        if (productToDelete?.imageUrl != null &&
            productToDelete!.imageUrl!.isNotEmpty &&
            !(productToDelete.imageUrl!.startsWith('http://') || productToDelete.imageUrl!.startsWith('https://'))) {
          await deleteProductImage(productToDelete.imageUrl!);
        }
        // Tương tự cho moreImageUrls
        if (productToDelete?.moreImageUrls != null) {
          for (String fileIdOrUrl in productToDelete!.moreImageUrls) {
            if (!(fileIdOrUrl.startsWith('http://') || fileIdOrUrl.startsWith('https://'))) {
              await deleteProductImage(fileIdOrUrl);
            }
          }
        }

        _products.removeWhere((p) => p.id == productDocumentId);
        _productsTotal = math.max(0, _productsTotal - 1);
        notifyListeners();
        return true;
      }
      _productError = "Xóa sản phẩm thất bại từ server.";
      notifyListeners();
      return false;
    } catch (e) {
      _productError = e.toString();
      developer.log('Error deleting product $productDocumentId: $_productError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    }
  }

  // === CATEGORY METHODS ===
  Future<void> fetchCategories() async {
    if (_isLoadingCategories) return;
    _isLoadingCategories = true;
    _categoryError = null;
    notifyListeners();
    try {
      final response = await _appwriteService.adminListCategories();
      final List<dynamic> categoriesData = response['categories'] as List<dynamic>;
      _categories = categoriesData
          .map((data) => AppwriteCategory.fromAppwrite(
          aw_models.Document(
              $id: data['\$id'] ?? aw.ID.unique(),
              $collectionId: CATEGORIES_COLLECTION_ID,
              $databaseId: APPWRITE_DATABASE_ID,
              $createdAt: data['\$createdAt'] ?? DateTime.now().toIso8601String(),
              $updatedAt: data['\$updatedAt'] ?? DateTime.now().toIso8601String(),
              $permissions: (data['\$permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
              data: data as Map<String, dynamic>
          )
      )).toList();
    } catch (e) {
      _categoryError = e.toString();
      developer.log('Error fetching admin categories: $_categoryError', name: 'AdminProductProvider');
    } finally {
      _isLoadingCategories = false;
      notifyListeners();
    }
  }

  Future<bool> addCategory(String name, String? iconIdentifier) async {
    _isLoadingCategories = true;
    _categoryError = null;
    notifyListeners();
    try {
      final aw_models.Document? newCategoryDoc = await _appwriteService.adminCreateCategory(name, iconIdentifier);
      if (newCategoryDoc != null) {
        final newCategory = AppwriteCategory.fromAppwrite(newCategoryDoc);
        _categories.add(newCategory);
        notifyListeners();
        return true;
      }
      _categoryError = "Không thể tạo danh mục từ dữ liệu trả về.";
      notifyListeners();
      return false;
    } catch (e) {
      _categoryError = e.toString();
      developer.log('Error adding category: $_categoryError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    } finally {
      _isLoadingCategories = false;
    }
  }

  Future<bool> updateCategory(String categoryDocumentId, String name, String? iconIdentifier) async {
    _isLoadingCategories = true;
    _categoryError = null;
    try {
      final aw_models.Document? updatedCategoryDoc = await _appwriteService.adminUpdateCategory(categoryDocumentId, name: name, iconIdentifier: iconIdentifier);
      if (updatedCategoryDoc != null) {
        final updatedCategory = AppwriteCategory.fromAppwrite(updatedCategoryDoc);
        final index = _categories.indexWhere((c) => c.id == categoryDocumentId);
        if (index != -1) {
          _categories[index] = updatedCategory;
        } else {
          _categories.add(updatedCategory);
        }
        notifyListeners();
        return true;
      }
      _categoryError = "Không thể cập nhật danh mục từ dữ liệu trả về.";
      notifyListeners();
      return false;
    } catch (e) {
      _categoryError = e.toString();
      developer.log('Error updating category $categoryDocumentId: $_categoryError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    } finally {
      _isLoadingCategories = false;
    }
  }

  Future<bool> deleteCategory(String categoryDocumentId) async {
    _categoryError = null;
    try {
      final success = await _appwriteService.adminDeleteCategory(categoryDocumentId);
      if (success) {
        _categories.removeWhere((c) => c.id == categoryDocumentId);
        notifyListeners();
        developer.log("Category $categoryDocumentId deleted. Consider product re-categorization.", name: "AdminProductProvider");
        return true;
      }
      _categoryError = "Xóa danh mục thất bại từ server.";
      notifyListeners();
      return false;
    } catch (e) {
      _categoryError = e.toString();
      developer.log('Error deleting category $categoryDocumentId: $_categoryError', name: 'AdminProductProvider');
      notifyListeners();
      return false;
    }
  }

  // === IMAGE UPLOAD METHODS ===
  // Hàm này sẽ upload ảnh mới lên Appwrite Storage và trả về File ID.
  // Nếu người dùng chọn giữ URL cũ, thì không gọi hàm này.
  Future<String?> uploadProductImage(XFile imageFile) async {
    try {
      final file = await _appwriteService.uploadImageToBucket(imageFile, PRODUCT_IMAGES_BUCKET_ID);
      return file.$id;
    } catch (e) {
      _productError = "Lỗi tải ảnh sản phẩm lên: ${e.toString()}";
      developer.log(_productError!, name: "AdminProductProvider.ImageUpload.Error");
      notifyListeners();
      return null;
    }
  }

  // Hàm này dùng để lấy URL xem ảnh từ File ID (nếu ảnh được lưu trên Appwrite Storage)
  String getProductImageViewUrl(String fileId) {
    // Kiểm tra xem fileId có phải là URL đầy đủ không
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId; // Nếu là URL, trả về chính nó
    }
    // Nếu không phải URL, coi nó là File ID và lấy URL từ Appwrite
    return _appwriteService.getImageViewUrl(PRODUCT_IMAGES_BUCKET_ID, fileId);
  }

  // Hàm này để xóa ảnh khỏi Appwrite Storage dựa trên File ID.
  // Sẽ chỉ được gọi nếu ảnh đó thực sự là File ID (không phải URL đầy đủ).
  Future<void> deleteProductImage(String fileId) async {
    // Kiểm tra lại lần nữa để chắc chắn không cố xóa một URL
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      developer.log("Skipping deletion of full URL from storage: $fileId", name: "AdminProductProvider.ImageDelete");
      return;
    }
    try {
      await _appwriteService.deleteImageFromBucket(PRODUCT_IMAGES_BUCKET_ID, fileId);
    } catch (e) {
      developer.log("Lỗi xóa ảnh sản phẩm $fileId từ Storage: ${e.toString()}", name: "AdminProductProvider.ImageDelete");
    }
  }
}