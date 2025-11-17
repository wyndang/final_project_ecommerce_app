// final_project/lib/features/admin/screens/tours/tour_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_tour_provider.dart'; // FIX: Dùng AdminTourProvider
import 'package:final_project/models/appwrite_tour.dart'; // THAY ĐỔI: Dùng AppwriteTour làm mô hình Tour
import 'package:final_project/models/appwrite_category.dart';
import 'package:intl/intl.dart';
import 'package:final_project/features/admin/screens/tours/add_edit_tour_screen.dart'; // FIX: Dùng AddEditTourScreen
import 'dart:async';

class TourManagementScreen extends StatefulWidget {
  static const String routeName = '/admin-tour-management'; // FIX: Đổi routeName
  const TourManagementScreen({super.key});

  @override
  State<TourManagementScreen> createState() => _TourManagementScreenState();
}

class _TourManagementScreenState extends State<TourManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategoryIdFilter;
  Timer? _debounce;

  final double _maxTourListWidth = 800.0; // FIX: Đổi tên biến

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminTourProvider>(context, listen: false); // FIX: Dùng AdminTourProvider

      // Start loading the first page
      provider.fetchTours(refresh: true); // FIX: Dùng fetchTours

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
    final provider = Provider.of<AdminTourProvider>(context, listen: false); // FIX: Dùng AdminTourProvider
    // Load more when the user scrolls near the end of the list
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        provider.hasMoreTours && // FIX: hasMoreTours
        !provider.isLoadingMore &&
        !provider.isLoadingTours) { // FIX: isLoadingTours
      provider.fetchMoreTours(); // FIX: fetchMoreTours
    }
  }

  void _onSearchChangedWithDebounce() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      Provider.of<AdminTourProvider>(context, listen: false) // FIX: Dùng AdminTourProvider
          .updateAndFetch(
          searchQuery: _searchController.text,
          categoryId: _selectedCategoryIdFilter);
    });
  }

  void _filterByCategory(String? categoryId) {
    setState(() {
      _selectedCategoryIdFilter = categoryId;
    });
    Provider.of<AdminTourProvider>(context, listen: false) // FIX: Dùng AdminTourProvider
        .updateAndFetch(
        searchQuery: _searchController.text,
        categoryId: _selectedCategoryIdFilter);
  }

  void _navigateToAddEditTourScreen({AppwriteTour? tour}) { // SỬA: Dùng AppwriteTour
    Navigator.of(context).pushNamed(
      AddEditTourScreen.routeName, // FIX: Dùng AddEditTourScreen.routeName
      arguments: tour,
    ).then((result) {
      if (result == true) {
        // After adding/editing, reload the first page
        Provider.of<AdminTourProvider>(context, listen: false) // FIX: Dùng AdminTourProvider
            .fetchTours(refresh: true); // FIX: Dùng fetchTours
      }
    });
  }

  Widget _buildTourListItem(AppwriteTour tour, ThemeData theme, AdminTourProvider provider) { // SỬA: Dùng AppwriteTour
    String imageUrl = '';
    // Giả định Tour Model (AppwriteTour) có List<String> images
    if (tour.images.isNotEmpty) {
      imageUrl = provider.getProductImageViewUrl(tour.images.first); // SỬA: Dùng images.first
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
            child: const Icon(Icons.explore_outlined, size: 24, color: Colors.white70), // FIX: Icon Tour
          ),
        ),
        title: Text(tour.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        subtitle: Text(
          // SỬA: Hiển thị slotsPerDay thay vì inventory
          'Price: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(tour.price)} - Slots/Day: ${tour.slotsPerDay}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit_outlined, color: Colors.blue.shade300, size: 20),
              onPressed: () => _navigateToAddEditTourScreen(tour: tour), // FIX: Dùng tour
              tooltip: "Edit Tour",
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade300, size: 20),
              onPressed: () => _showDeleteConfirmation(context, tour, provider), // FIX: Dùng tour
              tooltip: "Delete Tour",
            ),
          ],
        ),
        onTap: () => _navigateToAddEditTourScreen(tour: tour), // FIX: Dùng tour
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, AppwriteTour tour, AdminTourProvider provider) { // SỬA: Dùng AppwriteTour
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text('Are you sure you want to delete the tour "${tour.name}"? This action cannot be undone.'), // FIX: Dùng tour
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
              final success = await provider.adminDeleteTour(tour.id); // FIX: Dùng adminDeleteTour
              if (!success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error deleting tour: ${provider.productError ?? "Please try again."}')), // FIX: productError (Giả định trường này tồn tại trong Tour Provider)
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

    return Consumer<AdminTourProvider>( // FIX: Dùng AdminTourProvider
      builder: (context, tourProvider, child) { // FIX: Dùng tourProvider
        Widget searchAndFilterBar = Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by tour name...',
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
                label: const Text('Add Tour'), // FIX: Đổi nhãn
                onPressed: () => _navigateToAddEditTourScreen(),
              ),
            ],
          ),
        );

        Widget tourListArea; // FIX: Đổi tên biến

        if (tourProvider.isLoadingTours && tourProvider.tours.isEmpty) { // FIX: isLoadingTours và tours
          tourListArea = const Expanded(child: Center(child: CircularProgressIndicator()));
        } else if (tourProvider.productError != null && tourProvider.tours.isEmpty) { // FIX: productError và tours
          tourListArea = Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Error loading tours.'), // FIX: Đổi nhãn
                  const SizedBox(height: 8),
                  Text(tourProvider.productError!, style: theme.textTheme.bodySmall), // FIX: productError
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => tourProvider.fetchTours(refresh: true), // FIX: fetchTours
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        } else if (tourProvider.tours.isEmpty) { // FIX: tours
          tourListArea = const Expanded(
            child: Center(child: Text('No tours found matching the filter.')), // FIX: Đổi nhãn
          );
        } else {
          tourListArea = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Text(
                      "Showing ${tourProvider.tours.length} of total ${tourProvider.toursTotalOnServer} tours.", // FIX: tours.length và toursTotalOnServer
                      style: theme.textTheme.bodySmall
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => tourProvider.fetchTours(refresh: true), // FIX: fetchTours
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      itemCount: tourProvider.tours.length + (tourProvider.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == tourProvider.tours.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        }
                        final tour = tourProvider.tours[index]; // FIX: tour
                        return _buildTourListItem(tour, theme, tourProvider); // FIX: tour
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
            tourListArea, // FIX: Đổi tên biến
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
                      if (tourProvider.isLoadingCategories) // FIX: isLoadingCategories
                        const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      if (!tourProvider.isLoadingCategories) // FIX: isLoadingCategories
                        DropdownButtonFormField<String>(
                          value: _selectedCategoryIdFilter,
                          hint: const Text('All Categories'),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem<String>(
                              value: null,
                              child: Text('All Categories'),
                            ),
                            ...tourProvider.categories.map((AppwriteCategory category) { // FIX: categories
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
                    constraints: BoxConstraints(maxWidth: _maxTourListWidth), // FIX: Đổi tên biến
                    child: mainContentColumn,
                  ),
                ),
              ),
            ],
          );
        } else {
          return Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: _maxTourListWidth), // FIX: Đổi tên biến
              child: mainContentColumn,
            ),
          );
        }
      },
    );
  }
}