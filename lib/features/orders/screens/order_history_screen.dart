// lib/features/orders/screens/order_history_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:final_project/providers/auth_provider.dart';
// import 'package:final_project/providers/order_provider.dart'; // XÓA
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
// import 'package:final_project/features/cart/screens/cart_screen.dart'; // XÓA
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/orders/screens/order_detail_screen_user.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'dart:developer' as developer;

// IMPORT MỚI (ĐÃ CÓ)
import 'package:final_project/providers/booking_provider.dart';
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/providers/tour_provider.dart';
// import 'package:final_project/models/appwrite_order.dart'; // XÓA
// import 'package:final_project/models/appwrite_order_item.dart'; // XÓA
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/chat_provider.dart';
import 'package:final_project/features/support/screens/support_chat_screen.dart';

const double kMobileLayoutBreakpoint = 768.0;

class OrderHistoryScreen extends StatefulWidget {
  static const String routeName = '/order-history';
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  final double _maxContentWidth = 800.0;
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  bool _isLoading = false;
  String? _error;

  // SỬA: Chỉ dùng AppwriteBooking
  List<AppwriteBooking> _unifiedHistory = [];

  int _currentMobileTabIndex = 1;
  bool _didRunInitialSetup = false;
  String? _selectedStatusFilter;

  // =================================================================
  // #### SỬA LỖI 3: Cập nhật bộ lọc trạng thái ####
  // =================================================================
  final Map<String, String> _statusFilters = {
    'all': 'Tất cả',
    'pending': 'Đang xác nhận',
    'paid': 'Đã thanh toán',
    'completed': 'Đã hoàn thành',
    'cancelled': 'Đã hủy',
  };
  // =================================================================

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statusFilters.length, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) {
      setState(() {
        _selectedStatusFilter = _statusFilters.keys.elementAt(_tabController.index);
      });
      _loadData(refresh: true);
    }
  }

  void _onScroll() {
    // (Bạn có thể thêm logic tải thêm trang ở đây nếu muốn)
  }

  String? _getStatusFilter() {
    if (_selectedStatusFilter == 'all') return null;
    return _selectedStatusFilter;
  }

  // =================================================================
  // #### SỬA LỖI 2: Xóa logic 'OrderProvider' khỏi hàm tải dữ liệu ####
  // =================================================================
  Future<void> _loadData({bool refresh = true}) async {
    if (_isLoading) return;
    setState(() { _isLoading = true; _error = null; });

    // XÓA: OrderProvider
    // final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    final status = _getStatusFilter(); // Status bây giờ là 'pending', 'paid', v.v.

    // XÓA: Toàn bộ logic mapping cũ
    String? bookingStatus = status;

    try {
      // XÓA: Future.wait và orderProvider.fetchUserOrders
      await bookingProvider.fetchUserBookings(refresh: refresh, statusFilter: bookingStatus);

      // SỬA: combinedList giờ chỉ chứa AppwriteBooking
      List<AppwriteBooking> combinedList = [];
      // XÓA: combinedList.addAll(orderProvider.orders);
      combinedList.addAll(bookingProvider.bookings);

      // Sắp xếp theo ngày tạo mới nhất (đã đơn giản hóa)
      combinedList.sort((a, b) {
        DateTime dateA = a.createdAt;
        DateTime dateB = b.createdAt;
        return dateB.compareTo(dateA);
      });

      if (mounted) {
        setState(() {
          _unifiedHistory = combinedList;
        });
      }

    } catch (e) {
      developer.log("Lỗi tải lịch sử: $e", name: "OrderHistoryScreen");
      if (mounted) {
        setState(() { _error = "Không thể tải lịch sử."; });
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }
  // =================================================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didRunInitialSetup) {
      _loadData(refresh: true);
      _didRunInitialSetup = true;
    }
  }

  void _onSearchSubmitted(BuildContext context, String query) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      LandingScreen.routeName,
          (route) => false,
      arguments: {'initialSearchQuery': query},
    );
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

  // =================================================================
  // #### SỬA LỖI 3: Cập nhật hàm hiển thị text cho trạng thái ####
  // =================================================================
  String _getDisplayOrderStatus(String status, bool isBooking) {
    if (isBooking) {
      switch (status.toLowerCase().trim()) {
        case 'pending': return 'Đang xác nhận'; // Sửa
        case 'confirmed': return 'Chờ thanh toán'; // Thêm
        case 'paid': return 'Đã thanh toán'; // Thêm
        case 'completed':
        case 'delivered':
        case 'hoàn thành':
        case 'đã hoàn thành':
          return 'Đã hoàn thành';
        case 'cancelled': return 'Đã hủy';
        default: return status;
      }
    } else {
      // Logic này sẽ không còn được sử dụng, nhưng để lại cho an toàn
      return status;
    }
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toLowerCase().trim()) {
      case 'pending': // Sửa
        return Colors.orange.shade700;
      case 'confirmed': // Sửa
        return Colors.blue.shade600;
      case 'paid': // Thêm
        return Colors.teal.shade600;
      case 'completed':
      case 'delivered':
      case 'hoàn thành':
      case 'đã hoàn thành':
        return Colors.green.shade600;
      case 'cancelled':
        return theme.colorScheme.error;
      default:
        return Colors.grey;
    }
  }
  // =================================================================

  void _onMobileTabTapped(int index, bool isAdmin) {
    if (index == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(
          LandingScreen.routeName, (route) => false, arguments: {'initialMobileTabIndex': 0});
    } else if (index == 1) {
      // Đã ở trang này, làm mới
      _loadData(refresh: true);
    } else if (index == 2 && !isAdmin) { // Thêm điều kiện !isAdmin
      // Điều hướng đến Support Chat
      Navigator.of(context).pushNamed(SupportChatScreen.routeName);
    }
  }

  Widget _buildStatusFilters(ThemeData theme) {
    return TabBar(
      controller: _tabController,
      isScrollable: true,
      labelColor: theme.colorScheme.primary,
      unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
      indicatorColor: theme.colorScheme.primary,
      tabs: _statusFilters.values.map((label) => Tab(text: label)).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final bool showBottomNav = screenWidth < kMobileLayoutBreakpoint;

    // =================================================================
    // #### SỬA LỖI 1: Xây dựng Bottom Nav động ####
    // =================================================================
    final List<BottomNavigationBarItem> bottomNavItems = [
      const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Trang chủ'),
      const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Đặt chỗ'),
    ];

    if (!authProvider.isAdmin) {
      bottomNavItems.add(
        const BottomNavigationBarItem(icon: Icon(Icons.support_agent_outlined), label: 'Hỗ trợ'),
      );
    }
    // =================================================================

    return Scaffold(
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: _mainAppBarContentHeight,
        headerPaddingHorizontal: _headerPaddingHorizontal,
        headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
        searchBarHeight: _searchBarHeight,
        onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
        onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
        onSearchSubmitted: (query) => _onSearchSubmitted(context, query),
        onOrderHistoryPressed: kIsWeb && authProvider.isLoggedIn && screenWidth >= kMobileLayoutBreakpoint ? () => _loadData(refresh: true) : null,
        tourProvider: Provider.of<TourProvider>(context, listen: false),
        // Sửa: Thêm 2 tham số bị thiếu (từ file landing_screen.dart)
        onChatSupportPressed: (kIsWeb && screenWidth >= kMobileLayoutBreakpoint && !authProvider.isAdmin)
            ? () {
          if (!authProvider.isLoggedIn) {
            Navigator.pushNamed(context, LoginScreen.routeName);
            return;
          }
          Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
          Navigator.of(context).pushNamed(SupportChatScreen.routeName);
        }
            : null,
        selectedCategoryId: null, // Không cần chọn category ở màn này
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Lịch sử Đặt chỗ', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22)),
                    // SỬA LỖI 2: Cập nhật text tổng số
                    Text('Tổng: ${context.watch<BookingProvider>().totalBookings} mục', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              _buildStatusFilters(theme),
              Expanded(child: _buildBody(context, theme, authProvider)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: showBottomNav
          ? BottomNavigationBar(
        currentIndex: _currentMobileTabIndex,
        onTap: (index) => _onMobileTabTapped(index, authProvider.isAdmin), // Truyền isAdmin
        items: bottomNavItems, // Sử dụng list động
      )
          : null,
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme, AuthProvider authProvider) {
    if (!authProvider.isLoggedIn) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Vui lòng đăng nhập để xem lịch sử."),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
              child: const Text("Đăng nhập"),
            )
          ],
        ),
      );
    }

    if (_isLoading && _unifiedHistory.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _loadData(refresh: true),
              child: const Text("Thử lại"),
            )
          ],
        ),
      );
    }

    if (_unifiedHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("Bạn chưa có lịch sử đặt chỗ nào", style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
              child: const Text("Khám phá Tour"),
            )
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadData(refresh: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(12.0),
        itemCount: _unifiedHistory.length,
        itemBuilder: (ctx, index) {
          final item = _unifiedHistory[index];

          // =================================================================
          // #### SỬA LỖI 2: Xóa logic 'AppwriteOrder' ####
          // =================================================================
          if (item is AppwriteBooking) {
            return _buildBookingItem(context, theme, item);
          }
          // XÓA: else if (item is AppwriteOrder) { ... }
          return const SizedBox.shrink(); // Bỏ qua bất kỳ item nào không phải Booking
        },
      ),
    );
  }

  // === WIDGET QUAN TRỌNG: HIỂN THỊ BOOKING CARD VÀ NÚT ĐÁNH GIÁ ===
  Widget _buildBookingItem(BuildContext context, ThemeData theme, AppwriteBooking booking) {

    // === SỬA LOGIC HIỂN THỊ NÚT ===
    final status = booking.status.toLowerCase().trim();

    // SỬA: Dùng 'completed' làm key
    final bool isCompleted = (status == 'completed' || status == 'delivered' || status == 'hoàn thành' || status == 'đã hoàn thành');

    // (Giả sử model AppwriteBooking đã được cập nhật trường relatedReviewId)
    final bool hasReview = booking.relatedReviewId != null && booking.relatedReviewId!.isNotEmpty;

    final bool canCreateReview = isCompleted && !hasReview;
    final bool canEditReview = isCompleted && hasReview;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: () {
          // SỬA: Cần đảm bảo route 'order-detail-user' nhận 'bookingId'
          Navigator.pushNamed(context, OrderDetailScreenUser.routeName, arguments: { 'bookingId': booking.id });
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Mã booking + Ngày
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Booking #${booking.id.substring(0, 8).toUpperCase()}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                  Text(DateFormat('dd/MM/yyyy').format(booking.createdAt), style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 8),

              // Tổng tiền
              Text('Tổng: ${_currencyFormatter.format(booking.totalAmount)}', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),

              // Trạng thái
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _getStatusColor(booking.status, theme).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getDisplayOrderStatus(booking.status, true),
                  style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: _getStatusColor(booking.status, theme)),
                ),
              ),
              const Divider(height: 20),

              // Thông tin Tour
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.tour, color: Colors.grey),
                ),
                title: Text(booking.tourName, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text("${DateFormat('dd/MM/yyyy').format(DateTime.parse(booking.bookingDate))} • ${booking.numberOfPeople} người"),

                // === SỬA LOGIC NÚT ĐÁNH GIÁ (RATING) ===
                trailing: (canCreateReview || canEditReview)
                    ? ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canEditReview ? Colors.grey.shade600 : Colors.amber.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  child: Text(canEditReview ? "Chỉnh sửa" : "Đánh giá"),
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      ProductDetailScreen.routeName,
                      arguments: {
                        'appwriteProductId': booking.tourId, // ID tour để load thông tin
                        'allowReview': true, // Cờ để tự động mở form review
                        'orderId': booking.id, // ID của Booking
                        'relatedReviewId': booking.relatedReviewId, // TRUYỀN ID REVIEW (sẽ là null nếu tạo mới)
                      },
                    );
                  },
                )
                    : null, // (Không hiển thị nút nếu chưa hoàn thành)
              ),
            ],
          ),
        ),
      ),
    );
  }
}