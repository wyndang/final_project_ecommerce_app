// lib/features/admin/providers/admin_dashboard_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'dart:math' as math;

// Constants
const String APPWRITE_DATABASE_ID = 'tech_store_db';
const String USER_PROFILES_COLLECTION_ID = 'user_profiles';
const String ORDERS_COLLECTION_ID = 'orders';
const String ORDER_ITEMS_COLLECTION_ID = 'order_items';
const String PRODUCTS_COLLECTION_ID = 'products';
const String CATEGORIES_COLLECTION_ID = 'categories';

// Models
class ProductSalesData {
  final String productName;
  final int quantity;
  final String? productId;
  ProductSalesData(this.productName, this.quantity, {this.productId});
}
class TimeSeriesData {
  final DateTime time;
  final double value;
  TimeSeriesData(this.time, this.value);
}
class CategorySalesData {
  final String categoryName;
  final double revenue;
  final int quantity;
  final String? categoryId;
  CategorySalesData(this.categoryName, this.revenue, this.quantity, {this.categoryId});
}

enum AdvancedFilterType {
  weekMonthYear, // Tuần (1-4 của tháng) - Tháng - Năm
  monthYear,     // Tháng - Năm
  quarterYear,   // Quý - Năm
  yearOnly,      // Chỉ Năm
  dateRange      // Ngày bắt đầu - Ngày kết thúc (DatePicker)
}

class AdminDashboardProvider with ChangeNotifier {
  final AppwriteService appwriteService;
  final aw.Databases _databases;
  final aw.Account _account;

  // Simple Dashboard State
  Map<String, dynamic>? _simpleMetrics;
  List<ProductSalesData> _topSellingProductsList = [];
  bool _isLoadingSimple = false;
  String? _errorSimple;

  Map<String, dynamic>? get simpleMetrics => _simpleMetrics;
  List<ProductSalesData> get topSellingProductsList => _topSellingProductsList;
  bool get isLoadingSimple => _isLoadingSimple;
  String? get errorSimple => _errorSimple;

  // Advanced Dashboard State
  Map<String, dynamic>? _advancedSummary;
  List<TimeSeriesData> _revenueOverTime = [];
  List<TimeSeriesData> _ordersOverTime = [];
  List<TimeSeriesData> _productsSoldOverTime = [];
  List<CategorySalesData> _categorySalesBreakdown = [];

  bool _isLoadingAdvanced = false;
  String? _errorAdvanced;

  AdvancedFilterType _selectedFilterType = AdvancedFilterType.yearOnly;
  int _selectedYearAdv = DateTime.now().year;
  int? _selectedMonthAdv;
  int? _selectedQuarterAdv;
  int? _selectedWeekInMonthAdv; // 1, 2, 3, 4 (tuần trong tháng)
  DateTimeRange? _customDateRangeAdv;

  AdvancedFilterType get selectedFilterType => _selectedFilterType;
  int get selectedYearAdv => _selectedYearAdv;
  int? get selectedMonthAdv => _selectedMonthAdv;
  int? get selectedQuarterAdv => _selectedQuarterAdv;
  int? get selectedWeekInMonthAdv => _selectedWeekInMonthAdv;
  DateTimeRange? get customDateRangeAdv => _customDateRangeAdv;

  Map<String, dynamic>? get advancedSummary => _advancedSummary;
  List<TimeSeriesData> get revenueOverTime => _revenueOverTime;
  List<TimeSeriesData> get ordersOverTime => _ordersOverTime;
  List<TimeSeriesData> get productsSoldOverTime => _productsSoldOverTime;
  List<CategorySalesData> get categorySalesBreakdown => _categorySalesBreakdown;
  bool get isLoadingAdvanced => _isLoadingAdvanced;
  String? get errorAdvanced => _errorAdvanced;

  AdminDashboardProvider(this.appwriteService)
      : _databases = appwriteService.databases,
        _account = appwriteService.account {
    fetchSimpleDashboardMetricsClientSide();
    _initializeDefaultAdvancedPeriodAndFetch();
  }

