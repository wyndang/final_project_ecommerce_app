// final_project/lib/features/admin/screens/admin_layout_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/features/admin/widgets/admin_side_menu.dart';
import 'package:final_project/features/admin/widgets/admin_custom_app_bar.dart';
import 'package:final_project/features/admin/models/admin_menu_item.dart';

// Import các màn hình nội dung
import 'package:final_project/features/admin/screens/coupons/coupon_list_screen.dart';
import 'package:final_project/features/admin/screens/dashboards/simple_dashboard_content.dart';
import 'package:final_project/features/admin/screens/dashboards/advanced_dashboard_content.dart';
import 'package:final_project/features/admin/screens/admin_profile_screen.dart';
import 'package:final_project/features/admin/screens/orders/order_management_screen.dart';
import 'package:final_project/features/admin/screens/products/product_management_screen.dart';
import 'package:final_project/features/admin/screens/user_management_screen.dart';
import 'package:final_project/features/admin/screens/support/admin_support_screen.dart'; // << THÊM IMPORT NÀY

import 'package:final_project/features/home/screens/landing_screen.dart';

class AdminLayoutScreen extends StatefulWidget {
  static const String routeName = '/admin';
  const AdminLayoutScreen({super.key});

  @override
  State<AdminLayoutScreen> createState() => _AdminLayoutScreenState();
}

class _AdminLayoutScreenState extends State<AdminLayoutScreen> {
  String _selectedRoute = adminMenuItems.first.routeName;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAdmin) {
        authProvider.switchToAdminView();
      } else {
        // Nếu không phải admin, đá về trang landing
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
        }
      }
    });
  }

  void _onMenuItemSelected(String route) {
    setState(() {
      _selectedRoute = route;
    });
    if (MediaQuery.of(context).size.width < 768) {
      Navigator.of(context).pop();
    }
  }

  void _handleLogout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
    }
  }

  void _handleSwitchToUserView() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.switchToUserView();
    Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
  }

  Widget _getSelectedContent() {
    switch (_selectedRoute) {
      case AdminRoutes.simpleDashboard:
        return const SimpleDashboardContent();
      case AdminRoutes.advancedDashboard:
        return const AdvancedDashboardContent();
      case AdminRoutes.products:
        return const ProductManagementScreen();
      case AdminRoutes.orders:
        return const OrderManagementScreen();
      case AdminRoutes.users:
        return const UserManagementScreen();
      case AdminRoutes.coupons:
        return const CouponListScreen();
      case AdminRoutes.support: // << THÊM CASE NÀY
        return const AdminSupportScreen();
      case AdminRoutes.profile:
        return const AdminProfileScreen();
      default:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedRoute != adminMenuItems.first.routeName) {
            setState(() {
              _selectedRoute = adminMenuItems.first.routeName;
            });
          }
        });
        return const SimpleDashboardContent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false); // Không cần listen ở đây
    final bool isDesktopOrWeb = MediaQuery.of(context).size.width >= 768;

    // Kiểm tra lại quyền admin một lần nữa trước khi build UI
    if (!authProvider.isAdmin) {
      // Nếu không phải admin, có thể hiển thị một màn hình trống hoặc loading
      // trong khi chờ điều hướng ở initState hoàn tất.
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      key: _scaffoldKey,
      appBar: AdminCustomAppBar(
        showMenuButton: !isDesktopOrWeb,
        onMenuPressed: () {
          if (!isDesktopOrWeb) {
            _scaffoldKey.currentState?.openDrawer();
          }
        },
        onProfileNavigate: (route) => _onMenuItemSelected(AdminRoutes.profile),
        onSwitchToUserView: _handleSwitchToUserView,
        onLogoutPressed: _handleLogout,
      ),
      drawer: isDesktopOrWeb
          ? null
          : Drawer(
        child: AdminSideMenu(
          selectedRoute: _selectedRoute,
          onItemSelected: _onMenuItemSelected,
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.grey.shade800,
              Colors.grey.shade700,
              Colors.grey.shade600,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDesktopOrWeb)
              AdminSideMenu(
                selectedRoute: _selectedRoute,
                onItemSelected: _onMenuItemSelected,
              ),
            Expanded(
              child: Container(
                margin: EdgeInsets.all(isDesktopOrWeb ? 12 : 0),
                decoration: isDesktopOrWeb ? BoxDecoration(
                    color: (theme.cardTheme.color ?? theme.scaffoldBackgroundColor).withAlpha((0.85 * 255).round()),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ]
                ) : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(isDesktopOrWeb ? 10 : 0),
                  child: Padding(
                    padding: const EdgeInsets.all(0),
                    child: _getSelectedContent(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}