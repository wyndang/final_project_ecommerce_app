// final_project/lib/features/cart/screens/cart_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/widgets/common_app_header.dart'; // ĐÃ IMPORT kPastelGradient
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/checkout/screens/checkout_screen.dart';

// ================== THÊM IMPORT NÀY ==================
import 'package:final_project/widgets/blurred_container.dart';
// ===================================================

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  static const routeName = '/cart';

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final double _maxContentWidth = 900.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshCart();
    });
  }

  Future<void> _refreshCart() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
      await Provider.of<CartProvider>(context, listen: false).loadCart(authProvider.currentUser!.$id);
    }
  }

  void _navigateToCategory(BuildContext context, String categoryId, String categoryName) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      LandingScreen.routeName,
          (route) => false,
      arguments: {
        'initialCategoryId': categoryId,
        'initialCategoryName': categoryName,
      },
    );
  }

  void _onSearchSubmittedInCart(BuildContext context, String query) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      LandingScreen.routeName,
          (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    const double headerPaddingHorizontal = 10;
    const double headerPaddingVerticalSmall = 2.5;
    const double searchBarHeight = 31;
    const double mainAppBarContentHeight = 90;

    // Dynamic summary sizing based on screen height
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenHeight < 600; // e.g., iPhone SE ~568px
    final bool isNarrowScreen = screenWidth < 600; // Threshold for vertical layout
    final double summaryPadding = isSmallScreen ? 8.0 : 12.0;
    final double summaryLabelFontSize = isSmallScreen ? 11.0 : 12.0;
    final double summaryValueFontSize = isSmallScreen ? 12.0 : 13.0;
    final double summaryTotalLabelFontSize = isSmallScreen ? 12.0 : 14.0;
    final double summaryTotalValueFontSize = isSmallScreen ? 13.0 : 15.0;
    final double summarySpacing = isSmallScreen ? 6.0 : 8.0;
    final double summaryDividerHeight = isSmallScreen ? 12.0 : 16.0;
    final double summaryButtonPadding = isSmallScreen ? 10.0 : 12.0;

    Widget bodyContent;

    if (!authProvider.isLoggedIn) {
      bodyContent = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          // ========================================================
          // THAY ĐỔI: Dùng BlurredContainer cho thông báo
          // ========================================================
          child: BlurredContainer(
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, //Làm cho cột co lại
              children: [
                Icon(Icons.login_rounded, size: 60, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                const SizedBox(height: 16),
                Text("Please log in to view your cart.", style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                // ================== THAY ĐỔI NÚT BẤM ==================
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent, // Nền trong suốt
                    shadowColor: Colors.transparent, // Tắt bóng đổ
                    padding: EdgeInsets.zero, // Reset padding
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  child: Ink( // Widget Ink để hiển thị gradient
                    decoration: BoxDecoration(
                      // ================== THAY ĐỔI GRADIENT ==================
                      gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                      // ===================================================
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Container(
                      height: 48, // Chiều cao nút
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: const Text(
                        'Log in now',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Caudex',
                            fontSize: 14,
                            // ================== THAY ĐỔI MÀU CHỮ ==================
                            color: Colors.black // ĐỔI SANG ĐEN
                          // ====================================================
                        ),
                      ),
                    ),
                  ),
                ),
                // ===================================================
              ],
            ),
          ),
          // ================== KẾT THÚC THAY ĐỔI ==================
        ),
      );
    } else if (cartProvider.isLoading && cartProvider.items.isEmpty) {
      bodyContent = const Center(child: CircularProgressIndicator());
    } else if (cartProvider.error != null && cartProvider.items.isEmpty) {
      bodyContent = Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: theme.colorScheme.error, size: 50),
                const SizedBox(height: 10),
                Text("Error loading cart: ${cartProvider.error}", textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 10),
                ElevatedButton(onPressed: _refreshCart, child: const Text("Try again"))
              ],
            ),
          ));
    } else if (cartProvider.items.isEmpty) {
      bodyContent = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          // ========================================================
          // THAY ĐỔI: Dùng BlurredContainer cho thông báo
          // ========================================================
          child: BlurredContainer(
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, //Làm cho cột co lại
              children: [
                Icon(Icons.shopping_cart_outlined, size: 80, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                const SizedBox(height: 16),
                Text('Your cart is empty!', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                const SizedBox(height: 8),
                Text('Explore and add products to your cart.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                // ================== THAY ĐỔI NÚT BẤM ==================
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent, // Nền trong suốt
                    shadowColor: Colors.transparent, // Tắt bóng đổ
                    padding: EdgeInsets.zero, // Reset padding
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  child: Ink( // Widget Ink để hiển thị gradient
                    decoration: BoxDecoration(
                      // ================== THAY ĐỔI GRADIENT ==================
                      gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                      // ===================================================
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Container(
                      height: 48, // Chiều cao nút
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: const Text(
                        'Explore products',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Caudex',
                            fontSize: 14,
                            // ================== THAY ĐỔI MÀU CHỮ ==================
                            color: Colors.black // ĐỔI SANG ĐEN
                          // ====================================================
                        ),
                      ),
                    ),
                  ),
                )
                // ===================================================
              ],
            ),
          ),
          // ================== KẾT THÚC THAY ĐỔI ==================
        ),
      );
    } else {
      bodyContent = RefreshIndicator(
        onRefresh: _refreshCart,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: cartProvider.items.length,
          itemBuilder: (ctx, i) {
            final cartItem = cartProvider.items[i];
            final productDetail = cartProvider.getProductDetails(cartItem.productId);
            return AppwriteCartItemWidget(
              key: ValueKey(cartItem.id),
              cartItem: cartItem,
              productDetail: productDetail,
              onUpdateQuantity: (newQuantity) {
                if (authProvider.currentUser?.$id != null) {
                  cartProvider.updateQuantity(userId: authProvider.currentUser!.$id, cartItemId: cartItem.id, newQuantity: newQuantity);
                }
              },
              onRemoveItem: () {
                if (authProvider.currentUser?.$id != null) {
                  cartProvider.removeItem(userId: authProvider.currentUser!.$id, cartItemId: cartItem.id);
                }
              },
            );
          },
        ),
      );
    }

    Widget summaryCard = authProvider.isLoggedIn && cartProvider.items.isNotEmpty && cartProvider.error == null
    // ========================================================
    // THAY ĐỔI: Dùng BlurredContainer thay cho Card
    // ========================================================
        ? BlurredContainer(
      borderRadius: BorderRadius.circular(10), // Bo góc giống Card
      padding: EdgeInsets.all(summaryPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryRow('Subtotal:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.totalAmount), theme, summaryLabelFontSize, summaryValueFontSize),
          _buildSummaryRow('Estimated tax (5%):', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.estimatedTax), theme, summaryLabelFontSize, summaryValueFontSize),
          _buildSummaryRow('Shipping fee:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.estimatedShipping), theme, summaryLabelFontSize, summaryValueFontSize),
          Divider(height: summaryDividerHeight, thickness: 0.5),
          _buildSummaryRow('Total:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.finalTotal), theme, summaryTotalLabelFontSize, summaryTotalValueFontSize, isTotal: true),
          SizedBox(height: summarySpacing),

          // ================== THAY ĐỔI NÚT BẤM ==================
          ElevatedButton(
            onPressed: (cartProvider.isLoading || cartProvider.items.isEmpty) ? null : () {
              Navigator.of(context).pushNamed(CheckoutScreen.routeName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            child: Ink(
              decoration: BoxDecoration(
                // ================== THAY ĐỔI GRADIENT ==================
                gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                // ===================================================
                borderRadius: BorderRadius.circular(50),
              ),
              child: Container(
                height: 48, // Chiều cao nút
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(vertical: summaryButtonPadding),
                child: cartProvider.isLoading
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    // ================== THAY ĐỔI MÀU LOADING ==================
                    child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.0)
                  // ======================================================
                )
                    : Text(
                  'Proceed to Checkout (${cartProvider.itemCount})',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Caudex',
                      fontSize: 14,
                      // ================== THAY ĐỔI MÀU CHỮ ==================
                      color: Colors.black // ĐỔI SANG ĐEN
                    // ====================================================
                  ),
                ),
              ),
            ),
          )
          // ===================================================
        ],
      ),
    )
    // ================== KẾT THÚC THAY ĐỔI ==================
        : const SizedBox.shrink();

    return Scaffold(
      // ================== THAY ĐỔI NỀN ==================
      backgroundColor: Colors.transparent,
      // ==================================================
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: mainAppBarContentHeight,
        headerPaddingHorizontal: headerPaddingHorizontal,
        headerPaddingVerticalSmall: headerPaddingVerticalSmall,
        searchBarHeight: searchBarHeight,
        onSwitchToLandingMode: () {
          if (Navigator.canPop(context)) Navigator.pop(context);
          else Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
        },
        onSearchSubmitted: (query) => _onSearchSubmittedInCart(context, query),
        onCategorySelected: (categoryId, categoryName) => _navigateToCategory(context, categoryId, categoryName),
        selectedCategoryId: null,
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: isNarrowScreen
              ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
                // ================== THAY ĐỔI FONT ==================
                child: Text('Your Cart', style: theme.textTheme.headlineSmall?.copyWith(fontFamily: 'Sixtyfour')),
                // =================================================
              ),
              Expanded(child: bodyContent),
              if (authProvider.isLoggedIn && cartProvider.items.isNotEmpty && cartProvider.error == null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
                  // ================== THAY ĐỔI FONT ==================
                  child: Text('Order Summary', style: theme.textTheme.headlineSmall?.copyWith(fontFamily: 'Sixtyfour')),
                  // =================================================
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: summaryCard,
                ),
              ],
            ],
          )
              : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
                      // ================== THAY ĐỔI FONT ==================
                      child: Text('Your Cart', style: theme.textTheme.headlineSmall?.copyWith(fontFamily: 'Sixtyfour')),
                      // =================================================
                    ),
                    Expanded(child: bodyContent),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
                      // ================== THAY ĐỔI FONT ==================
                      child: Text('Order Summary', style: theme.textTheme.headlineSmall?.copyWith(fontFamily: 'Sixtyfour')),
                      // =================================================
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: summaryCard,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, ThemeData theme, double labelFontSize, double valueFontSize, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isTotal ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: labelFontSize) : theme.textTheme.bodyMedium?.copyWith(fontSize: labelFontSize)),
          Text(value, style: isTotal ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: valueFontSize) : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, fontSize: valueFontSize)),
        ],
      ),
    );
  }
}