  void _initializeDefaultAdvancedPeriodAndFetch() {
    final now = DateTime.now();
    _selectedFilterType = AdvancedFilterType.yearOnly;
    _selectedYearAdv = now.year;
    _selectedMonthAdv = null;
    _selectedQuarterAdv = null;
    _selectedWeekInMonthAdv = null;
    _customDateRangeAdv = null;
    fetchAdvancedDashboardDataClientSide();
  }

  Future<void> fetchSimpleDashboardMetricsClientSide() async {
    if (_isLoadingSimple) return;
    _isLoadingSimple = true;
    _errorSimple = null;
    if (_simpleMetrics == null) notifyListeners();
    developer.log("Fetching simple dashboard metrics CLIENT-SIDE...", name: "AdminDashboardProvider");
    try {
      int totalUsers = 0;
      try {
        final userProfilesResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID, collectionId: USER_PROFILES_COLLECTION_ID,
          queries: [aw.Query.limit(1)],
        );
        totalUsers = userProfilesResponse.total;
      } catch (e) {
        developer.log("Error fetching total users: $e", name: "AdminDashboardProvider.ClientError.TotalUsers");
        totalUsers = 0;
      }
      int newUsersLast7Days = 0;
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      try {
        final newUsersResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID, collectionId: USER_PROFILES_COLLECTION_ID,
          queries: [aw.Query.greaterThanEqual('\$createdAt', sevenDaysAgo.toIso8601String()), aw.Query.limit(1)],
        );
        newUsersLast7Days = newUsersResponse.total;
      } catch (e) {
        developer.log("Error fetching new users: $e", name: "AdminDashboardProvider.ClientError.NewUsers");
        newUsersLast7Days = 0;
      }
      int totalOrders = 0;
      double totalRevenue = 0.0;
      List<aw_models.Document> allOrderDocuments = [];
      int currentOffsetOrders = 0; int limitOrders = 100; bool hasMoreOrdersToFetch = true;
      try {
        while(hasMoreOrdersToFetch) {
          final ordersResponse = await _databases.listDocuments(
            databaseId: APPWRITE_DATABASE_ID, collectionId: ORDERS_COLLECTION_ID,
            queries: [aw.Query.limit(limitOrders), aw.Query.offset(currentOffsetOrders)],
          );
          allOrderDocuments.addAll(ordersResponse.documents);
          if (currentOffsetOrders == 0) totalOrders = ordersResponse.total;
          if (ordersResponse.documents.length < limitOrders) hasMoreOrdersToFetch = false;
          else currentOffsetOrders += limitOrders;
        }
        for (var orderDoc in allOrderDocuments) {
          totalRevenue += (orderDoc.data['finalTotalAmount'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (e) {
        developer.log("Error fetching orders for revenue/count: $e", name: "AdminDashboardProvider.ClientError.Orders");
      }
      List<ProductSalesData> topSellingProductsData = [];
      Map<String, int> productSaleCounts = {}; Map<String, String> productNames = {}; Map<String, String?> productOriginalIds = {};
      List<aw_models.Document> allOrderItemsDocuments = [];
      int currentOffsetItems = 0; int limitItems = 100; bool hasMoreItemsToFetch = true;
      try {
        while(hasMoreItemsToFetch) {
          final orderItemsResponse = await _databases.listDocuments(
            databaseId: APPWRITE_DATABASE_ID, collectionId: ORDER_ITEMS_COLLECTION_ID,
            queries: [aw.Query.limit(limitItems), aw.Query.offset(currentOffsetItems)],
          );
          allOrderItemsDocuments.addAll(orderItemsResponse.documents);
          if (orderItemsResponse.documents.length < limitItems) hasMoreItemsToFetch = false;
          else currentOffsetItems += limitItems;
        }
        for (var itemDoc in allOrderItemsDocuments) {
          final productId = itemDoc.data['productId'] as String?;
          final productName = itemDoc.data['productName'] as String? ?? 'N/A';
          final quantity = (itemDoc.data['quantity'] as num?)?.toInt() ?? 0;
          if (productId != null) {
            productSaleCounts[productId] = (productSaleCounts[productId] ?? 0) + quantity;
            if (!productNames.containsKey(productId)) {
              productNames[productId] = productName;
              productOriginalIds[productId] = productId;
            }
          }
        }
        final sortedProducts = productSaleCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        topSellingProductsData = sortedProducts.take(5).map((entry) => ProductSalesData(
          productNames[entry.key] ?? 'Unknown Product', entry.value, productId: productOriginalIds[entry.key],
        )).toList();
      } catch (e) {
        developer.log("Error fetching top selling products: $e", name: "AdminDashboardProvider.ClientError.TopProducts");
      }
      _simpleMetrics = {
        'totalUsers': totalUsers, 'newUsersLast7Days': newUsersLast7Days,
        'totalOrders': totalOrders, 'totalRevenue': totalRevenue,
        'topSellingProducts': topSellingProductsData.map((p) => {'name': p.productName, 'count': p.quantity, 'productId': p.productId}).toList(),
      };
      _topSellingProductsList = topSellingProductsData;
    } catch (e) {
      _errorSimple = e.toString();
      _simpleMetrics = {'totalUsers': 0, 'newUsersLast7Days': 0, 'totalOrders': 0, 'totalRevenue': 0.0, 'topSellingProducts': []};
      _topSellingProductsList = [];
      developer.log("Error fetching simple metrics CLIENT-SIDE: $_errorSimple", name: "AdminDashboardProvider.FatalError");
    } finally {
      _isLoadingSimple = false;
      notifyListeners();
    }
  }


  void setAdvancedFilterType(AdvancedFilterType type) {
    _selectedFilterType = type;
    final now = DateTime.now();
    _selectedYearAdv = now.year; // Luôn reset năm về hiện tại khi đổi kiểu lọc chính
    _customDateRangeAdv = null; // Reset custom range

    switch (type) {
      case AdvancedFilterType.weekMonthYear:
        _selectedMonthAdv = now.month;
        _selectedWeekInMonthAdv = 1; // Mặc định tuần 1
        _selectedQuarterAdv = ((_selectedMonthAdv! - 1) / 3).floor() + 1; // Tính quý từ tháng
        break;
      case AdvancedFilterType.monthYear:
        _selectedMonthAdv = now.month;
        _selectedQuarterAdv = null;
        _selectedWeekInMonthAdv = null;
        break;
      case AdvancedFilterType.quarterYear:
        _selectedQuarterAdv = ((now.month - 1) / 3).floor() + 1;
        _selectedMonthAdv = null;
        _selectedWeekInMonthAdv = null;
        break;
      case AdvancedFilterType.yearOnly:
      case AdvancedFilterType.dateRange: // Sẽ được set riêng
        _selectedMonthAdv = null;
        _selectedQuarterAdv = null;
        _selectedWeekInMonthAdv = null;
        break;
    }
    notifyListeners();
    if (type != AdvancedFilterType.dateRange) {
      fetchAdvancedDashboardDataClientSide();
    }
  }

  void setAdvancedFilterDetails({
    int? year,
    int? month,
    int? quarter,
    int? weekInMonth, // Đổi tên từ week sang weekInMonth
    DateTimeRange? dateRange,
  }) {
    bool needsFetch = false;

    if (year != null && _selectedYearAdv != year) {
      _selectedYearAdv = year;
      needsFetch = true;
    }
    if (month != null && _selectedMonthAdv != month) {
      _selectedMonthAdv = month;
      if (_selectedFilterType == AdvancedFilterType.weekMonthYear) {
        _selectedQuarterAdv = ((_selectedMonthAdv! - 1) / 3).floor() + 1;
        // Giữ nguyên tuần đã chọn hoặc reset về 1 nếu muốn
        // _selectedWeekInMonthAdv = 1;
      }
      needsFetch = true;
    }
    if (quarter != null && _selectedQuarterAdv != quarter) {
      _selectedQuarterAdv = quarter;
      // Nếu chọn quý, có thể muốn xóa chọn tháng/tuần cụ thể
      if (_selectedFilterType == AdvancedFilterType.quarterYear) {
        _selectedMonthAdv = null;
        _selectedWeekInMonthAdv = null;
      }
      needsFetch = true;
    }
    if (weekInMonth != null && _selectedWeekInMonthAdv != weekInMonth) {
      _selectedWeekInMonthAdv = weekInMonth;
      needsFetch = true;
    }
    if (dateRange != null && _customDateRangeAdv != dateRange) {
      _customDateRangeAdv = dateRange;
      _selectedFilterType = AdvancedFilterType.dateRange; // Tự động chuyển type
      needsFetch = true;
    }

    if (needsFetch) {
      notifyListeners();
      fetchAdvancedDashboardDataClientSide();
    }
  }

  Future<void> fetchAdvancedDashboardDataClientSide() async {
    if (_isLoadingAdvanced) return;
    _isLoadingAdvanced = true;
    _errorAdvanced = null;
    notifyListeners();

    DateTime startDate;
    DateTime endDate;

    developer.log(
        "Fetching advanced data CLIENT-SIDE for: Type: $_selectedFilterType, Year: $_selectedYearAdv, M: $_selectedMonthAdv, Q: $_selectedQuarterAdv, W: $_selectedWeekInMonthAdv, Range: $_customDateRangeAdv",
        name: "AdminDashboardProvider");

    try {
      switch (_selectedFilterType) {
        case AdvancedFilterType.yearOnly:
          startDate = DateTime(_selectedYearAdv, 1, 1);
          endDate = DateTime(_selectedYearAdv + 1, 1, 1);
          break;
        case AdvancedFilterType.quarterYear:
          if (_selectedQuarterAdv == null) throw Exception("Quý chưa được chọn.");
          int startMonthQ = (_selectedQuarterAdv! - 1) * 3 + 1;
          startDate = DateTime(_selectedYearAdv, startMonthQ, 1);
          endDate = (_selectedQuarterAdv == 4)
              ? DateTime(_selectedYearAdv + 1, 1, 1)
              : DateTime(_selectedYearAdv, startMonthQ + 3, 1);
          break;
        case AdvancedFilterType.monthYear:
          if (_selectedMonthAdv == null) throw Exception("Tháng chưa được chọn.");
          startDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, 1);
          endDate = (_selectedMonthAdv == 12)
              ? DateTime(_selectedYearAdv + 1, 1, 1)
              : DateTime(_selectedYearAdv, _selectedMonthAdv! + 1, 1);
          break;
        case AdvancedFilterType.weekMonthYear:
          if (_selectedMonthAdv == null || _selectedWeekInMonthAdv == null) throw Exception("Tháng hoặc Tuần trong tháng chưa được chọn.");
          if (_selectedWeekInMonthAdv == 1) startDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, 1);
          else if (_selectedWeekInMonthAdv == 2) startDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, 8);
          else if (_selectedWeekInMonthAdv == 3) startDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, 15);
          else if (_selectedWeekInMonthAdv == 4) startDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, 22);
          else throw Exception("Tuần trong tháng không hợp lệ.");

