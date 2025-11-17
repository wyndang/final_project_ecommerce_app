import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:appwrite/appwrite.dart' as aw;

// THAY ĐỔI IMPORT
import 'package:final_project/providers/tour_provider.dart';
import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/providers/auth_provider.dart';
// import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/tour_card.dart'; // THÊM IMPORT TourCard

class ProductListScreen extends StatefulWidget {
  final String? categoryId;
  final String? categoryName;
  final String? sectionTitle; // Example: "New Products", "Best Sellers"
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
  // List<String> _availableBrands = []; // XÓA BỎ

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;
  final double _maxContentWidth = 1200.0;

  static const double PRODUCT_IMAGE_ASPECT_RATIO = 700 / 500;
  static const double TOUR_CARD_TEXT_SECTION_HEIGHT_ESTIMATE = 100.0; // Đổi

  @override
  void initState() {
    super.initState();
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      tourProvider.setFilterAndSortParameters(
        categoryId: widget.categoryId,
        searchQuery: widget.searchQuery,
        sectionKey: widget.sectionTitle,
        initialLoad: true,
      );
      // _extractBrandsAndPriceRangeFromAllProductsInternal(); // XÓA BỎ
      // Load giá
      tourProvider.updatePriceRangeBounds(0, 50000000); // Tạm thời
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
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

  // XÓA BỎ: Hàm `_extractBrandsAndPriceRangeFromAllProductsInternal`

  void _onScroll() {
    // THAY ĐỔI: Dùng TourProvider
    final tourProvider = Provider.of<TourProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        tourProvider.hasMoreTours && // Đổi
        !tourProvider.isLoadingMore &&
        !tourProvider.isLoading) {
      tourProvider.fetchTours(); // Đổi
    }
  }

  // THAY ĐỔI: Hàm `_buildProductCard` -> `_buildTourCard`
  // Sử dụng Widget mới `TourCard`
  Widget _buildTourCard({ required AppwriteTour tour, required TextTheme textTheme, required CardThemeData cardTheme, required ThemeData currentTheme, }) {
    return TourCard(tour: tour);
  }

