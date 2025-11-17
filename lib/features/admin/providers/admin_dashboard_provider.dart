// lib/features/admin/providers/admin_dashboard_provider.dart (MODIFIED FOR BOOKINGS/TOURS)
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
const String BOOKINGS_COLLECTION_ID = 'bookings'; // Modified from ORDERS_COLLECTION_ID
const String TOURS_COLLECTION_ID = 'tours';       // Modified from PRODUCTS_COLLECTION_ID
// ORDER_ITEMS_COLLECTION_ID is removed as booking items are self-contained.
const String CATEGORIES_COLLECTION_ID = 'categories';

// Models (MODIFIED)
class TourSalesData {
  final String tourName;
  final int bookingsCount; // Number of times this tour was booked
  final int peopleCount;    // Total number of people booked for this tour
  final String? tourId;
  TourSalesData(this.tourName, this.bookingsCount, this.peopleCount, {this.tourId});
}
class TimeSeriesData {
  final DateTime time;
  final double value;
  TimeSeriesData(this.time, this.value);
}
class CategorySalesData {
  final String categoryName;
  final double revenue;
  final int bookingsCount; // Total bookings in this category
  final String? categoryId;
  CategorySalesData(this.categoryName, this.revenue, this.bookingsCount, {this.categoryId});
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
  List<TourSalesData> _topSellingToursList = []; // Modified list name and type
  bool _isLoadingSimple = false;
  String? _errorSimple;

  Map<String, dynamic>? get simpleMetrics => _simpleMetrics;
  List<TourSalesData> get topSellingToursList => _topSellingToursList;
  bool get isLoadingSimple => _isLoadingSimple;
  String? get errorSimple => _errorSimple;

  // Advanced Dashboard State
  Map<String, dynamic>? _advancedSummary;
  List<TimeSeriesData> _revenueOverTime = [];
  List<TimeSeriesData> _bookingsOverTime = [];   // Modified from _ordersOverTime
  List<TimeSeriesData> _peopleBookedOverTime = []; // Modified from _productsSoldOverTime
  List<CategorySalesData> _categorySalesBreakdown = [];

  bool _isLoadingAdvanced = false;
  String? _errorAdvanced;

  AdvancedFilterType _selectedFilterType = AdvancedFilterType.yearOnly;
  int _selectedYearAdv = DateTime.now().year;
  int? _selectedMonthAdv;
  int? _selectedQuarterAdv;
  int? _selectedWeekInMonthAdv;
  DateTimeRange? _customDateRangeAdv;

  AdvancedFilterType get selectedFilterType => _selectedFilterType;
  int get selectedYearAdv => _selectedYearAdv;
  int? get selectedMonthAdv => _selectedMonthAdv;
  int? get selectedQuarterAdv => _selectedQuarterAdv;
  int? get selectedWeekInMonthAdv => _selectedWeekInMonthAdv;
  DateTimeRange? get customDateRangeAdv => _customDateRangeAdv;

  Map<String, dynamic>? get advancedSummary => _advancedSummary;
  List<TimeSeriesData> get revenueOverTime => _revenueOverTime;
  List<TimeSeriesData> get bookingsOverTime => _bookingsOverTime; // Modified getter
  List<TimeSeriesData> get peopleBookedOverTime => _peopleBookedOverTime; // Modified getter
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

