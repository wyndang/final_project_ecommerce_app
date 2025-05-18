// lib/features/home/screens/landing_screen.dart
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:final_project/providers/chat_provider.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/product_provider.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/orders/screens/order_history_screen.dart';
import 'package:final_project/features/support/screens/support_chat_screen.dart'; // << THÊM IMPORT NÀY
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

// Define a breakpoint for when to switch to bottom navigation
const double kMobileLayoutBreakpoint = 768.0;

class LandingScreen extends StatefulWidget {
  static const String routeName = '/';

  final String? initialSearchQuery;
  final String? initialCategoryId;
  final String? initialCategoryName;
  final int initialMobileTabIndex;

  const LandingScreen({
    super.key,
    this.initialSearchQuery,
    this.initialCategoryId,
    this.initialCategoryName,
    this.initialMobileTabIndex = 0,
  });

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final double _maxContentWidth = 1200.0;
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;
  final double _categoriesSectionHeight = 120;
  final double _categoryTitlePaddingTop = 10;
  final double _categoryTitlePaddingBottom = 6.0;
  final double _categoryIconRadius = 20;
  final double _categoryIconSize = 27.0;
  final double _categoryTextFontSize = 9.5;
  final double _categoryListHeight = (24.0 * 2) + 9.5 + 4.0 + 8.0;

  late AppwriteService _appwriteService;
  bool _isLoadingHomepageProducts = true;
  List<AppwriteProduct> _carouselProducts = [];
  List<AppwriteProduct> _newProducts = [];
  List<AppwriteProduct> _bestSellerProducts = [];
  List<AppwriteProduct> _promotionalProducts = [];
  int _currentCarouselIndex = 0;

  bool _isShowingProductGrid = false;
  String? _currentGridTitleForDisplay = "Sản phẩm";
  String? _currentlySelectedCategoryIdOnLanding;

  List<String> _availableBrands = [];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();

  final List<String> imgListPlaceholder = [
    'https://via.placeholder.com/800x400/1A1A1A/FFFFFF?Text=Ưu+Đãi+PC',
    'https://via.placeholder.com/800x400/222222/FFFFFF?Text=Linh+Kiện+Giá+Tốt',
    'https://via.placeholder.com/800x350/101010/FFFFFF?Text=Phụ+Kiện+Gaming',
  ];
  static const double PRODUCT_IMAGE_ASPECT_RATIO = 700 / 500;
  static const double PRODUCT_CARD_TEXT_SECTION_HEIGHT_ESTIMATE = 85.0;
  final double _productCardHeightForHorizontalList = 280;
  final double _spacingAfterHeader = 10.0;