  // THAY ĐỔI: `_buildFilterAndSortPanel` (ĐÃ DỊCH VÀ CẬP NHẬT)
  Widget _buildFilterAndSortPanel(ThemeData theme, TourProvider tourProvider) { // Đổi
    return SingleChildScrollView(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Sắp xếp", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: tourProvider.currentSortOrder, // Đổi
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: 'name_asc', child: Text("Tên: A-Z", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'name_desc', child: Text("Tên: Z-A", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'price_asc', child: Text("Giá: Tăng dần", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'price_desc', child: Text("Giá: Giảm dần", style: theme.textTheme.bodyMedium)), // DỊCH
              DropdownMenuItem(value: 'rating_desc', child: Text("Đánh giá: Cao nhất", style: theme.textTheme.bodyMedium)), // <-- TÍNH NĂNG MỚI (Đã dịch)
            ],
            onChanged: (value) {
              if (value != null) {
                tourProvider.setFilterAndSortParameters(sortOrder: value); // Đổi
              }
            },
          ),

          // --- TÍNH NĂNG MỚI: LỌC THEO ĐỊA ĐIỂM (Đã dịch) ---
          const SizedBox(height: 20),
          Text("Lọc theo Địa điểm", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: tourProvider.activeLocation,
            hint: Text("Chọn địa điểm", style: theme.textTheme.bodyMedium),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              isDense: true,
            ),
            items: [
              // Trong ứng dụng thực tế, danh sách này nên đến từ provider hoặc constants
              DropdownMenuItem(value: 'Hà Nội', child: Text("Hà Nội", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Đà Nẵng', child: Text("Đà Nẵng", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'TP. Hồ Chí Minh', child: Text("TP. Hồ Chí Minh", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Hội An', child: Text("Hội An", style: theme.textTheme.bodyMedium)),
              DropdownMenuItem(value: 'Phú Quốc', child: Text("Phú Quốc", style: theme.textTheme.bodyMedium)),
            ],
            onChanged: (value) {
              tourProvider.setFilterAndSortParameters(location: value);
            },
          ),
          // --- KẾT THÚC KHỐI MỚI ---

          const SizedBox(height: 20),
          Text("Lọc theo Giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          const SizedBox(height: 8),
          Text(
            "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(tourProvider.currentPriceRange.start)} đ - " // Đổi
                "${NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(tourProvider.currentPriceRange.end)} đ", // Đổi
            style: theme.textTheme.bodyMedium,
          ),
          if (tourProvider.minPossiblePrice < tourProvider.maxPossiblePrice) // Đổi
            RangeSlider(
              values: tourProvider.currentPriceRange, // Đổi
              min: tourProvider.minPossiblePrice, // Đổi
              max: tourProvider.maxPossiblePrice, // Đổi
              divisions: (tourProvider.maxPossiblePrice > tourProvider.minPossiblePrice && (tourProvider.maxPossiblePrice - tourProvider.minPossiblePrice) > 100000) ? 100 : null, // Đổi
              labels: RangeLabels(
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(tourProvider.currentPriceRange.start.round()), // Đổi
                NumberFormat.compactCurrency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(tourProvider.currentPriceRange.end.round()), // Đổi
              ),
              onChanged: (RangeValues values) => tourProvider.setFilterAndSortParameters(priceRange: values), // Đổi
            )
          else if (!tourProvider.isLoading) // Đổi
            Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text("Đang cập nhật khoảng giá...", style: TextStyle(color: Colors.grey))), // DỊCH
          const SizedBox(height: 20),
          Text("Lọc theo Đánh giá", style: theme.textTheme.titleLarge?.copyWith(fontSize: 16)), // DỊCH
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              int starValue = index + 1;
              return IconButton(
                icon: Icon(
                  starValue <= tourProvider.selectedRating ? Icons.star : Icons.star_border, // Đổi
                  color: starValue <= tourProvider.selectedRating ? Colors.amber : theme.iconTheme.color?.withOpacity(0.7), // Đổi
                  size: 24,
                ),
                onPressed: () {
                  double newRating = (tourProvider.selectedRating == starValue.toDouble()) ? 0 : starValue.toDouble(); // Đổi
                  tourProvider.setFilterAndSortParameters(rating: newRating); // Đổi
                },
              );
            }),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              tourProvider.setFilterAndSortParameters( // Đổi
                priceRange: RangeValues(tourProvider.minPossiblePrice, tourProvider.maxPossiblePrice), // Đổi
                rating: 0,
                sortOrder: 'name_asc',
                clearLocation: true, // <-- TÍNH NĂNG MỚI
                categoryId: tourProvider.activeCategoryId, // Đổi
                searchQuery: tourProvider.activeSearchQuery, // Đổi
                sectionKey: tourProvider.activeSectionKey, // Đổi
              );
            },
            child: const Text("Xoá bộ lọc"), // DỊCH
            style: theme.elevatedButtonTheme.style?.copyWith(
              backgroundColor: MaterialStateProperty.all(theme.colorScheme.surface.withOpacity(0.8)),
              foregroundColor: MaterialStateProperty.all(theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  void _showMobileFilterDialog(BuildContext context, ThemeData theme, TourProvider tourProvider) { // Đổi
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
              Text("Lọc & Sắp xếp", style: theme.textTheme.titleLarge), // DỊCH
              const SizedBox(height: 10),
              Expanded(child: SingleChildScrollView(controller: controller, child: _buildFilterAndSortPanel(theme, tourProvider))), // Đổi
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Xem kết quả"), // DỊCH
                style: theme.elevatedButtonTheme.style?.copyWith(minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // THAY ĐỔI:
  Widget _buildProductGridView(List<AppwriteTour> tours, ThemeData theme, bool isWebView, double filterPanelWidthIfWeb, TourProvider tourProvider) { // Đổi
    if (tourProvider.isLoading && tours.isEmpty) { // Đổi
      return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator()));
    }
    if (tours.isEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore) { // Đổi
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Text("Không tìm thấy tour.", style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[500]), textAlign: TextAlign.center), // DỊCH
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
    double totalCardHeight = imageHeight + TOUR_CARD_TEXT_SECTION_HEIGHT_ESTIMATE; // Đổi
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
      itemCount: tours.length + (tourProvider.isLoadingMore ? 1 : 0), // Đổi
      itemBuilder: (BuildContext context, int index) {
        if (index == tours.length && tourProvider.isLoadingMore) { // Đổi
          return const Center(child: CircularProgressIndicator(strokeWidth: 2.0));
        }
        if (index >= tours.length) return const SizedBox.shrink(); // Đổi
        return _buildTourCard( // Đổi
          tour: tours[index], textTheme: theme.textTheme, // Đổi
          cardTheme: theme.cardTheme, currentTheme: theme,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    // THAY ĐỔI:
    final tourProvider = Provider.of<TourProvider>(context);

    String screenTitle = "Tours"; // Đổi
    if (widget.categoryName != null && widget.categoryName!.isNotEmpty) {
      screenTitle = widget.categoryName!;
    } else if (tourProvider.activeSectionKey != null) { // Đổi
      if (tourProvider.activeSectionKey == "New Products") screenTitle = "Tour Mới Nhất"; // Đổi
      else if (tourProvider.activeSectionKey == "Best Sellers") screenTitle = "Tour Hot Nhất"; // Đổi
      else if (tourProvider.activeSectionKey == "Promotional Products") screenTitle = "Tour Khuyến Mãi"; // Đổi
    } else if (tourProvider.activeSearchQuery != null && tourProvider.activeSearchQuery!.isNotEmpty) { // Đổi
      screenTitle = "Kết quả cho: '${tourProvider.activeSearchQuery}'"; // Đổi
    }

    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      onSearchSubmitted: (query) {
        tourProvider.setFilterAndSortParameters(searchQuery: query, categoryId: null, sectionKey: null); // Đổi
      },
      // Thêm: Cung cấp provider cho Header
      tourProvider: tourProvider,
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
                  child: _buildFilterAndSortPanel(theme, tourProvider), // Đổi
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
                              onPressed: () => _showMobileFilterDialog(context, theme, tourProvider), // Đổi
                              icon: Icon(Icons.filter_list_alt, size: 18, color: theme.colorScheme.onBackground.withOpacity(0.8)),
                              label: Text("Lọc & Sắp xếp", style: textTheme.labelSmall?.copyWith(color: theme.colorScheme.onBackground.withOpacity(0.8))), // DỊCH
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _buildProductGridView(
                        tourProvider.tours, // Đổi
                        theme,
                        isWebView,
                        isWebView ? 280 + 12 : 0, // filterPanelWidthIfWeb
                        tourProvider, // Đổi
                      ),
                    ),
                    if (!tourProvider.hasMoreTours && tourProvider.tours.isNotEmpty && !tourProvider.isLoading && !tourProvider.isLoadingMore) // Đổi
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: Text("Đã hiển thị tất cả tour.", style: TextStyle(color: Colors.grey))), // Đổi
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