// final_project/lib/features/cart/screens/cart_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/checkout/screens/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  static const routeName = '/cart';

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  // Define a maximum width for the content area
  final double _maxContentWidth = 700.0; // You can adjust this value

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

  void _onCategorySelectedInCart(BuildContext context, String categoryId, String categoryName) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => LandingScreen(initialCategoryId: categoryId, initialCategoryName: categoryName),
      ), (route) => route.isFirst,
    );
  }

  void _onSearchSubmittedInCart(BuildContext context, String query) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LandingScreen(initialSearchQuery: query)),
          (route) => route.isFirst,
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
    const double categoriesHeaderSectionHeight = 120;
    const double categoryTitlePaddingTop = 10;
    const double categoryTitlePaddingBottom = 6.0;
    const double categoryIconRadius = 20;
    const double categoryIconSize = 27.0;
    const double categoryTextFontSize = 9.5;
    const double categoryListHeight = (24.0 * 2) + 9.5 + 4.0 + 8.0;

    Widget bodyContent;

    if (!authProvider.isLoggedIn) {
      bodyContent = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.login_rounded, size: 60, color: theme.colorScheme.onSurface.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text("Vui lòng đăng nhập để xem giỏ hàng của bạn.", style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                child: const Text("Đăng nhập ngay"),
              )
            ],
          ),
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
                Text("Lỗi tải giỏ hàng: ${cartProvider.error}", textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 10),
                ElevatedButton(onPressed: _refreshCart, child: const Text("Thử lại"))
              ],
            ),
          ));
    } else if (cartProvider.items.isEmpty) {
      bodyContent = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_cart_outlined, size: 80, color: theme.colorScheme.onSurface.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text('Giỏ hàng của bạn đang trống!', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
              const SizedBox(height: 8),
              Text('Hãy khám phá và thêm sản phẩm vào giỏ nhé.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
                style: theme.elevatedButtonTheme.style?.copyWith(padding: MaterialStateProperty.all(const EdgeInsets.symmetric(horizontal: 30, vertical: 12))),
                child: const Text('Khám phá sản phẩm'),
              )
            ],
          ),
        ),
      );
    } else {
      // ListView for cart items, constrained in width
      bodyContent = ListView.builder(
        padding: EdgeInsets.zero, // Padding will be handled by the parent Container
        shrinkWrap: true, // Important for ListView inside Column/SliverToBoxAdapter
        physics: const NeverScrollableScrollPhysics(), // Scrolling handled by CustomScrollView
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
      );
    }

    final categoriesSliverContent = CategoriesHeaderSliver(
      categoriesHeaderSectionHeight: categoriesHeaderSectionHeight,
      onCategorySelected: (categoryId, categoryName) => _onCategorySelectedInCart(context, categoryId, categoryName),
      // activeCategoryIdInGridMode: null, // <<<< DÒNG CŨ BỊ LỖI
      // isShowingProductGrid: false,      // <<<< DÒNG CŨ BỊ LỖI
      selectedCategoryId: null, // <<<< THAY THẾ: CartScreen không có category nào được chọn sẵn ở header
      headerPaddingHorizontal: headerPaddingHorizontal,
      categoryTitlePaddingTop: categoryTitlePaddingTop,
      categoryTitlePaddingBottom: categoryTitlePaddingBottom,
      categoryIconRadius: categoryIconRadius,
      categoryIconSize: categoryIconSize,
      categoryTextFontSize: categoryTextFontSize,
      categoryListHeight: categoryListHeight,
    );

    return Scaffold(
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: mainAppBarContentHeight,
        headerPaddingHorizontal: headerPaddingHorizontal,
        headerPaddingVerticalSmall: headerPaddingVerticalSmall,
        searchBarHeight: searchBarHeight,
        onSwitchToLandingMode: () {
          if (Navigator.canPop(context)) Navigator.pop(context);
          else Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
        },
        onCartPressed: () { /* Đang ở màn hình giỏ hàng */ },
        onSearchSubmitted: (query) => _onSearchSubmittedInCart(context, query),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshCart,
        child: CustomScrollView(
          slivers: <Widget>[
            if (categoriesHeaderSectionHeight > 0)
              SliverToBoxAdapter(child: categoriesSliverContent),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                child: Center( // Center the title
                  child: ConstrainedBox( // Constrain its width
                    constraints: BoxConstraints(maxWidth: _maxContentWidth),
                    child: SizedBox(
                        width: double.infinity, // Make Text take constrained width
                        child: Text('Giỏ hàng của bạn', style: theme.textTheme.headlineSmall)),
                  ),
                ),
              ),
            ),

            // Cart items list, centered and with max width
            SliverToBoxAdapter(
              child: Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: _maxContentWidth),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0), // Padding for the list items
                  child: bodyContent, // This is now a ListView or status widget
                ),
              ),
            ),

            // Order summary, centered and with max width
            if (authProvider.isLoggedIn && cartProvider.items.isNotEmpty && cartProvider.error == null)
              SliverToBoxAdapter(
                child: Center(
                  child: Container(
                    constraints: BoxConstraints(maxWidth: _maxContentWidth),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Tóm tắt đơn hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                            const SizedBox(height: 12),
                            _buildSummaryRow('Tổng tiền hàng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.totalAmount), theme),
                            _buildSummaryRow('Thuế ước tính (5%):', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.estimatedTax), theme),
                            _buildSummaryRow('Phí vận chuyển:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.estimatedShipping), theme),
                            const Divider(height: 24, thickness: 0.5),
                            _buildSummaryRow('Tổng cộng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(cartProvider.finalTotal), theme, isTotal: true),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              onPressed: (cartProvider.isLoading || cartProvider.items.isEmpty) ? null : () {
                                Navigator.of(context).pushNamed(CheckoutScreen.routeName);
                              },
                              style: theme.elevatedButtonTheme.style?.copyWith(
                                padding: MaterialStateProperty.all(const EdgeInsets.symmetric(vertical: 14)),
                                backgroundColor: MaterialStateProperty.resolveWith<Color?>(
                                      (Set<MaterialState> states) {
                                    if (states.contains(MaterialState.disabled)) return Colors.grey[700];
                                    return theme.colorScheme.primary;
                                  },
                                ),
                                foregroundColor: MaterialStateProperty.all(theme.colorScheme.onPrimary),
                              ),
                              child: cartProvider.isLoading
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.0))
                                  : Text('Tiến hành Thanh toán (${cartProvider.itemCount})'),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 30)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, ThemeData theme, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isTotal ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 15) : theme.textTheme.bodyMedium?.copyWith(fontSize: 13)),
          Text(value, style: isTotal ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: 16) : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, fontSize: 14)),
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
    const double imageAspectRatio = 700 / 500; // 1.4
    const double imageHeight = imageWidth / imageAspectRatio; // Should be 50.0

    if (productDetail == null) {
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: ListTile(
          leading: Container(width: imageWidth, height: imageHeight, color: Colors.grey[800], child: const Center(child: SizedBox(width:20, height:20, child:CircularProgressIndicator(strokeWidth: 2.0)))),
          title: const Text("Đang tải thông tin sản phẩm..."),
          subtitle: Text("Số lượng: ${cartItem.quantity}"),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6.0),
              child: SizedBox(
                width: imageWidth,
                height: imageHeight, // Use calculated height
                child: (productDetail!.imageUrl != null && productDetail!.imageUrl!.isNotEmpty)
                    ? Image.network(
                    productDetail!.imageUrl!,
                    fit: BoxFit.cover, // BoxFit.cover can work well with correct aspect ratio
                    errorBuilder: (ctx, err, st) => Container(color: Colors.grey[800], child: const Icon(Icons.broken_image_outlined, color: Colors.grey)))
                    : Container(color: Colors.grey[800], child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey)),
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
                      child: Text("Phiên bản: ${cartItem.selectedVariant}", style: theme.textTheme.labelSmall?.copyWith(color: Colors.grey[400])),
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
                    title: const Text('Xác nhận xóa'),
                    content: Text('Bạn có chắc muốn xóa "${productDetail!.name}" khỏi giỏ hàng?'),
                    actions: <Widget>[
                      TextButton(child: Text('Hủy', style: TextStyle(color: theme.textTheme.bodyMedium?.color)), onPressed: () => Navigator.of(ctx).pop()),
                      TextButton(child: Text('Xóa', style: TextStyle(color: theme.colorScheme.error)), onPressed: () { onRemoveItem(); Navigator.of(ctx).pop(); }),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityButton(BuildContext context, IconData icon, VoidCallback onPressed, ThemeData theme) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          border: Border.all(color: theme.dividerColor.withOpacity(0.7)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 16, color: theme.iconTheme.color?.withOpacity(0.8)),
      ),
    );
  }
}