  int _currentMobileTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    _currentMobileTabIndex = widget.initialMobileTabIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialSearchQuery == null && widget.initialCategoryId == null && _currentMobileTabIndex == 0) {
        productProvider.setFilterAndSortParameters(initialLoad: true);
      }
      _loadAllInitialData();

      if (widget.initialSearchQuery != null && widget.initialSearchQuery!.isNotEmpty) {
        _switchToProductGridMode(searchQuery: widget.initialSearchQuery);
      } else if (widget.initialCategoryId != null && widget.initialCategoryName != null) {
        _switchToProductGridMode(categoryId: widget.initialCategoryId, categoryName: widget.initialCategoryName);
      }
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    if (_isShowingProductGrid && _currentMobileTabIndex == 0 &&
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        productProvider.hasMoreProducts &&
        !productProvider.isLoadingMore &&
        !productProvider.isLoading) {
      productProvider.fetchProducts();
      developer.log("LandingScreen (Grid View): Reached end of scroll, fetching more products.", name: "LandingScreen.Pagination");
    }
  }

  Future<void> _loadAllInitialData() async {
    if (!mounted) return;
    setState(() { _isLoadingHomepageProducts = true; });
    try {
      await Future.wait([
        _loadHomepageProductsInternal(),
        _extractBrandsAndPriceRangeFromAllProductsInternal(),
      ]);
    } catch (e) {
      developer.log("LandingScreen: Lỗi tải dữ liệu ban đầu: $e", name: "LandingScreen.Error");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi tải dữ liệu: ${e.toString().substring(0, math.min(e.toString().length, 100))}")));
    }
    if (mounted) {
      setState(() { _isLoadingHomepageProducts = false; });
    }
  }

  Future<void> _loadHomepageProductsInternal() async {
    final results = await Future.wait([
      _appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.limit(5), aw.Query.orderDesc('\$createdAt')]),
      _appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.equal('isNew', true), aw.Query.limit(10), aw.Query.orderDesc('\$createdAt')]),
      _appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.equal('isBestSeller', true), aw.Query.limit(10), aw.Query.orderDesc('rating')]),
      _appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.equal('isPromotional', true), aw.Query.greaterThan('discountPercentage', 0), aw.Query.limit(10), aw.Query.orderDesc('discountPercentage')]),
    ]);
    if (mounted) {
      setState(() {
        _carouselProducts = (results[0]['products'] as List<AppwriteProduct>?) ?? [];
        _newProducts = (results[1]['products'] as List<AppwriteProduct>?) ?? [];
        _bestSellerProducts = (results[2]['products'] as List<AppwriteProduct>?) ?? [];
        _promotionalProducts = (results[3]['products'] as List<AppwriteProduct>?) ?? [];
      });
    }
  }

  Future<void> _extractBrandsAndPriceRangeFromAllProductsInternal() async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    try {
      final response = await _appwriteService.getProductsWithTotal(queriesFromProvider: [aw.Query.limit(200)]);
      final allProductsSample = (response['products'] as List<AppwriteProduct>?) ?? [];

      if (!mounted) return;

      if (allProductsSample.isEmpty) {
        productProvider.updatePriceRangeBounds(0, 50000000);
        if (mounted) setState(() { _availableBrands = []; });
        return;
      }

      final brands = allProductsSample.map((p) => p.brand).where((b) => b != null && b.isNotEmpty).toSet().toList();
      brands.sort();

      final prices = allProductsSample.map((p) => p.price).toList();
      double tempMinPrice = 0;
      double tempMaxPrice = 50000000;
      if (prices.isNotEmpty) {
        tempMinPrice = prices.reduce((a, b) => a < b ? a : b);
        tempMaxPrice = prices.reduce((a, b) => a > b ? a : b);
        if (tempMinPrice >= tempMaxPrice) {
          tempMaxPrice = tempMinPrice == 0 ? 50000000 : tempMinPrice + 1000000;
        }
      }

      productProvider.updatePriceRangeBounds(tempMinPrice, tempMaxPrice);
      if (mounted) setState(() { _availableBrands = brands.cast<String>(); });

    } catch (e) {
      developer.log("LandingScreen: Lỗi extractBrandsAndPriceRange: $e", name: "LandingScreen.Error");
      productProvider.updatePriceRangeBounds(0, 50000000);
      if (mounted) setState(() { _availableBrands = []; });
    }
  }

  void _switchToProductGridMode({String? categoryId, String? categoryName, String? searchQuery, String? sectionKey}) {
    if (!mounted) return;
    final productProvider = Provider.of<ProductProvider>(context, listen: false);

    String title = "Tất cả Sản phẩm";
    if (searchQuery != null && searchQuery.isNotEmpty) {
      title = "Kết quả cho: '$searchQuery'";
    } else if (categoryId != null && categoryName != null && categoryId != 'cat0') {
      title = categoryName;
    } else if (sectionKey != null) {
      if (sectionKey == "New Products") title = "Sản phẩm mới";
      else if (sectionKey == "Best Sellers") title = "Sản phẩm bán chạy";
      else if (sectionKey == "Promotional Products") title = "Sản phẩm khuyến mãi";
    }

    if (mounted) {
      setState(() {
        _isShowingProductGrid = true;
        _currentGridTitleForDisplay = title;
        _currentlySelectedCategoryIdOnLanding = categoryId ?? sectionKey;
        _currentMobileTabIndex = 0;
      });
    }

    productProvider.setFilterAndSortParameters(
      categoryId: categoryId,
      searchQuery: searchQuery,
      sectionKey: sectionKey,
      brands: [],
      priceRange: RangeValues(productProvider.minPossiblePrice, productProvider.maxPossiblePrice),
      rating: 0,
      sortOrder: 'name_asc',
    );
  }

  void _switchToLandingMode() {
    if (!mounted) return;
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    if (mounted) {
      setState(() {
        _isShowingProductGrid = false;
        _currentGridTitleForDisplay = null;
        _currentlySelectedCategoryIdOnLanding = null;
        _currentMobileTabIndex = 0;
      });
    }
    productProvider.setFilterAndSortParameters(
      categoryId: null,
      searchQuery: null,
      sectionKey: null,
      brands: [],
      priceRange: RangeValues(productProvider.minPossiblePrice, productProvider.maxPossiblePrice),
      rating: 0,
      sortOrder: 'name_asc',
      initialLoad: true,
    );
  }

  Widget _buildProductCardImage(AppwriteProduct product) {
    if (product.imageUrl == null || product.imageUrl!.isEmpty) {
      return Center(child: Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.grey[600]));
    }
    bool isFullUrl = product.imageUrl!.startsWith('http://') || product.imageUrl!.startsWith('https://');
    String displayImageUrl = isFullUrl ? product.imageUrl! : _appwriteService.getProductImageViewUrl(product.imageUrl!);
    return Image.network(
        displayImageUrl,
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
        errorBuilder: (context, error, stackTrace) {
          developer.log("Error loading image for product ${product.id} from URL $displayImageUrl: $error", name: "LandingScreen.ImageError");
          return Center(child: Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey[600]));
        }
    );
  }

  Widget _buildProductCard({ required AppwriteProduct product, required TextTheme textTheme, required CardThemeData cardTheme, required ThemeData currentTheme, bool isAdminView = false}) {
    final Color onCardColor = currentTheme.colorScheme.onSurface;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartP = Provider.of<CartProvider>(context, listen: false);
    double displayPrice = product.price;
    bool isOnSale = product.isPromotional && product.discountPercentage > 0 && product.discountPercentage <= 50;
    if (isOnSale) {
      displayPrice = product.price * (1 - product.discountPercentage / 100);
    }
    return Card(
      elevation: cardTheme.elevation ?? 2.0,
      shape: cardTheme.shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            ProductDetailScreen.routeName,
            arguments: {'appwriteProductId': product.id, 'isAdminView': isAdminView},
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
                      child: _buildProductCardImage(product),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(displayPrice),
                        style: textTheme.bodyLarge?.copyWith(color: currentTheme.colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      if (isOnSale && product.price > displayPrice)
                        Text(
                          NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(product.price),
                          style: textTheme.labelSmall?.copyWith(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey[500],
                            fontSize: 9.5,
                          ),
                        ),
                    ],
                  ),
                  if (!isAdminView)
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

  Widget _buildHorizontalProductSection({ required String titleKey, required String displayTitle, required List<AppwriteProduct> productsToList, required TextTheme textTheme, required CardThemeData cardTheme, required ThemeData currentTheme, }) {
    if (_isLoadingHomepageProducts && productsToList.isEmpty) {
      return SizedBox(height: _productCardHeightForHorizontalList + 20, child: const Center(child: CircularProgressIndicator()));
    }
    if (productsToList.isEmpty && !_isLoadingHomepageProducts) {
      if (titleKey == "Promotional Products") {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20.0),
          child: Center(child: Text("Hiện chưa có sản phẩm nào trong mục '$displayTitle'.", style: TextStyle(color: Colors.grey[600]))),
        );
      }
      return const SizedBox.shrink();
    }
    double screenWidth = MediaQuery.of(context).size.width;
    int desiredVisibleCards = screenWidth < 600 ? 2 : (screenWidth < 900 ? 3 : (screenWidth < 1200 ? 4 : 5));
    double availableWidth = math.min(screenWidth, _maxContentWidth) - (_headerPaddingHorizontal -4) * 2;
    double totalCardMargin = (desiredVisibleCards - 1) * 8.0;
    double calculatedCardWidth = (availableWidth - totalCardMargin) / desiredVisibleCards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(_headerPaddingHorizontal, 16.0, _headerPaddingHorizontal, 4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(displayTitle, style: textTheme.titleLarge?.copyWith(fontSize: 14.5)),
              const SizedBox(width: 8),
              if (productsToList.isNotEmpty)
                TextButton(
                  onPressed: () => _switchToProductGridMode(sectionKey: titleKey),
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 18),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.centerLeft
                  ),
                  child: Text("Xem tất cả", style: TextStyle(decoration: TextDecoration.underline, color: Colors.grey[400], fontSize: 10)),
                ),
            ],
          ),
        ),
        SizedBox(
          height: _productCardHeightForHorizontalList,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: productsToList.length,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal - 2, vertical: 8.0),
            itemBuilder: (context, index) {
              return Container(
                width: calculatedCardWidth.clamp(170.0, 230.0),
                margin: EdgeInsets.only(right: (index == productsToList.length - 1) ? 0 : 8.0),
                child: _buildProductCard(
                  product: productsToList[index],
                  textTheme: textTheme,
                  cardTheme: cardTheme,
                  currentTheme: currentTheme,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildImageCarouselSection(ThemeData theme) {
    if (_isLoadingHomepageProducts && _carouselProducts.isEmpty) {
      return Container(
        height: 220 + 8 + 16,
        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    final List<Widget> carouselImageWidgets;
    final itemsForDots = _carouselProducts.isNotEmpty ? _carouselProducts : imgListPlaceholder;

    if (_carouselProducts.isNotEmpty) {
      carouselImageWidgets = _carouselProducts.map((product) {
        String imageUrl = imgListPlaceholder[0];
        if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
          bool isFullUrl = product.imageUrl!.startsWith('http://') || product.imageUrl!.startsWith('https://');
          imageUrl = isFullUrl ? product.imageUrl! : _appwriteService.getProductImageViewUrl(product.imageUrl!);
        }
        return InkWell(
            onTap: () => Navigator.pushNamed(context, ProductDetailScreen.routeName, arguments: {'appwriteProductId': product.id}),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 5.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.0),
                image: DecorationImage(
                  image: NetworkImage(imageUrl),
                  fit: BoxFit.fitHeight,
                  colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.2), BlendMode.darken),
                  onError: (exception, stackTrace) {
                    developer.log("Carousel Image Error: $imageUrl, $exception", name:"LandingScreen.Carousel");
                  },
                ),
              ),
              child: Stack(children: [
                Positioned(
                  bottom: 10, left: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.black.withOpacity(0.0), Colors.black.withOpacity(0.7)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12.0))
                    ),
                    child: Text(product.name, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500, shadows: [Shadow(blurRadius: 3.0, color: Colors.black.withOpacity(0.6))]), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  ),
                ),
              ],
              ),
            )
        );
      }).toList();
    } else {
      carouselImageWidgets = imgListPlaceholder.map((imgUrl) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 5.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.0),
          image: DecorationImage(image: NetworkImage(imgUrl), fit: BoxFit.fitHeight),
        ),
      )).toList();
    }
    return Column(
      children: [
        CarouselSlider(
          items: carouselImageWidgets,
          options: CarouselOptions(
              height: 220, autoPlay: true, autoPlayInterval: const Duration(seconds: 4),
              aspectRatio: 16 / 8, viewportFraction: 0.85,
              enlargeCenterPage: true, enlargeFactor: 0.2,
              onPageChanged: (index, reason) {
                if (mounted) setState(() => _currentCarouselIndex = index);
              }
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: itemsForDots.asMap().entries.map((entry) {
            return Container(
              width: _currentCarouselIndex == entry.key ? 9.0 : 7.0,
              height: _currentCarouselIndex == entry.key ? 9.0 : 7.0,
              margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 3.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (theme.colorScheme.onBackground).withOpacity(_currentCarouselIndex == entry.key ? 0.9 : 0.4),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
      ],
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
          if (_availableBrands.isEmpty && !_isLoadingHomepageProducts) const Padding(padding: EdgeInsets.symmetric(vertical: 8.0), child: Text("Không có thương hiệu nào.", style: TextStyle(color: Colors.grey))),
          if (_isLoadingHomepageProducts && _availableBrands.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang tải thương hiệu...", style: TextStyle(color: Colors.grey))),
          Wrap(
            spacing: 8.0,
            runSpacing: 0.0,
            children: _availableBrands.map((brand) => SizedBox(
              width: 220,
              child: CheckboxListTile(
                title: Text(brand, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
                value: productProvider.selectedBrands.contains(brand),
                onChanged: (bool? value) {
                  List<String> updatedBrands = List.from(productProvider.selectedBrands);
                  if (value == true) updatedBrands.add(brand);
                  else updatedBrands.remove(brand);
                  productProvider.setFilterAndSortParameters(brands: updatedBrands);
                },
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: theme.colorScheme.primary,
              ),
            )).toList(),
          ),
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
              activeColor: theme.colorScheme.primary,
              inactiveColor: theme.colorScheme.primary.withOpacity(0.3),
            )
          else if (!_isLoadingHomepageProducts)
            Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang cập nhật khoảng giá...", style: TextStyle(color: Colors.grey))),
          const SizedBox(height: 20),
          Text("Lọc theo Đánh giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              int starValue = index + 1;
              return IconButton(
                icon: Icon(
                  starValue <= productProvider.selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: starValue <= productProvider.selectedRating ? Colors.amberAccent.shade700 : theme.iconTheme.color?.withOpacity(0.7),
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

  void _showMobileFilterDialog(ThemeData theme, ProductProvider productProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(10)),
              ),
              Text("Lọc & Sắp xếp", style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  child: _buildFilterAndSortPanel(theme, productProvider),
                ),
              ),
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

  // **** START: Definition of _buildSliverHomepageContent ****
  List<Widget> _buildSliverHomepageContent(ThemeData currentTheme, TextTheme textTheme, CardThemeData cardTheme) {
    return [
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal),
            child: _buildImageCarouselSection(currentTheme),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildHorizontalProductSection(
              titleKey: "Promotional Products",
              displayTitle: "Sản phẩm Khuyến mãi",
              productsToList: _promotionalProducts,
              textTheme: textTheme,
              cardTheme: cardTheme,
              currentTheme: currentTheme,
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildHorizontalProductSection(
              titleKey: "New Products",
              displayTitle: "Sản phẩm mới",
              productsToList: _newProducts,
              textTheme: textTheme,
              cardTheme: cardTheme,
              currentTheme: currentTheme,
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildHorizontalProductSection(
              titleKey: "Best Sellers",
              displayTitle: "Sản phẩm bán chạy",
              productsToList: _bestSellerProducts,
              textTheme: textTheme,
              cardTheme: cardTheme,
              currentTheme: currentTheme,
            ),
          ),
        ),
      ),
    ];
  }
  // **** END: Definition of _buildSliverHomepageContent ****

  // **** START: Definition of _buildProductGridContent ****
  Widget _buildProductGridContent(ThemeData theme, TextTheme textTheme, CardThemeData cardTheme, ProductProvider productProvider) {
    bool isWebView = MediaQuery.of(context).size.width > kMobileLayoutBreakpoint;
    return Center(
      child: Container(
        constraints: BoxConstraints(maxWidth: _maxContentWidth),
        padding: EdgeInsets.symmetric(horizontal: _headerPaddingHorizontal, vertical: 10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isWebView)
              Container(
                width: 260,
                margin: const EdgeInsets.only(right: 16.0),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color?.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
                ),
                child: SingleChildScrollView(child: _buildFilterAndSortPanel(theme, productProvider)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.0, left: isWebView ? 4.0 : 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _currentGridTitleForDisplay ?? "Sản phẩm",
                            style: textTheme.headlineSmall?.copyWith(fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isWebView)
                          TextButton.icon(
                            onPressed: () => _showMobileFilterDialog(theme, productProvider),
                            icon: Icon(Icons.filter_list_alt, size: 18, color: theme.colorScheme.onBackground.withOpacity(0.8)),
                            label: Text("Lọc & Sắp xếp", style: textTheme.labelSmall?.copyWith(color: theme.colorScheme.onBackground.withOpacity(0.8))),
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      controller: _scrollController, // Controller cho lưới sản phẩm
                      slivers: [
                        _buildProductGridSliver(theme, productProvider), // This will build the SliverGrid
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              if (productProvider.isLoadingMore)
                                const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                                ),
                              if (!productProvider.hasMoreProducts && productProvider.products.isNotEmpty && !productProvider.isLoading && !productProvider.isLoadingMore)
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Center(child: Text("Đã hiển thị tất cả sản phẩm.", style: TextStyle(color: Colors.grey[600]))),
                                ),
                            ],
                          ),
                        ),
                      ],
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
  // **** END: Definition of _buildProductGridContent ****

  // **** START: Definition of _buildProductGridSliver ****
  Widget _buildProductGridSliver(ThemeData theme, ProductProvider productProvider) {
    final products = productProvider.products;

    if (productProvider.isLoading && products.isEmpty) {
      return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
    }
    if (products.isEmpty && !productProvider.isLoading && !productProvider.isLoadingMore) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Text(
              "Không tìm thấy sản phẩm nào cho\n'${_currentGridTitleForDisplay ?? "bộ lọc này"}'.",
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebView = screenWidth > kMobileLayoutBreakpoint;
    double filterPanelWidth = isWebView ? 260.0 + 16.0 : 0;

    double availableWidthForGrid = math.min(screenWidth, _maxContentWidth) - (_headerPaddingHorizontal * 2);
    if (isWebView) {
      availableWidthForGrid -= filterPanelWidth;
    }

    int crossAxisCount = (availableWidthForGrid / 180).floor().clamp(2, 5);
    if (isWebView) {
      if (availableWidthForGrid > 800) crossAxisCount = 4;
      else if (availableWidthForGrid > 550) crossAxisCount = 3;
      else crossAxisCount = 2;
    } else {
      crossAxisCount = (screenWidth / 170).floor().clamp(2,3);
    }

    double cardSpacing = 10.0;
    double cardWidth = (availableWidthForGrid - (crossAxisCount - 1) * cardSpacing) / crossAxisCount;
    cardWidth = cardWidth > 0 ? cardWidth : 150;

    double imageHeight = cardWidth / PRODUCT_IMAGE_ASPECT_RATIO;
    double totalCardHeight = imageHeight + PRODUCT_CARD_TEXT_SECTION_HEIGHT_ESTIMATE;
    double childAspectRatio = totalCardHeight > 0 ? cardWidth / totalCardHeight : 1.0;
    childAspectRatio = childAspectRatio > 0.1 ? childAspectRatio.clamp(0.55, 0.85) : 0.6;

    return SliverPadding(
      padding: const EdgeInsets.all(10.0),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: cardSpacing,
          mainAxisSpacing: cardSpacing,
          childAspectRatio: childAspectRatio,
        ),
        delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) {
            if (index == products.length && productProvider.isLoadingMore) {
              return const Center(child: CircularProgressIndicator(strokeWidth: 2.0));
            }
            if (index >= products.length) return null;
            return _buildProductCard(
              product: products[index],
              textTheme: theme.textTheme,
              cardTheme: theme.cardTheme,
              currentTheme: theme,
            );
          },
          childCount: products.length + (productProvider.isLoadingMore ? 1 : 0),
        ),
      ),
    );
  }
  // **** END: Definition of _buildProductGridSliver ****


  // **** START: Definition of _onMobileTabTapped ****
  void _onMobileTabTapped(int index) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false); // << LẤY CHATPROVIDER

    if (_currentMobileTabIndex == index && index == 0) {
      if (_isShowingProductGrid) {
        _switchToLandingMode();
      }
      return;
    }

    if (index == 0) { // Trang chủ
      _switchToLandingMode(); // Hàm này đã set _currentMobileTabIndex = 0
    } else if (index == 1) { // Đơn hàng
      if (!authProvider.isLoggedIn) {
        Navigator.pushNamed(context, LoginScreen.routeName);
        return; // Không set _currentMobileTabIndex nếu chưa đăng nhập
      }
      Navigator.pushNamed(context, OrderHistoryScreen.routeName).then((_) {
        if (mounted && _currentMobileTabIndex != 0) { // Kiểm tra xem có phải đang ở tab khác không
          // setState(() { _currentMobileTabIndex = 0; }); // Quay về tab home sau khi xem đơn hàng
        }
      });
      // Không set _currentMobileTabIndex ở đây để giữ tab hiện tại là "Đơn hàng" nếu người dùng quay lại từ chi tiết đơn.
      // Nếu muốn luôn quay về home sau khi xem đơn hàng, thì bỏ comment dòng trên.
    } else if (index == 2) { // Hỗ trợ KH
      if (!authProvider.isLoggedIn) {
        Navigator.pushNamed(context, LoginScreen.routeName);
        return; // Không set _currentMobileTabIndex nếu chưa đăng nhập
      }
      // Đảm bảo ChatProvider ở đúng context cho user
      chatProvider.setUserChattingWithAdmin();
      Navigator.pushNamed(context, SupportChatScreen.routeName).then((_) {
        if (mounted && _currentMobileTabIndex != 0) {
          // Có thể không cần set về 0, để user thấy họ đang ở tab Hỗ trợ
        }
      });
    }

    // Cập nhật _currentMobileTabIndex nếu index là một trong các tab chính của BottomNav
    // và không phải là trường hợp đã return (ví dụ: khi chưa login)
    if (index < 3 && _currentMobileTabIndex != index) { // Giả sử có 3 tab chính
      setState(() { _currentMobileTabIndex = index; });
    }
  }
  // **** END: Definition of _onMobileTabTapped ****


  @override
  Widget build(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    final CardThemeData cardTheme = currentTheme.cardTheme;
    final ProductProvider productProvider = Provider.of<ProductProvider>(context);
    final AuthProvider authProvider = Provider.of<AuthProvider>(context);

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool showBottomNav = screenWidth < kMobileLayoutBreakpoint;


    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _switchToLandingMode,
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: (query) => _switchToProductGridMode(searchQuery: query),
      onOrderHistoryPressed: kIsWeb && authProvider.isLoggedIn && screenWidth >= kMobileLayoutBreakpoint ? () {
        Navigator.pushNamed(context, OrderHistoryScreen.routeName);
      } : null,
      onChatSupportPressed: (kIsWeb && MediaQuery.of(context).size.width >= kDesktopWebBreakpoint) ? () {
        final authP = Provider.of<AuthProvider>(context, listen: false);
        if (!authP.isLoggedIn) {
          Navigator.pushNamed(context, LoginScreen.routeName);
          return;
        }
        Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
        Navigator.of(context).pushNamed(SupportChatScreen.routeName);
      } : null,
    );

    final categoriesSliverContent = CategoriesHeaderSliver(
      categoriesHeaderSectionHeight: _categoriesSectionHeight,
      onCategorySelected: (catId, catName) => _switchToProductGridMode(categoryId: catId, categoryName: catName),
      selectedCategoryId: _currentlySelectedCategoryIdOnLanding,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      categoryTitlePaddingTop: _categoryTitlePaddingTop,
      categoryTitlePaddingBottom: _categoryTitlePaddingBottom,
      categoryIconRadius: _categoryIconRadius,
      categoryIconSize: _categoryIconSize,
      categoryTextFontSize: _categoryTextFontSize,
      categoryListHeight: _categoryListHeight,
    );

    Widget bodyContent = CustomScrollView(
      controller: _scrollController,
      slivers: <Widget>[
        if (_categoriesSectionHeight > 0)
          SliverToBoxAdapter(
            child: Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: _maxContentWidth),
                child: categoriesSliverContent,
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: _spacingAfterHeader)),
        if (!_isShowingProductGrid)
          ..._buildSliverHomepageContent(currentTheme, textTheme, cardTheme)
        else
          SliverFillRemaining(
            hasScrollBody: true,
            child: _buildProductGridContent(currentTheme, textTheme, cardTheme, productProvider),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      appBar: commonHeader,
      body: bodyContent,
      bottomNavigationBar: showBottomNav
          ? BottomNavigationBar(
        backgroundColor: currentTheme.bottomNavigationBarTheme.backgroundColor ?? currentTheme.colorScheme.surface,
        selectedItemColor: currentTheme.bottomNavigationBarTheme.selectedItemColor ?? currentTheme.colorScheme.primary,
        unselectedItemColor: currentTheme.bottomNavigationBarTheme.unselectedItemColor ?? Colors.grey[600],
        selectedFontSize: 10,
        unselectedFontSize: 9.5,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentMobileTabIndex,
        onTap: _onMobileTabTapped, // Corrected: Use the defined method
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'Đơn hàng',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.support_agent_outlined),
            activeIcon: Icon(Icons.support_agent_rounded),
            label: 'Hỗ trợ',
          ),
        ],
      )
          : null,
    );
  }
}