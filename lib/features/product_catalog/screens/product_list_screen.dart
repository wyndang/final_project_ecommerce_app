// lib/features/product_catalog/screens/product_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:appwrite/appwrite.dart' as aw;

import 'package:final_project/providers/product_provider.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';

class ProductListScreen extends StatefulWidget {
  final String? categoryId;
  final String? categoryName;
  final String? sectionTitle; // Ví dụ: "New Products", "Best Sellers"
  final String? searchQuery;

  const ProductListScreen({
    super.key,
    this.categoryId,
    this.categoryName,
    this.sectionTitle,
    this.searchQuery,
  });

  static const String routeName = '/product-list';

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ScrollController _scrollController = ScrollController();
  List<String> _availableBrands = []; // Dùng cho filter panel

  // Header dimensions (có thể lấy từ một file constants nếu dùng ở nhiều nơi)
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;
  final double _maxContentWidth = 1200.0; // Max width cho nội dung chính

  // Product Card Dimensions
  static const double PRODUCT_IMAGE_ASPECT_RATIO = 700 / 500; // W/H
  static const double PRODUCT_CARD_TEXT_SECTION_HEIGHT_ESTIMATE = 85.0; // Ước lượng chiều cao phần text

  @override
  void initState() {
    super.initState();
    final productProvider = Provider.of<ProductProvider>(context, listen: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Thiết lập bộ lọc ban đầu cho ProductProvider dựa trên arguments của màn hình này
      productProvider.setFilterAndSortParameters(
        categoryId: widget.categoryId,
        searchQuery: widget.searchQuery,
        sectionKey: widget.sectionTitle, // Truyền sectionTitle vào sectionKey
        initialLoad: true, // Để trigger fetchProducts nếu cần
      );
      _extractBrandsAndPriceRangeFromAllProductsInternal();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _extractBrandsAndPriceRangeFromAllProductsInternal() async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    try {
      // SỬA: Gọi đúng tên tham số `queriesFromProvider`
      final response = await appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.limit(200)]);
      final allProductsSample = (response['products'] as List<AppwriteProduct>?) ?? [];

      if (!mounted) return;

      if (allProductsSample.isEmpty) {
        productProvider.updatePriceRangeBounds(0, 50000000); // Giá trị mặc định
        if (mounted) setState(() { _availableBrands = []; });
        return;
      }

      final brands = allProductsSample.map((p) => p.brand).where((b) => b != null && b.isNotEmpty).toSet().toList();
      brands.sort();

      final prices = allProductsSample.map((p) => p.price).toList();
      double tempMinPrice = 0;
      double tempMaxPrice = 50000000; // Giữ default nếu không có sản phẩm
      if (prices.isNotEmpty) {
        tempMinPrice = prices.reduce((a, b) => a < b ? a : b);
        tempMaxPrice = prices.reduce((a, b) => a > b ? a : b);
        if (tempMinPrice >= tempMaxPrice) { // Đảm bảo max > min
          tempMaxPrice = tempMinPrice == 0 ? 50000000 : tempMinPrice + 1000000;
        }
      }

      productProvider.updatePriceRangeBounds(tempMinPrice, tempMaxPrice);
      if (mounted) setState(() { _availableBrands = brands.cast<String>(); });

    } catch (e) {
      developer.log("ProductListScreen _extractBrandsAndPriceRange Error: $e", name: "ProductListScreen");
      productProvider.updatePriceRangeBounds(0, 50000000); // Fallback
      if (mounted) setState(() { _availableBrands = []; });
    }
  }

  void _onScroll() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        productProvider.hasMoreProducts &&
        !productProvider.isLoadingMore &&
        !productProvider.isLoading) {
      productProvider.fetchProducts(); // Fetch more products
    }
  }

  Widget _buildProductCard({ required AppwriteProduct product, required TextTheme textTheme, required CardThemeData cardTheme, required ThemeData currentTheme, }) {
    final Color onCardColor = currentTheme.colorScheme.onSurface;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartP = Provider.of<CartProvider>(context, listen: false);

    return Card(
      elevation: cardTheme.elevation ?? 2.0,
      shape: cardTheme.shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            ProductDetailScreen.routeName,
            arguments: {'appwriteProductId': product.id},
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AspectRatio(
              aspectRatio: PRODUCT_IMAGE_ASPECT_RATIO,
              child: Stack(
                alignment: Alignment.topLeft,
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.grey[850],
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(10.0)),
                      child: (product.imageUrl != null && product.imageUrl!.isNotEmpty)
                          ? Image.network(
                        product.imageUrl!,
                        fit: BoxFit.cover,
                        loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2.0,
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            Center(child: Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey[600])),
                      )
                          : Center(child: Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.grey[600])),
                    ),
                  ),
                  if (product.discountTag != null && product.discountTag!.isNotEmpty)
                    Positioned(
                      top: 6, left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(color: const Color.fromRGBO(255,0,0,1), borderRadius: BorderRadius.circular(4)),
                        child: Text(product.discountTag!, style: textTheme.labelSmall?.copyWith(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  Positioned(
                    top: 6, right: 6,
                    child: Material(
                      color: Colors.black.withOpacity(0.35),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Chức năng Yêu thích chưa được cài đặt.")));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(5.0),
                          child: Icon(Icons.favorite_border, color: Colors.white.withOpacity(0.85), size: 16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0, right: 8.0, top: 8.0, bottom: 4.0),
              child: Text(
                product.name,
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 11, color: onCardColor),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0, right: 6.0, bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(product.price),
                    style: textTheme.bodyLarge?.copyWith(color: currentTheme.colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  Material(
                    color: currentTheme.colorScheme.primary.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20.0),
                    child: InkWell(
                      onTap: () async {
                        if (!authProvider.isLoggedIn || authProvider.currentUser == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để thêm vào giỏ.")));
                          Navigator.pushNamed(context, LoginScreen.routeName);
                          return;
                        }
                        try {
                          await cartP.addItem(
                            userId: authProvider.currentUser!.$id,
                            appwriteProductId: product.id,
                          );
                          if(mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} đã được thêm vào giỏ!'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        } catch (e) {
                          if(mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Lỗi thêm vào giỏ: ${e.toString().substring(0, math.min(e.toString().length, 100))}")),
                            );
                          }
                        }
                      },
                      borderRadius: BorderRadius.circular(20.0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        child: Icon(Icons.add_shopping_cart_outlined, color: Colors.white.withOpacity(0.9), size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterAndSortPanel(ThemeData theme, ProductProvider productProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Sắp xếp", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: productProvider.currentSortOrder,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: 'name_asc', child: Text("Tên: A-Z", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'name_desc', child: Text("Tên: Z-A", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'price_asc', child: Text("Giá: Tăng dần", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'price_desc', child: Text("Giá: Giảm dần", style: theme.textTheme.bodyMedium)),
            ],
            onChanged: (value) {
              if (value != null) {
                productProvider.setFilterAndSortParameters(sortOrder: value);
              }
            },
          ),
          const SizedBox(height: 20),
          Text("Lọc theo Thương hiệu", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 4),
          if (_availableBrands.isEmpty && !productProvider.isLoading) const Padding(padding: EdgeInsets.symmetric(vertical: 8.0), child: Text("Không có thương hiệu nào.", style: TextStyle(color: Colors.grey))),
          if (productProvider.isLoading && _availableBrands.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang tải thương hiệu...", style: TextStyle(color: Colors.grey))),
          ..._availableBrands.map((brand) => CheckboxListTile(
            title: Text(brand, style: theme.textTheme.bodyMedium),
            value: productProvider.selectedBrands.contains(brand),
            onChanged: (bool? value) {
              List<String> updatedBrands = List.from(productProvider.selectedBrands);
              if (value == true) updatedBrands.add(brand);
              else updatedBrands.remove(brand);
              productProvider.setFilterAndSortParameters(brands: updatedBrands);
            },
            controlAffinity: ListTileControlAffinity.leading, dense: true, contentPadding: EdgeInsets.zero,
          )),
          const SizedBox(height: 20),
          Text("Lọc theo Giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          Text(
            "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(productProvider.currentPriceRange.start)} đ - "
                "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(productProvider.currentPriceRange.end)} đ",
            style: theme.textTheme.bodyMedium,
          ),
          if (productProvider.minPossiblePrice < productProvider.maxPossiblePrice)
            RangeSlider(
              values: productProvider.currentPriceRange,
              min: productProvider.minPossiblePrice,
              max: productProvider.maxPossiblePrice,
              divisions: (productProvider.maxPossiblePrice > productProvider.minPossiblePrice && (productProvider.maxPossiblePrice - productProvider.minPossiblePrice) > 100000) ? 100 : null,
              labels: RangeLabels(
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(productProvider.currentPriceRange.start.round()),
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(productProvider.currentPriceRange.end.round()),
              ),
              onChanged: (RangeValues values) => productProvider.setFilterAndSortParameters(priceRange: values),
            )
          else if (!productProvider.isLoading)
            Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang cập nhật khoảng giá...", style: TextStyle(color: Colors.grey))),
          const SizedBox(height: 20),
          Text("Lọc theo Đánh giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              int starValue = index + 1;
              return IconButton(
                icon: Icon(
                  starValue <= productProvider.selectedRating ? Icons.star : Icons.star_border,
                  color: starValue <= productProvider.selectedRating ? Colors.amber : theme.iconTheme.color?.withOpacity(0.7),
                  size: 24,
                ),
                onPressed: () {
                  double newRating = (productProvider.selectedRating == starValue.toDouble()) ? 0 : starValue.toDouble();
                  productProvider.setFilterAndSortParameters(rating: newRating);
                },
              );
            }),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              productProvider.setFilterAndSortParameters(
                brands: [],
                priceRange: RangeValues(productProvider.minPossiblePrice, productProvider.maxPossiblePrice),
                rating: 0,
                sortOrder: 'name_asc',
                categoryId: productProvider.activeCategoryId,
                searchQuery: productProvider.activeSearchQuery,
                sectionKey: productProvider.activeSectionKey,
              );
            },
            child: const Text("Xóa bộ lọc"),
            style: theme.elevatedButtonTheme.style?.copyWith(
              backgroundColor: MaterialStateProperty.all(theme.colorScheme.surface.withOpacity(0.8)),
              foregroundColor: MaterialStateProperty.all(theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  void _showMobileFilterDialog(BuildContext context, ThemeData theme, ProductProvider productProvider) {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => DraggableScrollableSheet(
        expand: false, initialChildSize: 0.85, minChildSize: 0.5, maxChildSize: 0.95,
        builder: (_, controller) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(width: 40, height: 5, margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(10))),
              Text("Lọc & Sắp xếp", style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Expanded(child: SingleChildScrollView(controller: controller, child: _buildFilterAndSortPanel(theme, productProvider))),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Xem kết quả"),
                style: theme.elevatedButtonTheme.style?.copyWith(minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductGridView(List<AppwriteProduct> products, ThemeData theme, bool isWebView, double filterPanelWidthIfWeb, ProductProvider productProvider) {
    if (productProvider.isLoading && products.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator()));
    }
    if (products.isEmpty && !productProvider.isLoading && !productProvider.isLoadingMore) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Text("Không tìm thấy sản phẩm nào.", style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[500]), textAlign: TextAlign.center),
        ),
      );
    }

    double screenWidth = MediaQuery.of(context).size.width;
    double availableWidthForGrid = screenWidth;
    double currentMaxContentWidth = _maxContentWidth;

    if (isWebView) {
      availableWidthForGrid = math.min(screenWidth, currentMaxContentWidth) - filterPanelWidthIfWeb - (_headerPaddingHorizontal * 2) - 20;
    } else {
      availableWidthForGrid = math.min(screenWidth, currentMaxContentWidth) - (_headerPaddingHorizontal * 2);
    }

    int crossAxisCount = (availableWidthForGrid / 180).floor().clamp(2, 5);
    if (isWebView) {
      if (availableWidthForGrid > 900) crossAxisCount = 4;
      else if (availableWidthForGrid > 600) crossAxisCount = 3;
      else crossAxisCount = 2;
    } else {
      crossAxisCount = 2;
    }

    double cardSpacing = 10.0;
    double cardWidth = (availableWidthForGrid - (crossAxisCount - 1) * cardSpacing) / crossAxisCount;
    double imageHeight = cardWidth / PRODUCT_IMAGE_ASPECT_RATIO;
    double totalCardHeight = imageHeight + PRODUCT_CARD_TEXT_SECTION_HEIGHT_ESTIMATE;
    double childAspectRatio = cardWidth / totalCardHeight;

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(10.0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: cardSpacing,
        mainAxisSpacing: cardSpacing,
        childAspectRatio: childAspectRatio.clamp(0.6, 0.9),
      ),
      itemCount: products.length + (productProvider.isLoadingMore ? 1 : 0),
      itemBuilder: (BuildContext context, int index) {
        if (index == products.length && productProvider.isLoadingMore) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2.0));
        }
        if (index >= products.length) return const SizedBox.shrink();
        return _buildProductCard(
          product: products[index], textTheme: theme.textTheme,
          cardTheme: theme.cardTheme, currentTheme: theme,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final productProvider = Provider.of<ProductProvider>(context);

    String screenTitle = "Sản phẩm";
    if (widget.categoryName != null && widget.categoryName!.isNotEmpty) {
      screenTitle = widget.categoryName!;
    } else if (productProvider.activeSectionKey != null) {
      if (productProvider.activeSectionKey == "New Products") screenTitle = "Sản phẩm mới";
      else if (productProvider.activeSectionKey == "Best Sellers") screenTitle = "Sản phẩm bán chạy";
      else if (productProvider.activeSectionKey == "Promotional Products") screenTitle = "Sản phẩm khuyến mãi";
    } else if (productProvider.activeSearchQuery != null && productProvider.activeSearchQuery!.isNotEmpty) {
      screenTitle = "Kết quả cho: '${productProvider.activeSearchQuery}'";
    }

    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: (query) {
        productProvider.setFilterAndSortParameters(searchQuery: query, categoryId: null, sectionKey: null);
      },
    );

    return Scaffold(
      appBar: commonHeader,
      body: LayoutBuilder(
        builder: (context, constraints) {
          bool isWebView = constraints.maxWidth > 800;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isWebView)
                Container(
                  width: 280,
                  padding: const EdgeInsets.all(12.0),
                  margin: const EdgeInsets.only(top: 10, left:10, bottom:10),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color?.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
                  ),
                  child: _buildFilterAndSortPanel(theme, productProvider),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                          top: 16.0,
                          bottom: 8.0,
                          left: isWebView? 16.0 :_headerPaddingHorizontal + 6,
                          right: _headerPaddingHorizontal + 6
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(screenTitle, style: textTheme.headlineSmall?.copyWith(fontSize: 18), overflow: TextOverflow.ellipsis)),
                          if (!isWebView)
                            TextButton.icon(
                              onPressed: () => _showMobileFilterDialog(context, theme, productProvider),
                              icon: Icon(Icons.filter_list_alt, size: 18, color: theme.colorScheme.onBackground.withOpacity(0.8)),
                              label: Text("Lọc & Sắp xếp", style: textTheme.labelSmall?.copyWith(color: theme.colorScheme.onBackground.withOpacity(0.8))),
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _buildProductGridView(
                        productProvider.products,
                        theme,
                        isWebView,
                        isWebView ? 280 + 12 : 0, // filterPanelWidthIfWeb
                        productProvider,
                      ),
                    ),
                    if (!productProvider.hasMoreProducts && productProvider.products.isNotEmpty && !productProvider.isLoading && !productProvider.isLoadingMore)
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: Text("Đã hiển thị tất cả sản phẩm.", style: TextStyle(color: Colors.grey))),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