  // --- MODIFIED LOGIC FOR SIMPLE DASHBOARD (Bookings/Tours) ---
  Future<void> fetchSimpleDashboardMetricsClientSide() async {
    if (_isLoadingSimple) return;
    _isLoadingSimple = true;
    _errorSimple = null;
    if (_simpleMetrics == null) notifyListeners();
    developer.log("Fetching simple dashboard metrics CLIENT-SIDE (Bookings/Tours)...", name: "AdminDashboardProvider");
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

      int totalBookings = 0; // Modified variable name
      double totalRevenue = 0.0;
      List<aw_models.Document> allBookingDocuments = []; // Modified list name
      int currentOffsetBookings = 0; int limitBookings = 100; bool hasMoreBookingsToFetch = true; // Modified variable names

      try {
        while(hasMoreBookingsToFetch) {
          final bookingsResponse = await _databases.listDocuments( // Modified collection ID
            databaseId: APPWRITE_DATABASE_ID, collectionId: BOOKINGS_COLLECTION_ID,
            queries: [aw.Query.limit(limitBookings), aw.Query.offset(currentOffsetBookings)],
          );
          allBookingDocuments.addAll(bookingsResponse.documents);
          if (currentOffsetBookings == 0) totalBookings = bookingsResponse.total; // Use totalBookings
          if (bookingsResponse.documents.length < limitBookings) hasMoreBookingsToFetch = false;
          else currentOffsetBookings += limitBookings;
        }
        for (var bookingDoc in allBookingDocuments) {
          totalRevenue += (bookingDoc.data['totalAmount'] as num?)?.toDouble() ?? 0.0; // Use 'totalAmount' from Booking model
        }
      } catch (e) {
        developer.log("Error fetching bookings for revenue/count: $e", name: "AdminDashboardProvider.ClientError.Bookings");
      }

      List<TourSalesData> topSellingToursData = []; // Modified list name and type
      Map<String, int> tourBookingCounts = {}; // Counts number of bookings
      Map<String, int> tourPeopleCounts = {};  // Counts total people booked
      Map<String, String> tourNames = {};
      Map<String, String?> tourOriginalIds = {};

      try {
        for (var bookingDoc in allBookingDocuments) {
          final tourId = bookingDoc.data['tourId'] as String?;
          final tourName = bookingDoc.data['tourName'] as String? ?? 'N/A';
          final numberOfPeople = (bookingDoc.data['numberOfPeople'] as num?)?.toInt() ?? 0; // Get people count

          if (tourId != null) {
            tourBookingCounts[tourId] = (tourBookingCounts[tourId] ?? 0) + 1; // Count as 1 booking
            tourPeopleCounts[tourId] = (tourPeopleCounts[tourId] ?? 0) + numberOfPeople;

            if (!tourNames.containsKey(tourId)) {
              tourNames[tourId] = tourName;
              tourOriginalIds[tourId] = tourId;
            }
          }
        }

        final sortedTours = tourBookingCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

        topSellingToursData = sortedTours.take(5).map((entry) {
          final tourId = entry.key;
          return TourSalesData(
            tourNames[tourId] ?? 'Unknown Tour',
            entry.value, // bookingsCount
            tourPeopleCounts[tourId] ?? 0, // peopleCount
            tourId: tourOriginalIds[tourId],
          );
        }).toList();

      } catch (e) {
        developer.log("Error fetching top selling tours: $e", name: "AdminDashboardProvider.ClientError.TopTours");
      }

      _simpleMetrics = {
        'totalUsers': totalUsers, 'newUsersLast7Days': newUsersLast7Days,
        'totalBookings': totalBookings, // Modified key name
        'totalRevenue': totalRevenue,
        'topSellingTours': topSellingToursData.map((p) => {'name': p.tourName, 'bookingsCount': p.bookingsCount, 'peopleCount': p.peopleCount, 'tourId': p.tourId}).toList(), // Modified key names
      };
      _topSellingToursList = topSellingToursData; // Modified list name
    } catch (e) {
      _errorSimple = e.toString();
      _simpleMetrics = {'totalUsers': 0, 'newUsersLast7Days': 0, 'totalBookings': 0, 'totalRevenue': 0.0, 'topSellingTours': []};
      _topSellingToursList = [];
      developer.log("Error fetching simple metrics CLIENT-SIDE: $_errorSimple", name: "AdminDashboardProvider.FatalError");
    } finally {
      _isLoadingSimple = false;
      notifyListeners();
    }
  }
  // --- END MODIFIED LOGIC FOR SIMPLE DASHBOARD ---


  void setAdvancedFilterType(AdvancedFilterType type) {
    _selectedFilterType = type;
    final now = DateTime.now();
    _selectedYearAdv = now.year;
    _customDateRangeAdv = null;

    switch (type) {
      case AdvancedFilterType.weekMonthYear:
        _selectedMonthAdv = now.month;
        _selectedWeekInMonthAdv = 1;
        _selectedQuarterAdv = ((_selectedMonthAdv! - 1) / 3).floor() + 1;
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
      case AdvancedFilterType.dateRange:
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
    int? weekInMonth,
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
      }
      needsFetch = true;
    }
    if (quarter != null && _selectedQuarterAdv != quarter) {
      _selectedQuarterAdv = quarter;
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
      _selectedFilterType = AdvancedFilterType.dateRange;
      needsFetch = true;
    }

    if (needsFetch) {
      notifyListeners();
      fetchAdvancedDashboardDataClientSide();
    }
  }

  // --- MODIFIED LOGIC FOR ADVANCED DASHBOARD (Bookings/Tours) ---
  Future<void> fetchAdvancedDashboardDataClientSide() async {
    if (_isLoadingAdvanced) return;
    _isLoadingAdvanced = true;
    _errorAdvanced = null;
    notifyListeners();

    DateTime startDate;
    DateTime endDate;

    developer.log(
        "Fetching advanced data CLIENT-SIDE (Bookings/Tours) for: Type: $_selectedFilterType, Year: $_selectedYearAdv, M: $_selectedMonthAdv, Q: $_selectedQuarterAdv, W: $_selectedWeekInMonthAdv, Range: $_customDateRangeAdv",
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
          } else {
            endDate = (_selectedMonthAdv == 12)
                ? DateTime(_selectedYearAdv + 1, 1, 1)
                : DateTime(_selectedYearAdv, _selectedMonthAdv! + 1, 1);
          }
          break;
        case AdvancedFilterType.dateRange:
          if (_customDateRangeAdv == null) throw Exception("Khoảng ngày tùy chỉnh chưa được chọn.");
          startDate = _customDateRangeAdv!.start;
          endDate = _customDateRangeAdv!.end.add(const Duration(days: 1));
          break;
      }
    } catch (e) {
      developer.log("Error calculating date range: $e", name: "AdminDashboardProvider.DateError");
      _isLoadingAdvanced = false;
      _errorAdvanced = "Lỗi xác định khoảng thời gian: $e";
      _advancedSummary = null; _revenueOverTime = []; _bookingsOverTime = [];
      _peopleBookedOverTime = []; _categorySalesBreakdown = [];
      notifyListeners();
      return;
    }
    developer.log("Calculated date range for query: $startDate to $endDate", name: "AdminDashboardProvider");

    try {
      // 1. Fetch relevant Bookings
      List<aw_models.Document> relevantBookingsDocs = [];
      int currentOffset = 0; const int limit = 100; bool hasMore = true;
      int totalBookingsInPeriod = 0;

      while (hasMore) {
        final bookingsResponse = await _databases.listDocuments(
          databaseId: APPWRITE_DATABASE_ID, collectionId: BOOKINGS_COLLECTION_ID, // Changed collection
          queries: [
            aw.Query.greaterThanEqual('\$createdAt', startDate.toIso8601String()),
            aw.Query.lessThan('\$createdAt', endDate.toIso8601String()),
            aw.Query.limit(limit), aw.Query.offset(currentOffset),
            aw.Query.orderDesc('\$createdAt')
          ],
        );
        relevantBookingsDocs.addAll(bookingsResponse.documents);
        if (currentOffset == 0) {
          final totalQueryResponse = await _databases.listDocuments(
              databaseId: APPWRITE_DATABASE_ID, collectionId: BOOKINGS_COLLECTION_ID,
              queries: [
                aw.Query.greaterThanEqual('\$createdAt', startDate.toIso8601String()),
                aw.Query.lessThan('\$createdAt', endDate.toIso8601String()),
                aw.Query.limit(1)
              ]
          );
          totalBookingsInPeriod = totalQueryResponse.total;
        }
        if (bookingsResponse.documents.length < limit) hasMore = false;
        else currentOffset += limit;
      }
      developer.log("Fetched ${relevantBookingsDocs.length} of $totalBookingsInPeriod bookings for the period.", name: "AdminDashboardProvider");

      // 2. Calculate Summary Metrics & Tour Category Cache
      double currentPeriodRevenue = 0;
      int currentPeriodPeopleBookedCount = 0;
      Map<String, String?> tourIdToCategoryIdCache = {};

      for (var bookingDoc in relevantBookingsDocs) {
        currentPeriodRevenue += (bookingDoc.data['totalAmount'] as num?)?.toDouble() ?? 0.0;
        currentPeriodPeopleBookedCount += (bookingDoc.data['numberOfPeople'] as num?)?.toInt() ?? 0;

        final tourId = bookingDoc.data['tourId'] as String?;
        if (tourId != null && !tourIdToCategoryIdCache.containsKey(tourId)) {
          try {
            final tourDoc = await _databases.getDocument(databaseId: APPWRITE_DATABASE_ID, collectionId: TOURS_COLLECTION_ID, documentId: tourId);
            tourIdToCategoryIdCache[tourId] = tourDoc.data['categoryId'] as String?;
          } catch (e) {
            developer.log("Error fetching tour $tourId for category: $e", name: "AdminDashboardProvider.ClientError.TourCategory");
            tourIdToCategoryIdCache[tourId] = null;
          }
        }
      }

      _advancedSummary = {
        'totalBookings': totalBookingsInPeriod, // Modified key
        'totalRevenue': currentPeriodRevenue,
        'totalPeopleBooked': currentPeriodPeopleBookedCount, // Modified key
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

      // 3. Aggregate Time Series Data
      // Revenue
      _revenueOverTime = _aggregateDataForTimeSeries(relevantBookingsDocs, (doc) => (doc.data['totalAmount'] as num?)?.toDouble() ?? 0.0, startDate, endDate, chartGroupingPeriod);

      // Bookings Count
      _bookingsOverTime = _aggregateDataForTimeSeries(relevantBookingsDocs, (doc) => 1.0, startDate, endDate, chartGroupingPeriod); // Modified list name

      // People Booked
      List<MapEntry<DateTime, int>> peopleBookedQuantitiesByDate = [];
      for(var bookingDoc in relevantBookingsDocs) {
        final bookingDate = DateTime.tryParse(bookingDoc.$createdAt ?? '');
        if (bookingDate == null) continue;
        peopleBookedQuantitiesByDate.add(MapEntry(bookingDate, (bookingDoc.data['numberOfPeople'] as num?)?.toInt() ?? 0));
      }
      _peopleBookedOverTime = _aggregateProductsSoldForTimeSeries(peopleBookedQuantitiesByDate, startDate, endDate, chartGroupingPeriod); // Modified list name

      // 4. Category Breakdown
      Map<String, double> revenueByCategory = {};
      Map<String, int> bookingsCountByCategory = {};
      Map<String, String> categoryIdToName = {};

      try {
        final categoriesResponse = await _databases.listDocuments(databaseId: APPWRITE_DATABASE_ID, collectionId: CATEGORIES_COLLECTION_ID, queries: [aw.Query.limit(100)]);
        for (var catDoc in categoriesResponse.documents) categoryIdToName[catDoc.$id] = catDoc.data['name'] as String? ?? 'N/A';
      } catch (e) { developer.log("Error fetching categories: $e", name: "AdminDashboardProvider.ClientError.Categories"); }

      for (var bookingDoc in relevantBookingsDocs) {
        final tourId = bookingDoc.data['tourId'] as String?;
        final categoryId = tourId != null ? tourIdToCategoryIdCache[tourId] : null;

        if (categoryId != null) {
          final revenue = (bookingDoc.data['totalAmount'] as num?)?.toDouble() ?? 0.0;

          bookingsCountByCategory[categoryId] = (bookingsCountByCategory[categoryId] ?? 0) + 1;
          revenueByCategory[categoryId] = (revenueByCategory[categoryId] ?? 0) + revenue;
        }
      }

      _categorySalesBreakdown = revenueByCategory.entries.map((entry) => CategorySalesData(
          categoryIdToName[entry.key] ?? entry.key,
          entry.value,
          bookingsCountByCategory[entry.key] ?? 0,
          categoryId: entry.key
      )).toList()..sort((a,b) => b.revenue.compareTo(a.revenue));

      developer.log("Advanced data fetched CLIENT-SIDE. Summary: $_advancedSummary, RevenueTrend points: ${_revenueOverTime.length}", name: "AdminDashboardProvider.Success");

    } catch (e) {
      _errorAdvanced = e.toString();
      _advancedSummary = null; _revenueOverTime = []; _bookingsOverTime = [];
      _peopleBookedOverTime = []; _categorySalesBreakdown = [];
      developer.log("Error fetching advanced data CLIENT-SIDE: $_errorAdvanced", name: "AdminDashboardProvider.FatalError");
    } finally {
      _isLoadingAdvanced = false;
      notifyListeners();
    }
  }
  // --- END MODIFIED LOGIC FOR ADVANCED DASHBOARD ---


  List<TimeSeriesData> _aggregateDataForTimeSeries(
      List<aw_models.Document> documents,
      double Function(aw_models.Document) getValue,
      DateTime reportStartDate,
      DateTime reportEndDate,
      String chartGroupingPeriod) {
    Map<DateTime, double> aggregatedData = {};
    for (var doc in documents) {
      final docDate = DateTime.tryParse(doc.$createdAt ?? '');
      if (docDate == null || docDate.isBefore(reportStartDate) || docDate.isAfter(reportEndDate)) continue;
      DateTime keyDate;
      switch (chartGroupingPeriod) {
        case 'weekly':
          keyDate = docDate.subtract(Duration(days: docDate.weekday - 1));
          keyDate = DateTime(keyDate.year, keyDate.month, keyDate.day); break;
        case 'monthly_in_year':
          keyDate = DateTime(docDate.year, docDate.month, 1); break;
        case 'monthly_in_quarter':
          keyDate = DateTime(docDate.year, docDate.month, 1); break;
        case 'daily_in_month':
          keyDate = DateTime(docDate.year, docDate.month, docDate.day); break;
        case 'daily_in_week':
          keyDate = DateTime(docDate.year, docDate.month, docDate.day); break;
        case 'daily_in_quarter_month':
          keyDate = DateTime(docDate.year, docDate.month, docDate.day); break;
        case 'annually':
          keyDate = DateTime(docDate.year, 1, 1); break;
        case 'daily':
        default:
          keyDate = DateTime(docDate.year, docDate.month, docDate.day); break;
      }
      aggregatedData[keyDate] = (aggregatedData[keyDate] ?? 0) + getValue(doc);
    }
    return aggregatedData.entries.map((entry) => TimeSeriesData(entry.key, entry.value)).toList()..sort((a, b) => a.time.compareTo(b.time));
  }

  // Renamed from _aggregateProductsSoldForTimeSeries for clarity (used for people booked)
  List<TimeSeriesData> _aggregateProductsSoldForTimeSeries(
      List<MapEntry<DateTime, int>> quantitiesByDate,
      DateTime reportStartDate,
      DateTime reportEndDate,
      String chartGroupingPeriod) {
    Map<DateTime, double> aggregatedData = {};
    for (var entry in quantitiesByDate) {
      final date = entry.key; final quantity = entry.value;
      if (date.isBefore(reportStartDate) || date.isAfter(reportEndDate)) continue;
      DateTime keyDate;
      switch (chartGroupingPeriod) {
        case 'weekly':
          keyDate = date.subtract(Duration(days: date.weekday - 1));
          keyDate = DateTime(keyDate.year, keyDate.month, keyDate.day); break;
        case 'monthly_in_year':
          keyDate = DateTime(date.year, date.month, 1); break;
        case 'monthly_in_quarter':
          keyDate = DateTime(date.year, date.month, 1); break;
        case 'daily_in_month':
          keyDate = DateTime(date.year, date.month, date.day); break;
        case 'daily_in_week':
          keyDate = DateTime(date.year, date.month, date.day); break;
        case 'daily_in_quarter_month':
          keyDate = DateTime(date.year, date.month, date.day); break;
        case 'annually':
          keyDate = DateTime(date.year, 1, 1); break;
        case 'daily':
        default:
          keyDate = DateTime(date.year, date.month, date.day); break;
      }
      aggregatedData[keyDate] = (aggregatedData[keyDate] ?? 0) + quantity.toDouble();
    }
    return aggregatedData.entries.map((entry) => TimeSeriesData(entry.key, entry.value)).toList()..sort((a, b) => a.time.compareTo(b.time));
  }
}