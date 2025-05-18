// lib/features/admin/screens/products/product_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_product_provider.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:intl/intl.dart';
import 'add_edit_product_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'dart:math' as math; // For math.min

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategoryIdFilter;
  // Giới hạn chiều rộng tối đa cho content area
  final double _maxContentWidthForList = 1200.0; // Dành cho toàn bộ phần danh sách và filter
  final double _maxProductListWidth = 800.0; // Chiều rộng tối đa cho riêng phần danh sách sản phẩm

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminProductProvider>(context, listen: false);
      provider.fetchProducts(refresh: true, categoryIdFilter: _selectedCategoryIdFilter);
      if (provider.categories.isEmpty) {
        provider.fetchCategories();
      }
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final provider = Provider.of<AdminProductProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        provider.hasMoreProducts &&
        !provider.isLoadingProducts) {
      provider.fetchProducts(
          searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
          categoryIdFilter: _selectedCategoryIdFilter
      );
    }
  }

  void _performSearch() {
    Provider.of<AdminProductProvider>(context, listen: false)
        .fetchProducts(
        searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
        refresh: true,
        categoryIdFilter: _selectedCategoryIdFilter
    );
  }

  void _filterByCategory(String? categoryId) {
    setState(() {
      _selectedCategoryIdFilter = categoryId;
    });
    Provider.of<AdminProductProvider>(context, listen: false)
        .fetchProducts(
        searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
        refresh: true,
        categoryIdFilter: _selectedCategoryIdFilter
    );
  }


  void _navigateToAddEditProductScreen({AppwriteProduct? product}) {
    Navigator.of(context).pushNamed(
      AddEditProductScreen.routeName,
      arguments: product,
    ).then((result) {
      if (result == true) {
        Provider.of<AdminProductProvider>(context, listen: false).fetchProducts(
            refresh: true,
            searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
            categoryIdFilter: _selectedCategoryIdFilter
        );
      }
    });
  }



  String _getCategoryName(AdminProductProvider provider, String categoryId) {
    try {
      return provider.categories.firstWhere((cat) => cat.categoryId == categoryId).name;
    } catch (e) {
      try {
        return provider.categories.firstWhere((cat) => cat.id == categoryId).name;
      } catch (e2) {
        return categoryId.length > 10 ? '${categoryId.substring(0,10)}...' : categoryId;
      }
    }
  }

  Widget _buildProductImage(AdminProductProvider provider, String? imageUrlFromDb) {
    final ThemeData theme = Theme.of(context);
    if (imageUrlFromDb == null || imageUrlFromDb.isEmpty) {
      return Container(
          width: 70, height: 70,
          decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(4)),
          child: Icon(Icons.inventory_2_outlined, color: Colors.grey[400], size: 30)
      );
    }

    bool isFullUrl = imageUrlFromDb.startsWith('http://') || imageUrlFromDb.startsWith('https://');
    String finalImageUrl = isFullUrl ? imageUrlFromDb : provider.getProductImageViewUrl(imageUrlFromDb);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        finalImageUrl,
        width: 70,
        height: 70,
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => Container(
            width: 70, height: 70,
            color: Colors.grey[800],
            child: Tooltip(
                message: err.toString(),
                child: Icon(Icons.broken_image_outlined, color: Colors.grey[400], size: 30)
            )
        ),
        loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: 70,
            height: 70,
            child: Center(child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes! : null,
                strokeWidth: 1.5,
                color: theme.colorScheme.primary
            )),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final productProvider = Provider.of<AdminProductProvider>(context);

    return LayoutBuilder( // Sử dụng LayoutBuilder để lấy kích thước màn hình
      builder: (context, constraints) {
        // Xác định xem có nên hiển thị filter panel bên trái không (cho màn hình rộng)
        bool showSideFilterPanel = constraints.maxWidth > 900; // Ngưỡng chiều rộng để hiển thị side panel

        Widget mainContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, showSideFilterPanel ? 8.0 : 16.0), // Giảm padding bottom nếu có side panel
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Tìm sản phẩm (tên, mã SP)',
                            hintText: 'Nhập từ khóa...',
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.search),
                              onPressed: _performSearch,
                            ),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          onSubmitted: (_) => _performSearch(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Thêm Mới'),
                        onPressed: () => _navigateToAddEditProductScreen(),
                        style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                        ),
                      ),
                    ],
                  ),
                  if (!showSideFilterPanel && productProvider.categories.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _selectedCategoryIdFilter,
                      decoration: InputDecoration(
                        labelText: 'Lọc theo danh mục',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        suffixIcon: _selectedCategoryIdFilter != null
                            ? IconButton(
                          icon: Icon(Icons.clear, size: 18, color: theme.iconTheme.color?.withOpacity(0.7)),
                          onPressed: () => _filterByCategory(null),
                        )
                            : null,
                      ),
                      hint: const Text('Tất cả danh mục'),
                      items: [
                        const DropdownMenuItem<String>(value: null, child: Text('Tất cả danh mục')),
                        ...productProvider.categories.map((AppwriteCategory category) {
                          return DropdownMenuItem<String>(
                            value: category.categoryId,
                            child: Text(category.name, style: const TextStyle(fontSize: 13)),
                          );
                        }).toList()
                      ],
                      onChanged: (value) => _filterByCategory(value),
                    ),
                  ]
                ],
              ),
            ),
            if (productProvider.isLoadingProducts && productProvider.products.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (productProvider.productError != null && productProvider.products.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                        const SizedBox(height: 8),
                        Text("Lỗi: ${productProvider.productError}", style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => productProvider.fetchProducts(
                              refresh: true,
                              searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
                              categoryIdFilter: _selectedCategoryIdFilter
                          ),
                          child: const Text("Thử lại"),
                        )
                      ],
                    ),
                  ),
                ),
              )
            else if (productProvider.products.isEmpty)
                const Expanded(child: Center(child: Text("Không tìm thấy sản phẩm nào khớp với tiêu chí.")))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Text(
                      "Hiển thị ${productProvider.products.length} của ${productProvider.productsTotal} sản phẩm",
                      style: theme.textTheme.bodySmall
                  ),
                ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 10.0),
                itemCount: productProvider.products.length + (productProvider.hasMoreProducts && productProvider.products.isNotEmpty ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == productProvider.products.length) {
                    return productProvider.isLoadingProducts
                        ? const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                        : (productProvider.products.isNotEmpty && !productProvider.hasMoreProducts
                        ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Center(child: Text("Đã hiển thị tất cả sản phẩm.", style: theme.textTheme.bodySmall)),
                    )
                        : const SizedBox.shrink()
                    );
                  }
                  final product = productProvider.products[index];
                  final String categoryName = _getCategoryName(productProvider, product.categoryId);

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 70,
                              height: 70,
                              child: _buildProductImage(productProvider, product.imageUrl),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(product.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5), maxLines: 2, overflow: TextOverflow.ellipsis,),
                                  Text("Mã: ${product.appProductId}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5, color: Colors.grey[400])),
                                  Text(
                                      'Giá: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(product.price)}',
                                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontSize: 11.5, fontWeight: FontWeight.w500)
                                  ),
                                  Text('Kho: ${product.inventory}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                                  Text('DM: $categoryName', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                                  if(product.isPromotional && product.discountPercentage > 0)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.local_offer_outlined, color: Colors.amber.shade700, size: 12),
                                        const SizedBox(width: 4),
                                        Flexible( // Để text không bị overflow nếu quá dài
                                          child: Text(
                                            'KM: ${product.discountPercentage.toStringAsFixed(0)}% ${product.discountTag != null && product.discountTag!.isNotEmpty ? "(${product.discountTag})" : ""}',
                                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.amber.shade700, fontWeight: FontWeight.bold, fontSize: 10.5),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    )
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.edit_note_outlined, size: 22, color: theme.colorScheme.secondary),
                                  tooltip: "Sửa nhanh",
                                  onPressed: () => _navigateToAddEditProductScreen(product: product),
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(),
                                ),
                                const SizedBox(height: 4),
                                IconButton(
                                  icon: Icon(Icons.delete_sweep_outlined, size: 22, color: theme.colorScheme.error),
                                  tooltip: "Xóa",
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Xác nhận xóa'),
                                        content: Text('Bạn có chắc muốn xóa sản phẩm "${product.name}"? \nHành động này không thể hoàn tác và sẽ xóa cả ảnh sản phẩm (nếu được lưu trên Appwrite Storage).'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Hủy')),
                                          TextButton(
                                            onPressed: () => Navigator.of(ctx).pop(true),
                                            child: Text('Xóa', style: TextStyle(color: theme.colorScheme.error)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      final success = await productProvider.deleteProduct(product.id);
                                      if (mounted && !success) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Lỗi xóa sản phẩm: ${productProvider.productError ?? "Lỗi không xác định"}'), backgroundColor: Colors.red)
                                        );
                                      } else if (mounted && success) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Đã xóa sản phẩm "${product.name}"'), backgroundColor: Colors.green)
                                        );
                                      }
                                    }
                                  },
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );

        if (showSideFilterPanel) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container( // Side Filter Panel
                width: 280, // Chiều rộng cố định cho filter panel
                padding: const EdgeInsets.all(12.0),
                margin: const EdgeInsets.only(top:16, left:16, bottom:16, right: 8),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color?.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
                ),
                child: SingleChildScrollView( // Cho phép cuộn nếu filter dài
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Bộ lọc & Sắp xếp", style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      if (productProvider.categories.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: _selectedCategoryIdFilter,
                          decoration: InputDecoration(
                            labelText: 'Danh mục sản phẩm',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            suffixIcon: _selectedCategoryIdFilter != null
                                ? IconButton(
                              icon: Icon(Icons.clear, size: 18, color: theme.iconTheme.color?.withOpacity(0.7)),
                              onPressed: () => _filterByCategory(null), // Xóa bộ lọc
                            )
                                : null,
                          ),
                          hint: const Text('Tất cả danh mục'),
                          items: [
                            const DropdownMenuItem<String>(value: null, child: Text('Tất cả danh mục')),
                            ...productProvider.categories.map((AppwriteCategory category) {
                              return DropdownMenuItem<String>(
                                value: category.categoryId,
                                child: Text(category.name, style: const TextStyle(fontSize: 13)),
                              );
                            }).toList()
                          ],
                          onChanged: (value) => _filterByCategory(value),
                        ),
                      // Thêm các filter khác ở đây nếu cần (ví dụ: brand, price range)
                      // Hiện tại các filter đó nằm trong _buildFilterAndSortPanel,
                      // nhưng _buildFilterAndSortPanel lại dùng cho mobile filter dialog.
                      // Bạn có thể tái cấu trúc để dùng chung widget filter.
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                        label: const Text("Xóa bộ lọc DM", style: TextStyle(fontSize: 11)),
                        onPressed: () => _filterByCategory(null),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.surfaceVariant,
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                        ),
                      )
                    ],
                  ),
                ),
              ),
              Expanded( // Main content area
                child: Center( // Đưa nội dung chính (cột) vào giữa nếu nó không chiếm hết
                  child: Container(
                    constraints: BoxConstraints(maxWidth: _maxProductListWidth), // Giới hạn chiều rộng của danh sách sản phẩm
                    child: mainContent,
                  ),
                ),
              ),
            ],
          );
        } else {
          // Mobile view: mainContent chiếm toàn bộ chiều rộng
          return Center( // Đưa nội dung chính (cột) vào giữa
            child: Container(
              constraints: BoxConstraints(maxWidth: _maxProductListWidth),
              child: mainContent,
            ),
          );
        }
      },
    );
  }
}