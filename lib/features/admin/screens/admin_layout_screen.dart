// final_project/lib/features/admin/screens/admin_layout_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
// SỬA: Import AdminRoutes để sử dụng routeName chính xác
import 'package:final_project/features/admin/models/admin_menu_item.dart' show AdminMenuItem, AdminRoutes;
import 'package:final_project/features/admin/widgets/admin_side_menu.dart';
import 'package:final_project/features/admin/widgets/admin_custom_app_bar.dart';

// THÊM & ĐẢM BẢO IMPORT CÁC SCREEN ĐỂ LẤY routeName VÀ builder
// REMOVE: import 'package:final_project/features/admin/screens/admin_home_screen.dart';
import 'package:final_project/features/admin/screens/dashboards/simple_dashboard_content.dart'; // ADD
import 'package:final_project/features/admin/screens/dashboards/advanced_dashboard_content.dart'; // ADD
import 'package:final_project/features/admin/screens/tours/tour_management_screen.dart';
import 'package:final_project/features/admin/screens/bookings/booking_management_screen.dart';
import 'package:final_project/features/admin/screens/user_management_screen.dart';
import 'package:final_project/features/admin/screens/coupons/coupon_list_screen.dart';
import 'package:final_project/features/admin/screens/support/admin_support_screen.dart';
import 'package:final_project/features/admin/screens/admin_profile_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';

class AdminLayoutScreen extends StatefulWidget {
  static const String routeName = '/admin';
  const AdminLayoutScreen({super.key});

  @override
  State<AdminLayoutScreen> createState() => _AdminLayoutScreenState();
}

class _AdminLayoutScreenState extends State<AdminLayoutScreen> {
  late AdminMenuItem _selectedMenuItem;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Danh sách menu (ĐÃ SỬA ĐỔI)
  final List<AdminMenuItem> _menuItems = [
    // --- THÊM 2 MỤC DASHBOARD RIÊNG BIỆT ---
    AdminMenuItem(
        title: 'Simple Dashboard',
        icon: Icons.dashboard_outlined,
        routeName: AdminRoutes.simpleDashboard,
        builder: (context) => const SimpleDashboardContent()
    ),
    AdminMenuItem(
        title: 'Advanced Analytics',
        icon: Icons.analytics_outlined,
        routeName: AdminRoutes.advancedDashboard,
        builder: (context) => const AdvancedDashboardContent()
    ),
    // --- KẾT THÚC THÊM ---
    AdminMenuItem(title: 'Tour Management', icon: Icons.explore_outlined, routeName: TourManagementScreen.routeName, builder: (context) => const TourManagementScreen()),
    AdminMenuItem(title: 'Booking Management', icon: Icons.receipt_long_outlined, routeName: BookingManagementScreen.routeName, builder: (context) => const BookingManagementScreen()),
    AdminMenuItem(title: 'User Management', icon: Icons.people_alt_outlined, routeName: UserManagementScreen.routeName, builder: (context) => const UserManagementScreen()),
    AdminMenuItem(title: 'Discount Codes', icon: Icons.discount_outlined, routeName: CouponListScreen.routeName, builder: (context) => const CouponListScreen()),
    AdminMenuItem(title: 'Support Chat', icon: Icons.support_agent_outlined, routeName: AdminSupportScreen.routeName, builder: (context) => const AdminSupportScreen()),
  ];

  // Lấy mục đầu tiên làm mặc định (Simple Dashboard)
  @override
  void initState() {
    super.initState();
    _selectedMenuItem = _menuItems.first;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAdmin) {
        authProvider.switchToAdminView();
      } else {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
        }
      }
    });
  }

  // FIX: Thay đổi chữ ký hàm để nhận AdminMenuItem
  void _onMenuItemSelected(AdminMenuItem item) {
    setState(() {
      _selectedMenuItem = item;
    });
    // FIX: Đóng drawer an toàn
    final scaffoldState = _scaffoldKey.currentState;
    if (MediaQuery.of(context).size.width < 768 && scaffoldState != null && scaffoldState.isDrawerOpen) {
      scaffoldState.closeDrawer();
    }
  }

  void _onProfileSelected() {
    setState(() {
      _selectedMenuItem = _profileMenuItem;
    });
    // FIX: Đóng drawer an toàn
    final scaffoldState = _scaffoldKey.currentState;
    if (MediaQuery.of(context).size.width < 768 && scaffoldState != null && scaffoldState.isDrawerOpen) {
      scaffoldState.closeDrawer();
    }
  }

  void _handleSwitchToUserView() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.switchToUserView();
    Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
  }

  void _handleLogout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
    }
  }

  final AdminMenuItem _profileMenuItem = AdminMenuItem(title: 'My Profile', icon: Icons.person_outlined, routeName: AdminProfileScreen.routeName, builder: (context) => const AdminProfileScreen());


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDesktop = MediaQuery.of(context).size.width >= 768;
    // FIX: Listen to authProvider để UI tự cập nhật
    final authProvider = Provider.of<AuthProvider>(context);

    // Kiểm tra lại quyền admin trước khi build UI
    if (!authProvider.isAdmin) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }


    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: theme.colorScheme.surface, // Nền màu solid cho admin
      appBar: isDesktop
          ? null // Không cần AppBar trên desktop
          : AdminCustomAppBar(
        title: _selectedMenuItem.title,
        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
        onProfilePressed: _onProfileSelected,
        onSwitchToUserView: _handleSwitchToUserView,
        onLogoutPressed: _handleLogout,
        isDesktop: false,
      ),
      drawer: isDesktop
          ? null // Không cần Drawer trên desktop
          : Drawer(
        child: AdminSideMenu(
          onMenuItemSelected: _onMenuItemSelected,
          currentSelectedItem: _selectedMenuItem,
          menuItems: _menuItems,
        ),
      ),
      body: Row(
        children: [
          if (isDesktop)
            AdminSideMenu(
              onMenuItemSelected: _onMenuItemSelected,
              currentSelectedItem: _selectedMenuItem,
              menuItems: _menuItems,
            ),
          Expanded(
            child: Column(
              children: [
                if (isDesktop)
                  AdminCustomAppBar(
                    title: _selectedMenuItem.title,
                    onMenuPressed: () {}, // Không cần
                    onProfilePressed: _onProfileSelected,
                    isDesktop: true,
                    onSwitchToUserView: _handleSwitchToUserView,
                    onLogoutPressed: _handleLogout,
                  ),
                Expanded(
                  // SỬA: Dùng builder
                  child: _selectedMenuItem.builder(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}