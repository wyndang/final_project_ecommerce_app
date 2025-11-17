// lib/features/admin/screens/products/product_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_product_provider.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:intl/intl.dart';
import 'add_edit_product_screen.dart';
import 'dart:async';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategoryIdFilter;
  Timer? _debounce;

  final double _maxProductListWidth = 800.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminProductProvider>(context, listen: false);

      // Start loading the first page
      provider.fetchProducts(refresh: true);

      // Load categories if not already loaded
      if (provider.categories.isEmpty) {
        provider.fetchCategories();
      }

      // Add listeners for scroll and search
      _scrollController.addListener(_onScroll);
      _searchController.addListener(_onSearchChangedWithDebounce);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.removeListener(_onSearchChangedWithDebounce);
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final provider = Provider.of<AdminProductProvider>(context, listen: false);
    // Load more when the user scrolls near the end of the list
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        provider.hasMoreProducts &&
        !provider.isLoadingMore &&
        !provider.isLoadingProducts) {
      provider.fetchMoreProducts();
    }
  }

  void _onSearchChangedWithDebounce() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      Provider.of<AdminProductProvider>(context, listen: false)
          .updateAndFetch(
          searchQuery: _searchController.text,
          categoryId: _selectedCategoryIdFilter);
    });
  }

  void _filterByCategory(String? categoryId) {
    setState(() {
      _selectedCategoryIdFilter = categoryId;
    });
    Provider.of<AdminProductProvider>(context, listen: false)
        .updateAndFetch(
        searchQuery: _searchController.text,
        categoryId: _selectedCategoryIdFilter);
  }

  void _navigateToAddEditProductScreen({AppwriteProduct? product}) {
    Navigator.of(context).pushNamed(
      AddEditProductScreen.routeName,
      arguments: product,
    ).then((result) {
      if (result == true) {
        // After adding/editing, reload the first page
        Provider.of<AdminProductProvider>(context, listen: false)
            .fetchProducts(refresh: true);
      }
    });
  }

  Widget _buildProductListItem(AppwriteProduct product, ThemeData theme, AdminProductProvider provider) {
    String imageUrl = '';
    if (product.imageUrl != null && product.imageUrl!.isNotEmpty) {
      imageUrl = provider.getProductImageViewUrl(product.imageUrl!);
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      child: ListTile(
        leading: SizedBox(
          width: 50,
          height: 50,
          child: imageUrl.isNotEmpty
              ? ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: Image.network(imageUrl, fit: BoxFit.cover),
          )
              : Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              borderRadius: BorderRadius.circular(4.0),
            ),
            child: const Icon(Icons.inventory_2_outlined, size: 24, color: Colors.white70),
          ),
        ),
        title: Text(product.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        subtitle: Text(
          'Price: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(product.price)} - Stock: ${product.inventory}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit_outlined, color: Colors.blue.shade300, size: 20),
              onPressed: () => _navigateToAddEditProductScreen(product: product),
              tooltip: "Edit Product",
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade300, size: 20),
              onPressed: () => _showDeleteConfirmation(context, product, provider),
              tooltip: "Delete Product",
            ),
          ],
        ),
        onTap: () => _navigateToAddEditProductScreen(product: product),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, AppwriteProduct product, AdminProductProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text('Are you sure you want to delete the product "${product.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await provider.deleteProduct(product.id);
              if (!success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error deleting product: ${provider.productError ?? "Please try again."}')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final bool isWideScreen = mediaQuery.size.width > 700;

    return Consumer<AdminProductProvider>(
      builder: (context, productProvider, child) {
        Widget searchAndFilterBar = Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by product name...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Add Product'),
                onPressed: () => _navigateToAddEditProductScreen(),
              ),
            ],
          ),
        );

        Widget productListArea;

        if (productProvider.isLoadingProducts && productProvider.products.isEmpty) {
          productListArea = const Expanded(child: Center(child: CircularProgressIndicator()));
        } else if (productProvider.productError != null && productProvider.products.isEmpty) {
          productListArea = Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Error loading products.'),
                  const SizedBox(height: 8),
                  Text(productProvider.productError!, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => productProvider.fetchProducts(refresh: true),
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        } else if (productProvider.products.isEmpty) {
          productListArea = const Expanded(
            child: Center(child: Text('No products found matching the filter.')),
          );
        } else {
          productListArea = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Text(
                      "Showing ${productProvider.products.length} of total ${productProvider.productsTotalOnServer} products.",
                      style: theme.textTheme.bodySmall
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => productProvider.fetchProducts(refresh: true),
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      itemCount: productProvider.products.length + (productProvider.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == productProvider.products.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        }
                        final product = productProvider.products[index];
                        return _buildProductListItem(product, theme, productProvider);
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        Widget mainContentColumn = Column(
          children: [
            searchAndFilterBar,
            productListArea,
          ],
        );

        if (isWideScreen) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 250,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Filter by Category', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      if (productProvider.isLoadingCategories)
                        const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      if (!productProvider.isLoadingCategories)
                        DropdownButtonFormField<String>(
                          value: _selectedCategoryIdFilter,
                          hint: const Text('All Categories'),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem<String>(
                              value: null,
                              child: Text('All Categories'),
                            ),
                            ...productProvider.categories.map((AppwriteCategory category) {
                              return DropdownMenuItem<String>(
                                value: category.id,
                                child: Text(category.name),
                              );
                            }).toList()
                          ],
                          onChanged: (value) => _filterByCategory(value),
                        ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                        label: const Text("Clear Category Filter", style: TextStyle(fontSize: 11)),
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
              Expanded(
                child: Center(
                  child: Container(
                    constraints: BoxConstraints(maxWidth: _maxProductListWidth),
                    child: mainContentColumn,
                  ),
                ),
              ),
            ],
          );
        } else {
          return Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: _maxProductListWidth),
              child: mainContentColumn,
            ),
          );
        }
      },
    );
  }
}