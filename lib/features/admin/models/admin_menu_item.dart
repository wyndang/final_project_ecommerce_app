// final_project/lib/features/admin/models/admin_menu_item.dart
import 'package:flutter/material.dart';
// Đảm bảo import đúng 2 file nội dung dashboard
import 'package:final_project/features/admin/screens/dashboards/simple_dashboard_content.dart';
import 'package:final_project/features/admin/screens/dashboards/advanced_dashboard_content.dart';
import 'package:final_project/features/admin/screens/tours/tour_management_screen.dart';
import 'package:final_project/features/admin/screens/bookings/booking_management_screen.dart';
import 'package:final_project/features/admin/screens/user_management_screen.dart';
import 'package:final_project/features/admin/screens/coupons/coupon_list_screen.dart';
import 'package:final_project/features/admin/screens/support/admin_support_screen.dart';
import 'package:final_project/features/admin/screens/admin_profile_screen.dart';

class AdminRoutes {
  static const String simpleDashboard = '/admin/dashboard/simple';
  static const String advancedDashboard = '/admin/dashboard/advanced';
  static const String tours = '/admin/tours';
  static const String bookings = '/admin/bookings';
  static const String users = '/admin/users';
  static const String coupons = '/admin/coupons';
  static const String support = '/admin/support';
  static const String profile = AdminProfileScreen.routeName;
}

class AdminMenuItem {
  final String title;
  final IconData icon;
  final String routeName;
  final Widget Function(BuildContext) builder;

  const AdminMenuItem({
    required this.title,
    required this.icon,
    required this.routeName,
    required this.builder,
  });
}

final List<AdminMenuItem> adminMenuItems = [
  // 1. SIMPLE DASHBOARD
  AdminMenuItem(title: 'Simple Dashboard', icon: Icons.dashboard_outlined, routeName: AdminRoutes.simpleDashboard, builder: (context) => const SimpleDashboardContent()),
  // 2. ADVANCED ANALYTICS
  AdminMenuItem(title: 'Advanced Analytics', icon: Icons.analytics_outlined, routeName: AdminRoutes.advancedDashboard, builder: (context) => const AdvancedDashboardContent()),

  AdminMenuItem(title: 'Tour Management', icon: Icons.explore_outlined, routeName: AdminRoutes.tours, builder: (context) => const TourManagementScreen()),
  AdminMenuItem(title: 'Booking Management', icon: Icons.receipt_long_outlined, routeName: AdminRoutes.bookings, builder: (context) => const BookingManagementScreen()),

  AdminMenuItem(title: 'User Management', icon: Icons.people_outline, routeName: AdminRoutes.users, builder: (context) => const UserManagementScreen()),
  AdminMenuItem(title: 'Coupon Management', icon: Icons.percent_outlined, routeName: AdminRoutes.coupons, builder: (context) => const CouponListScreen()),
  AdminMenuItem(title: 'Support Chat', icon: Icons.support_agent_outlined, routeName: AdminRoutes.support, builder: (context) => const AdminSupportScreen()),
];

// Profile menu item (thường được sử dụng riêng)
final AdminMenuItem adminProfileMenuItem = AdminMenuItem(title: 'My Profile', icon: Icons.person_outlined, routeName: AdminRoutes.profile, builder: (context) => const AdminProfileScreen());