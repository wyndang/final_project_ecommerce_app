// final_project/lib/providers/cart_provider.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:developer' as developer; // Thêm dòng này
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/providers/auth_provider.dart';

class CartProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  List<AppwriteCartItem> _items = [];
  Map<String, AppwriteProduct> _productDetailsCache = {};
  bool _isLoading = false;
  String? _error;

  List<AppwriteCartItem> get items => [..._items];
  bool get isLoading => _isLoading;
  String? get error => _error;

  CartProvider({required AppwriteService appwriteService, required AuthProvider authProvider})
      : _appwriteService = appwriteService,
        _authProvider = authProvider {
    _authProvider.addListener(_handleAuthChange);
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      loadCart(_authProvider.currentUser!.$id);
    }
  }

  void _handleAuthChange() {
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      developer.log("Auth change detected: User logged in. Loading cart for ${ _authProvider.currentUser!.$id}", name: "CartProvider.Auth");
      loadCart(_authProvider.currentUser!.$id);
    } else {
      developer.log("Auth change detected: User logged out. Clearing cart.", name: "CartProvider.Auth");
      _items = [];
      _productDetailsCache.clear();
      _isLoading = false;
      _error = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChange);
    super.dispose();
  }

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount {
    double total = 0.0;
    for (var cartItem in _items) {
      final product = _productDetailsCache[cartItem.productId];
      if (product != null) {
        total += product.price * cartItem.quantity;
      }
    }
    return total;
  }

  double get estimatedTax => totalAmount * 0.05;
  double get estimatedShipping => _items.isNotEmpty ? 15000.0 : 0.0;
  double get finalTotal => totalAmount + estimatedTax + estimatedShipping;

  Future<void> _fetchProductDetailsForCartItem(AppwriteCartItem cartItem) async {
    if (!_productDetailsCache.containsKey(cartItem.productId)) {
      developer.log("Fetching details for product ID: ${cartItem.productId} (CartItem ID: ${cartItem.id})", name: "CartProvider.FetchDetails");
      try {
        final product = await _appwriteService.getProductByAppwriteId(cartItem.productId);
        if (product != null) {
          _productDetailsCache[cartItem.productId] = product;
          developer.log("Successfully fetched and cached product: ${product.name}", name: "CartProvider.FetchDetails");
        } else {
          developer.log("Product details returned null for ID: ${cartItem.productId}. Cart item might be orphaned.", name: "CartProvider.FetchDetails.Warning");
          // Option: Remove cart item if product doesn't exist?
          // _items.removeWhere((item) => item.id == cartItem.id);
          // notifyListeners();
        }
      } catch (e) {
        developer.log("CartProvider: Lỗi fetch chi tiết sản phẩm ${cartItem.productId}: $e", name: "CartProvider.FetchDetails.Error");
      }
    } else {
      developer.log("Product details for ID: ${cartItem.productId} already in cache.", name: "CartProvider.FetchDetails.CacheHit");
    }
  }

  Future<void> loadCart(String userId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) {
      developer.log("loadCart: User not logged in or ID mismatch. Current user: ${_authProvider.currentUser?.$id}, Requested for: $userId", name: "CartProvider.LoadCart.AuthError");
      _items = [];
      _productDetailsCache.clear();
      _isLoading = false;
      _error = "Xác thực người dùng thất bại để tải giỏ hàng.";
      notifyListeners();
      return;
    }

    developer.log("loadCart: Starting to load cart for user $userId.", name: "CartProvider.LoadCart");
    _isLoading = true;
    _error = null;
    // Clear previous items to prevent duplicates if loadCart is called multiple times before completion
    // or if there was a partial load error previously.
    _items.clear();
    _productDetailsCache.clear();
    notifyListeners(); // Notify UI that loading has started and items are cleared

    try {
      _items = await _appwriteService.getUserCart(userId);
      developer.log("loadCart: Fetched ${_items.length} cart items for user $userId from Appwrite.", name: "CartProvider.LoadCart");

      if (_items.isNotEmpty) {
        // Create a list of futures for fetching product details
        List<Future<void>> fetchDetailFutures = [];
        for (var item in _items) {
          fetchDetailFutures.add(_fetchProductDetailsForCartItem(item));
        }
        await Future.wait(fetchDetailFutures); // Wait for all details to be fetched
        developer.log("loadCart: Finished fetching product details for all cart items. Cache size: ${_productDetailsCache.length}", name: "CartProvider.LoadCart");
      } else {
        developer.log("loadCart: Cart is empty for user $userId.", name: "CartProvider.LoadCart");
      }
    } catch (e) {
      _error = "Không thể tải giỏ hàng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      developer.log("CartProvider loadCart Error for user $userId: $e", name: "CartProvider.LoadCart.Error");
      // _items is already cleared
      // _productDetailsCache is already cleared
    }
    _isLoading = false;
    notifyListeners(); // Notify UI that loading is complete (with new items or error)
    developer.log("loadCart: Finished. isLoading: $_isLoading, itemCount: ${_items.length}, error: $_error", name: "CartProvider.LoadCart.End");
  }

  Future<void> addItem({
    required String userId,
    required String appwriteProductId,
    int quantity = 1,
    String? selectedVariant,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) {
      _error = "Người dùng không hợp lệ để thêm vào giỏ hàng.";
      notifyListeners();
      return;
    }
    // Don't set _isLoading = true here to avoid UI flicker if loadCart is fast.
    // loadCart itself will handle isLoading.
    _error = null;
    // Do not notify here yet.

    developer.log("addItem: Attempting to add product $appwriteProductId for user $userId.", name: "CartProvider.AddItem");

    try {
      await _appwriteService.addItemToCart(
        userId: userId,
        appwriteProductId: appwriteProductId,
        quantity: quantity,
        selectedVariant: selectedVariant,
      );
      developer.log("addItem: Product $appwriteProductId successfully added/updated in Appwrite for user $userId. Reloading cart.", name: "CartProvider.AddItem");
      await loadCart(userId); // Reload to sync state. loadCart will notify.
    } catch (e) {
      _error = "Lỗi thêm vào giỏ: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      developer.log("CartProvider addItem Error for user $userId, product $appwriteProductId: $e", name: "CartProvider.AddItem.Error");
      notifyListeners(); // Notify if there was an error during the add operation itself.
    }
  }

  Future<void> updateQuantity({
    required String userId,
    required String cartItemId,
    required int newQuantity,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    _error = null;
    // Similar to addItem, let loadCart handle isLoading state.
    developer.log("updateQuantity: Attempting to update cart item $cartItemId to quantity $newQuantity for user $userId.", name: "CartProvider.UpdateQuantity");
    try {
      await _appwriteService.updateCartItemQuantity(
          cartItemId: cartItemId, userId: userId, newQuantity: newQuantity);
      developer.log("updateQuantity: Cart item $cartItemId updated in Appwrite for user $userId. Reloading cart.", name: "CartProvider.UpdateQuantity");
      await loadCart(userId);
    } catch (e) {
      _error = "Lỗi cập nhật số lượng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      developer.log("CartProvider updateQuantity Error for user $userId, item $cartItemId: $e", name: "CartProvider.UpdateQuantity.Error");
      notifyListeners();
    }
  }

  Future<void> removeItem({required String userId, required String cartItemId}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    _error = null;
    developer.log("removeItem: Attempting to remove cart item $cartItemId for user $userId.", name: "CartProvider.RemoveItem");
    try {
      await _appwriteService.removeItemFromCart(cartItemId: cartItemId, userId: userId);
      developer.log("removeItem: Cart item $cartItemId removed from Appwrite for user $userId. Reloading cart.", name: "CartProvider.RemoveItem");
      await loadCart(userId);
    } catch (e) {
      _error = "Lỗi xóa sản phẩm: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      developer.log("CartProvider removeItem Error for user $userId, item $cartItemId: $e", name: "CartProvider.RemoveItem.Error");
      notifyListeners();
    }
  }

  Future<void> clearCart(String userId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    // Set loading true here because it's a direct clear operation, not followed by a loadCart.
    _isLoading = true;
    _error = null;
    notifyListeners();
    developer.log("clearCart: Attempting to clear cart for user $userId.", name: "CartProvider.ClearCart");
    try {
      await _appwriteService.clearUserCart(userId);
      _items = [];
      _productDetailsCache.clear();
      developer.log("clearCart: Cart cleared successfully for user $userId.", name: "CartProvider.ClearCart");
    } catch (e) {
      _error = "Lỗi xóa giỏ hàng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      developer.log("CartProvider clearCart Error for user $userId: $e", name: "CartProvider.ClearCart.Error");
    }
    _isLoading = false;
    notifyListeners();
  }

  AppwriteProduct? getProductDetails(String appwriteProductId) {
    return _productDetailsCache[appwriteProductId];
  }

  // === SỬA LỖI: THÊM HÀM NÀY ===
  /// Xóa giỏ hàng local, dùng cho guest checkout sau khi hoàn tất
  void clearLocalCartOnCheckout() {
    // Chỉ xóa local state, không gọi Appwrite, không set loading
    _items = [];
    _productDetailsCache.clear();
    _error = null;
    notifyListeners();
    developer.log("clearLocalCartOnCheckout: Cart cleared locally for guest checkout.", name: "CartProvider.LocalClear");
  }
  // === KẾT THÚC HÀM MỚI ===

  void clearLocalCartOnError() {
    // This method might be too aggressive if called broadly.
    // It's better to handle errors specifically where they occur.
    // For now, it's used in AuthProvider listener for logout.
    _items = [];
    _productDetailsCache.clear();
    _isLoading = false;
    _error = "Giỏ hàng đã được làm mới do lỗi hoặc đăng xuất.";
    notifyListeners();
    developer.log("clearLocalCartOnError: Cart cleared locally.", name: "CartProvider.LocalClear");
  }
}