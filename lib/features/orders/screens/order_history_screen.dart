// final_project/lib/features/orders/screens/order_history_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show kIsWeb; // Import kIsWeb

import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/orders/screens/order_detail_screen_user.dart';

// Define a breakpoint for when to switch to bottom navigation
// Nên sử dụng cùng một giá trị breakpoint như trong LandingScreen
const double kMobileLayoutBreakpoint = 768.0;

class OrderHistoryScreen extends StatefulWidget {
  static const String routeName = '/order-history';
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final double _maxContentWidth = 800.0;
  final ScrollController _scrollController = ScrollController();

  // Header dimensions (these are for FixedHeaderPart, already defined there)
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  int _currentMobileTabIndex = 1; // Default to "Đơn hàng" tab for this screen

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialOrders();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialOrders() async {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    // Ensure user is logged in before fetching orders
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isLoggedIn) {
      await orderProvider.fetchUserOrders(refresh: true);
    }
  }

  Future<void> _refreshOrders() async {
    await Provider.of<OrderProvider>(context, listen: false).fetchUserOrders(refresh: true);
  }

  void _onScroll() {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        orderProvider.hasMoreOrders &&
        !orderProvider.isLoadingMoreOrders &&
        !orderProvider.isLoadingOrders) {
      orderProvider.fetchMoreUserOrders();
    }
  }

  String _getDisplayOrderStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation': return 'Chờ xác nhận';
      case 'confirmed': return 'Đã xác nhận';
      case 'processing': return 'Đang xử lý';
      case 'shipped': return 'Đang vận chuyển';
      case 'delivered': return 'Đã giao hàng';
      case 'cancelled': return 'Đã hủy';
      case 'pending_payment': return 'Chờ thanh toán';
      default: return status;
    }
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation': case 'pending_payment': return Colors.orange.shade700;
      case 'confirmed': case 'processing': return Colors.blue.shade600;
      case 'shipped': return Colors.teal.shade600;
      case 'delivered': return Colors.green.shade600;
      case 'cancelled': return theme.colorScheme.error;
      default: return theme.textTheme.bodySmall?.color ?? Colors.grey;
    }
  }

  void _onMobileTabTapped(int index) {
    if (index == 0) { // Home
      // Navigate to LandingScreen and ensure it shows home tab
      Navigator.of(context).pushNamedAndRemoveUntil(
          LandingScreen.routeName,
              (route) => false,
          arguments: {'initialMobileTabIndex': 0} // Pass argument to select home tab
      );
    } else if (index == 1) { // Order History
      // Already on this screen, maybe refresh?
      if (_currentMobileTabIndex != 1) { // If somehow not on this tab's content (e.g. future state)
        setState(() {
          _currentMobileTabIndex = index;
        });
      } else {
        _refreshOrders(); // Or do nothing if already on this screen
      }
    } else if (index == 2) { // Chat Support
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chức năng Chat Hỗ trợ sắp ra mắt!')),
      );
      // Do not change tab for a placeholder
    }
  }


  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final bool showBottomNav = screenWidth < kMobileLayoutBreakpoint;

    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: (query) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          LandingScreen.routeName,
              (route) => false,
          arguments: {'initialSearchQuery': query},
        );
      },
      onOrderHistoryPressed: kIsWeb && authProvider.isLoggedIn && screenWidth >= kMobileLayoutBreakpoint ? () {
        // Already on this screen or similar logic. Could refresh.
        _refreshOrders();
      } : null,
      onChatSupportPressed: kIsWeb && screenWidth >= kMobileLayoutBreakpoint ? () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chức năng Chat Hỗ trợ (Web) sắp ra mắt!')),
        );
      } : null,
    );

    return Scaffold(
      appBar: commonHeader,
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Lịch sử Đơn hàng',
                      style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22),
                    ),
                    Consumer<OrderProvider>(
                      builder: (context, orderProv, _) {
                        if (orderProv.totalOrders > 0 && !orderProv.isLoadingOrders) {
                          return Text(
                            'Tổng cộng: ${orderProv.totalOrders} đơn',
                            style: theme.textTheme.bodySmall,
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Consumer<OrderProvider>(
                  builder: (context, orderProvider, child) {
                    if (!authProvider.isLoggedIn) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.history_toggle_off_rounded, size: 60, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                              const SizedBox(height: 16),
                              const Text('Vui lòng đăng nhập để xem lịch sử đơn hàng.', textAlign: TextAlign.center),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                                child: const Text('Đăng nhập'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (orderProvider.isLoadingOrders && orderProvider.orders.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (orderProvider.error != null && orderProvider.orders.isEmpty && !orderProvider.isLoadingMoreOrders) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, color: theme.colorScheme.error, size: 50),
                              const SizedBox(height: 10),
                              Text('Lỗi tải lịch sử đơn hàng: ${orderProvider.error}', textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.refresh),
                                label: const Text('Thử lại'),
                                onPressed: _loadInitialOrders,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (orderProvider.orders.isEmpty && !orderProvider.isLoadingOrders && !orderProvider.isLoadingMoreOrders) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 70, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                              const SizedBox(height: 16),
                              Text('Bạn chưa có đơn hàng nào.', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                              const SizedBox(height: 8),
                              Text('Hãy bắt đầu mua sắm ngay!', style: theme.textTheme.bodyMedium),
                              const SizedBox(height: 24),
                              ElevatedButton(
                                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
                                child: const Text('Khám phá sản phẩm'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: _refreshOrders,
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12.0),
                        itemCount: orderProvider.orders.length + (orderProvider.hasMoreOrders ? 1 : 0),
                        itemBuilder: (ctx, index) {
                          if (index == orderProvider.orders.length) {
                            return orderProvider.isLoadingMoreOrders
                                ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20.0),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                            )
                                : (orderProvider.orders.isNotEmpty && !orderProvider.hasMoreOrders
                                ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20.0),
                              child: Center(child: Text("Đã hiển thị tất cả đơn hàng.", style: theme.textTheme.bodySmall)),
                            )
                                : const SizedBox.shrink());
                          }

                          final order = orderProvider.orders[index];
                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.symmetric(vertical: 8.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).pushNamed(
                                  OrderDetailScreenUser.routeName,
                                  arguments: {'orderId': order.id, 'order': order},
                                );
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Đơn hàng #${order.id.substring(0, 8).toUpperCase()}',
                                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                                        ),
                                        Text(
                                          DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt),
                                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Tổng tiền: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.finalTotalAmount)}',
                                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text('Trạng thái: ', style: theme.textTheme.bodyMedium),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: _getStatusColor(order.orderStatus, theme).withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            _getDisplayOrderStatus(order.orderStatus),
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 10,
                                              color: _getStatusColor(order.orderStatus, theme),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text('Sản phẩm:', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 4),
                                    if (order.items.isNotEmpty)
                                      ...order.items.take(2).map((item) => Padding(
                                        padding: const EdgeInsets.only(left: 8.0, top: 2.0),
                                        child: Text(
                                          '- ${item.productName} (SL: ${item.quantity})',
                                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      )).toList(),
                                    if (order.items.length > 2)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 8.0, top: 2.0),
                                        child: Text('... và ${order.items.length - 2} sản phẩm khác.', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontStyle: FontStyle.italic)),
                                      ),
                                    if (order.items.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 8.0, top: 2.0),
                                        child: Text('Không có thông tin sản phẩm.', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontStyle: FontStyle.italic)),
                                      ),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Text('Xem chi tiết >', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.secondary, fontSize: 11)),
                                    )
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: showBottomNav
          ? BottomNavigationBar(
        backgroundColor: theme.bottomNavigationBarTheme.backgroundColor ?? theme.colorScheme.surface,
        selectedItemColor: theme.bottomNavigationBarTheme.selectedItemColor ?? theme.colorScheme.primary,
        unselectedItemColor: theme.bottomNavigationBarTheme.unselectedItemColor ?? Colors.grey[600],
        selectedFontSize: 10,
        unselectedFontSize: 9.5,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentMobileTabIndex,
        onTap: _onMobileTabTapped,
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