class AppwriteCartItemWidget extends StatelessWidget {
  final AppwriteCartItem cartItem;
  final AppwriteProduct? productDetail;
  final Function(int) onUpdateQuantity;
  final Function() onRemoveItem;

  const AppwriteCartItemWidget({
    super.key,
    required this.cartItem,
    this.productDetail,
    required this.onUpdateQuantity,
    required this.onRemoveItem,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const double imageWidth = 70.0;
    const double imageAspectRatio = 700 / 500;
    const double imageHeight = imageWidth / imageAspectRatio;

    if (productDetail == null) {
      // ========================================================
      // THAY ĐỔI: Dùng BlurredContainer thay cho Card
      // ========================================================
      return BlurredContainer(
        borderRadius: BorderRadius.circular(8),
        padding: const EdgeInsets.all(10.0),
        child: ListTile(
          // ================== THAY ĐỔI: Placeholder Sáng ==================
          leading: Container(
              width: imageWidth,
              height: imageHeight,
              color: Colors.black.withOpacity(0.05), // Nền sáng
              child: const Center(child: SizedBox(width:20, height:20, child:CircularProgressIndicator(strokeWidth: 2.0)))
          ),
          // ===========================================================
          title: const Text("Loading product information..."),
          subtitle: Text("Quantity: ${cartItem.quantity}"),
        ),
      );
      // ================== KẾT THÚC THAY ĐỔI ==================
    }

    // ========================================================
    // THAY ĐỔI: Dùng BlurredContainer thay cho Card
    // ========================================================
    return BlurredContainer(
      borderRadius: BorderRadius.circular(8),
      padding: const EdgeInsets.all(10.0),
      child: Padding(
        padding: const EdgeInsets.all(0), // Padding đã được xử lý bởi BlurredContainer
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6.0),
              child: SizedBox(
                width: imageWidth,
                height: imageHeight,
                child: (productDetail!.imageUrl != null && productDetail!.imageUrl!.isNotEmpty)
                    ? Image.network(
                    productDetail!.imageUrl!,
                    fit: BoxFit.cover,
                    // ================== THAY ĐỔI: Placeholder Sáng ==================
                    errorBuilder: (ctx, err, st) => Container(color: Colors.black.withOpacity(0.05), child: const Icon(Icons.broken_image_outlined, color: Colors.black38)))
                    : Container(color: Colors.black.withOpacity(0.05), child: const Icon(Icons.image_not_supported_outlined, color: Colors.black38)),
                // ============================================================
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(productDetail!.name, style: theme.textTheme.titleMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(productDetail!.price),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w500),
                  ),
                  if (cartItem.selectedVariant != null && cartItem.selectedVariant!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3.0),
                      // ================== THAY ĐỔI: Màu Chữ (Sáng) ==================
                      child: Text("Variant: ${cartItem.selectedVariant}", style: theme.textTheme.labelSmall), // Đổi từ Colors.grey[400]
                      // ==========================================================
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildQuantityButton(context, Icons.remove, () => onUpdateQuantity(cartItem.quantity - 1), theme),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Text(cartItem.quantity.toString(), style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                      _buildQuantityButton(context, Icons.add, () => onUpdateQuantity(cartItem.quantity + 1), theme),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error.withOpacity(0.8), size: 22),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Confirm Removal'),
                    content: Text('Are you sure you want to remove "${productDetail!.name}" from the cart?'),
                    actions: <Widget>[
                      TextButton(child: Text('Cancel', style: TextStyle(color: theme.textTheme.bodyMedium?.color)), onPressed: () => Navigator.of(ctx).pop()),
                      TextButton(child: Text('Remove', style: TextStyle(color: theme.colorScheme.error)), onPressed: () { onRemoveItem(); Navigator.of(ctx).pop(); }),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
    // ================== KẾT THÚC THAY ĐỔI ==================
  }

  Widget _buildQuantityButton(BuildContext context, IconData icon, VoidCallback onPressed, ThemeData theme) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          // ================== THAY ĐỔI STYLE NÚT (Sáng) ==================
          border: Border.all(color: theme.dividerColor), // Viền mờ
          color: Colors.white.withOpacity(0.3), // Nền trắng mờ
          // ============================================================
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 16, color: theme.iconTheme.color?.withOpacity(0.8)),
      ),
    );
  }
}