          if (_selectedWeekInMonthAdv! < 4) {
            endDate = DateTime(_selectedYearAdv, _selectedMonthAdv!, startDate.day + 7);
          } else { // Tuần 4: từ ngày 22 đến hết tháng
            endDate = (_selectedMonthAdv == 12)
                ? DateTime(_selectedYearAdv + 1, 1, 1)
                : DateTime(_selectedYearAdv, _selectedMonthAdv! + 1, 1);
          }
          break;
        case AdvancedFilterType.dateRange:
          if (_customDateRangeAdv == null) throw Exception("Khoảng ngày tùy chỉnh chưa được chọn.");
          startDate = _customDateRangeAdv!.start;
          endDate = _customDateRangeAdv!.end.add(const Duration(days: 1)); // Exclusive end
          break;
      }
    } catch (e) {
      developer.log("Error calculating date range: $e", name: "AdminDashboardProvider.DateError");
      _isLoadingAdvanced = false;
      _errorAdvanced = "Lỗi xác định khoảng thời gian: $e";
      _advancedSummary = null; _revenueOverTime = []; _ordersOverTime = [];
      _productsSoldOverTime = []; _categorySalesBreakdown = [];
      notifyListeners();
      return;
    }
    developer.log("Calculated date range for query: $startDate to $endDate", name: "AdminDashboardProvider");

    // ... (Phần logic fetch và xử lý dữ liệu orders, order_items, categories giữ nguyên như trước) ...
    // Đảm bảo phần này sử dụng đúng `startDate` và `endDate` vừa tính toán.
    // Và hàm _aggregateDataForTimeSeries, _aggregateProductsSoldForTimeSeries sử dụng
    // `chartGroupingPeriod` phù hợp.
    try {
      List<aw_models.Document> relevantOrdersDocs = [];
      int currentOffset = 0; const int limit = 100; bool hasMore = true;
      int totalOrdersInPeriod = 0;

      while (hasMore) {
        final ordersResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID, collectionId: ORDERS_COLLECTION_ID,
          queries: [
            aw.Query.greaterThanEqual('\$createdAt', startDate.toIso8601String()),
            aw.Query.lessThan('\$createdAt', endDate.toIso8601String()),
            aw.Query.limit(limit), aw.Query.offset(currentOffset),
            aw.Query.orderDesc('\$createdAt')
          ],
        );
        relevantOrdersDocs.addAll(ordersResponse.documents);
        if (currentOffset == 0) {
          final totalQueryResponse = await _databases.listDocuments(
              databaseId: APPWRITE_DATABASE_ID, collectionId: ORDERS_COLLECTION_ID,
              queries: [
                aw.Query.greaterThanEqual('\$createdAt', startDate.toIso8601String()),
                aw.Query.lessThan('\$createdAt', endDate.toIso8601String()),
                aw.Query.limit(1)
              ]
          );
          totalOrdersInPeriod = totalQueryResponse.total;
        }
        if (ordersResponse.documents.length < limit) hasMore = false;
        else currentOffset += limit;
      }
      developer.log("Fetched ${relevantOrdersDocs.length} of $totalOrdersInPeriod orders for the period.", name: "AdminDashboardProvider");

      double currentPeriodRevenue = 0; int currentPeriodProductsSoldCount = 0;
      List<String> orderIdsInPeriod = relevantOrdersDocs.map((doc) => doc.$id).toList();
      Map<String, List<aw_models.Document>> orderItemsByOrderId = {};

      if (orderIdsInPeriod.isNotEmpty) {
        List<String> orderItemQueriesStrings = [aw.Query.limit(100).toString()];
        if (orderIdsInPeriod.length <= 2000) { // Appwrite limit for Query.equal array
          orderItemQueriesStrings.add(aw.Query.equal('orderId', orderIdsInPeriod).toString());
        }
        List<aw_models.Document> allRelevantOrderItemsDocs = [];
        int currentOffsetOI = 0; const int limitOI = 100; bool hasMoreOI = true;
        while(hasMoreOI){
          List<String> currentBatchQueriesStrings = List.from(orderItemQueriesStrings);
          currentBatchQueriesStrings.add(aw.Query.offset(currentOffsetOI).toString());
          final itemsResponse = await _databases.listDocuments(
              databaseId: APPWRITE_DATABASE_ID, collectionId: ORDER_ITEMS_COLLECTION_ID,
              queries: currentBatchQueriesStrings
          );
          allRelevantOrderItemsDocs.addAll(itemsResponse.documents);
          if(itemsResponse.documents.length < limitOI) hasMoreOI = false;
          else currentOffsetOI += limitOI;
        }
        for (var itemDoc in allRelevantOrderItemsDocs) {
          final orderId = itemDoc.data['orderId'] as String;
          if (orderIdsInPeriod.contains(orderId)) {
            orderItemsByOrderId.putIfAbsent(orderId, () => []).add(itemDoc);
            currentPeriodProductsSoldCount += (itemDoc.data['quantity'] as num?)?.toInt() ?? 0;
          }
        }
      }
      for (var orderDoc in relevantOrdersDocs) {
        currentPeriodRevenue += (orderDoc.data['finalTotalAmount'] as num?)?.toDouble() ?? 0.0;
      }
      _advancedSummary = {
        'totalOrders': totalOrdersInPeriod, 'totalRevenue': currentPeriodRevenue,
        'totalProductsSold': currentPeriodProductsSoldCount,
      };

      String chartGroupingPeriod = 'daily';
      switch (_selectedFilterType) {
        case AdvancedFilterType.yearOnly: chartGroupingPeriod = 'monthly_in_year'; break;
        case AdvancedFilterType.quarterYear: chartGroupingPeriod = 'monthly_in_quarter'; break;
        case AdvancedFilterType.monthYear: chartGroupingPeriod = 'daily_in_month'; break;
        case AdvancedFilterType.weekMonthYear: chartGroupingPeriod = 'daily_in_week'; break;
        case AdvancedFilterType.dateRange:
          if(_customDateRangeAdv != null && _customDateRangeAdv!.duration.inDays > 90) chartGroupingPeriod = 'monthly_in_year';
          else if(_customDateRangeAdv != null && _customDateRangeAdv!.duration.inDays > 30) chartGroupingPeriod = 'weekly';
          else chartGroupingPeriod = 'daily';
          break;
      }

      _revenueOverTime = _aggregateDataForTimeSeries(relevantOrdersDocs, (doc) => (doc.data['finalTotalAmount'] as num?)?.toDouble() ?? 0.0, startDate, endDate, chartGroupingPeriod);
      _ordersOverTime = _aggregateDataForTimeSeries(relevantOrdersDocs, (doc) => 1.0, startDate, endDate, chartGroupingPeriod);
      List<MapEntry<DateTime, int>> productQuantitiesByDate = [];
      for(var orderDoc in relevantOrdersDocs) {
        final orderDate = DateTime.tryParse(orderDoc.$createdAt ?? '');
        if (orderDate == null) continue;
        final itemsForThisOrder = orderItemsByOrderId[orderDoc.$id] ?? [];
        for (var itemDoc in itemsForThisOrder) {
          productQuantitiesByDate.add(MapEntry(orderDate, (itemDoc.data['quantity'] as num?)?.toInt() ?? 0));
        }
      }
      _productsSoldOverTime = _aggregateProductsSoldForTimeSeries(productQuantitiesByDate, startDate, endDate, chartGroupingPeriod);

      Map<String, double> revenueByCategory = {}; Map<String, int> quantityByCategory = {}; Map<String, String> categoryIdToName = {};
      try {
        final categoriesResponse = await _databases.listDocuments(databaseId: APPWRITE_DATABASE_ID, collectionId: CATEGORIES_COLLECTION_ID, queries: [aw.Query.limit(100)]);
        for (var catDoc in categoriesResponse.documents) categoryIdToName[catDoc.$id] = catDoc.data['name'] as String? ?? 'N/A';
      } catch (e) { developer.log("Error fetching categories: $e", name: "AdminDashboardProvider.ClientError.Categories"); }
      Map<String, String?> productToCategoryIdCache = {};
      for (var orderId in orderIdsInPeriod) {
        final items = orderItemsByOrderId[orderId] ?? [];
        for (var itemDoc in items) {
          String? categoryId = itemDoc.data['categoryId'] as String?;
          final productId = itemDoc.data['productId'] as String?;
          if (categoryId == null && productId != null) {
            if (productToCategoryIdCache.containsKey(productId)) categoryId = productToCategoryIdCache[productId];
            else {
              try {
                final productDoc = await _databases.getDocument(databaseId: APPWRITE_DATABASE_ID, collectionId: PRODUCTS_COLLECTION_ID, documentId: productId);
                categoryId = productDoc.data['categoryId'] as String?; productToCategoryIdCache[productId] = categoryId;
              } catch (e) { developer.log("Error fetching product $productId for category: $e", name: "AdminDashboardProvider.ClientError.ProductCategory");}
            }
          }
          if (categoryId != null) {
            final revenue = (itemDoc.data['priceAtPurchase'] as num?)?.toDouble() ?? 0.0;
            final quantity = (itemDoc.data['quantity'] as num?)?.toInt() ?? 0;
            revenueByCategory[categoryId] = (revenueByCategory[categoryId] ?? 0) + (revenue * quantity);
            quantityByCategory[categoryId] = (quantityByCategory[categoryId] ?? 0) + quantity;
          }
        }
      }
      _categorySalesBreakdown = revenueByCategory.entries.map((entry) => CategorySalesData(
          categoryIdToName[entry.key] ?? entry.key, entry.value, quantityByCategory[entry.key] ?? 0, categoryId: entry.key
      )).toList()..sort((a,b) => b.revenue.compareTo(a.revenue));
      developer.log("Advanced data fetched CLIENT-SIDE. Summary: $_advancedSummary, RevenueTrend points: ${_revenueOverTime.length}", name: "AdminDashboardProvider.Success");

    } catch (e) {
      _errorAdvanced = e.toString();
      _advancedSummary = null; _revenueOverTime = []; _ordersOverTime = [];
      _productsSoldOverTime = []; _categorySalesBreakdown = [];
      developer.log("Error fetching advanced data CLIENT-SIDE: $_errorAdvanced", name: "AdminDashboardProvider.FatalError");
    } finally {
      _isLoadingAdvanced = false;
      notifyListeners();
    }
  }


  List<TimeSeriesData> _aggregateDataForTimeSeries(
      List<aw_models.Document> orders,
      double Function(aw_models.Document) getValue,
      DateTime reportStartDate,
      DateTime reportEndDate,
      String chartGroupingPeriod) {
    Map<DateTime, double> aggregatedData = {};
    for (var orderDoc in orders) {
      final orderDate = DateTime.tryParse(orderDoc.$createdAt ?? '');
      if (orderDate == null || orderDate.isBefore(reportStartDate) || orderDate.isAfter(reportEndDate)) continue;
      DateTime keyDate;
      switch (chartGroupingPeriod) {
        case 'weekly':
          keyDate = orderDate.subtract(Duration(days: orderDate.weekday - 1));
          keyDate = DateTime(keyDate.year, keyDate.month, keyDate.day); break;
        case 'monthly_in_year':
          keyDate = DateTime(orderDate.year, orderDate.month, 1); break;
        case 'monthly_in_quarter': // Nếu muốn hiển thị theo tháng trong quý
          keyDate = DateTime(orderDate.year, orderDate.month, 1); break;
        case 'daily_in_month': // Nếu muốn hiển thị theo ngày trong tháng
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'daily_in_week': // Nếu muốn hiển thị theo ngày trong tuần
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'daily_in_quarter_month': // Dùng chung cho hiển thị ngày trong tháng/quý
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'annually': // Hiển thị theo năm (ít dùng cho trend chi tiết)
          keyDate = DateTime(orderDate.year, 1, 1); break;
        case 'daily':
        default:
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
      }
      aggregatedData[keyDate] = (aggregatedData[keyDate] ?? 0) + getValue(orderDoc);
    }
    return aggregatedData.entries.map((entry) => TimeSeriesData(entry.key, entry.value)).toList()..sort((a, b) => a.time.compareTo(b.time));
  }

  List<TimeSeriesData> _aggregateProductsSoldForTimeSeries(
      List<MapEntry<DateTime, int>> productQuantitiesByDate,
      DateTime reportStartDate,
      DateTime reportEndDate,
      String chartGroupingPeriod) {
    Map<DateTime, double> aggregatedData = {};
    for (var entry in productQuantitiesByDate) {
      final orderDate = entry.key; final quantity = entry.value;
      if (orderDate.isBefore(reportStartDate) || orderDate.isAfter(reportEndDate)) continue;
      DateTime keyDate;
      switch (chartGroupingPeriod) {
        case 'weekly':
          keyDate = orderDate.subtract(Duration(days: orderDate.weekday - 1));
          keyDate = DateTime(keyDate.year, keyDate.month, keyDate.day); break;
        case 'monthly_in_year':
          keyDate = DateTime(orderDate.year, orderDate.month, 1); break;
        case 'monthly_in_quarter':
          keyDate = DateTime(orderDate.year, orderDate.month, 1); break;
        case 'daily_in_month':
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'daily_in_week':
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'daily_in_quarter_month':
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
        case 'annually':
          keyDate = DateTime(orderDate.year, 1, 1); break;
        case 'daily':
        default:
          keyDate = DateTime(orderDate.year, orderDate.month, orderDate.day); break;
      }
      aggregatedData[keyDate] = (aggregatedData[keyDate] ?? 0) + quantity.toDouble();
    }
    return aggregatedData.entries.map((entry) => TimeSeriesData(entry.key, entry.value)).toList()..sort((a, b) => a.time.compareTo(b.time));
  }
}
