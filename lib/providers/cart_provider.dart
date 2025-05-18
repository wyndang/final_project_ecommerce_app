// final_project/lib/providers/cart_provider.dart
import 'package:flutter/material.dart';
import 'dart:math' as math; // <--- THÊM IMPORT NÀY ĐỂ SỬ DỤNG math.min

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
      loadCart(_authProvider.currentUser!.$id);
    } else {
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
  double get estimatedShipping => _items.isNotEmpty ? 15000.0 : 0.0; // Giả sử phí ship cố định
  double get finalTotal => totalAmount + estimatedTax + estimatedShipping;

  Future<void> _fetchProductDetailsForCartItem(AppwriteCartItem cartItem) async {
    if (!_productDetailsCache.containsKey(cartItem.productId)) {
      try {
        final product = await _appwriteService.getProductByAppwriteId(cartItem.productId);
        if (product != null) {
          _productDetailsCache[cartItem.productId] = product;
        }
      } catch (e) {
        print("CartProvider: Lỗi fetch chi tiết sản phẩm ${cartItem.productId}: $e");
      }
    }
  }

  Future<void> loadCart(String userId) async {
    if (!_authProvider.isLoggedIn) return;
    _isLoading = true;
    _error = null;
    notifyListeners(); // Thông báo bắt đầu load
    try {
      _items = await _appwriteService.getUserCart(userId);
      await Future.wait(_items.map((item) => _fetchProductDetailsForCartItem(item)).toList());
    } catch (e) {
      _error = "Không thể tải giỏ hàng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      _items = [];
      _productDetailsCache.clear();
      print("CartProvider loadCart Error: $e");
    }
    _isLoading = false;
    notifyListeners(); // Thông báo kết thúc load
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
    _isLoading = true;
    _error = null;
    // Không notifyListeners() ở đây vì loadCart sẽ làm
    try {
      await _appwriteService.addItemToCart(
        userId: userId,
        appwriteProductId: appwriteProductId,
        quantity: quantity,
        selectedVariant: selectedVariant,
      );
      await loadCart(userId); // Tải lại để đồng bộ
    } catch (e) {
      _error = "Lỗi thêm vào giỏ: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      _isLoading = false; // Đặt lại isLoading nếu có lỗi trước khi loadCart
      notifyListeners();
      print("CartProvider addItem Error: $e");
    }
  }

  Future<void> updateQuantity({
    required String userId,
    required String cartItemId,
    required int newQuantity,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    _isLoading = true;
    _error = null;
    try {
      await _appwriteService.updateCartItemQuantity(
          cartItemId: cartItemId, userId: userId, newQuantity: newQuantity);
      await loadCart(userId);
    } catch (e) {
      _error = "Lỗi cập nhật số lượng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      _isLoading = false;
      notifyListeners();
      print("CartProvider updateQuantity Error: $e");
    }
  }

  Future<void> removeItem({required String userId, required String cartItemId}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    _isLoading = true;
    _error = null;
    try {
      await _appwriteService.removeItemFromCart(cartItemId: cartItemId, userId: userId);
      await loadCart(userId);
    } catch (e) {
      _error = "Lỗi xóa sản phẩm: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      _isLoading = false;
      notifyListeners();
      print("CartProvider removeItem Error: $e");
    }
  }

  Future<void> clearCart(String userId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser?.$id != userId) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.clearUserCart(userId);
      _items = [];
      _productDetailsCache.clear();
    } catch (e) {
      _error = "Lỗi xóa giỏ hàng: ${e.toString().substring(0, math.min(e.toString().length, 100))}";
      print("CartProvider clearCart Error: $e");
    }
    _isLoading = false;
    notifyListeners();
  }

  AppwriteProduct? getProductDetails(String appwriteProductId) {
    return _productDetailsCache[appwriteProductId];
  }

  void clearLocalCartOnError() {
    _items = [];
    _productDetailsCache.clear();
    _isLoading = false;
    _error = "Giỏ hàng đã được làm mới do lỗi.";
    notifyListeners();
  }
}
