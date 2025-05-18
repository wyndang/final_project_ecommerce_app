// final_project/lib/features/admin/models/admin_menu_item.dart
import 'package:flutter/material.dart';

class AdminMenuItem {
  final String title;
  final IconData icon;
  final String routeName; // Route name để điều hướng trong AdminLayoutScreen

  AdminMenuItem({
    required this.title,
    required this.icon,
    required this.routeName,
  });
}

// Định nghĩa các route name dưới dạng hằng số để dễ quản lý
class AdminRoutes {
  static const String simpleDashboard = '/admin/dashboard/simple';
  static const String advancedDashboard = '/admin/dashboard/advanced';
  static const String products = '/admin/products'; // Route cho quản lý sản phẩm
  static const String categories = '/admin/categories';
  static const String orders = '/admin/orders';
  static const String users = '/admin/users';
  static const String coupons = '/admin/coupons';
  static const String support = '/admin/support';
  static const String profile = '/admin/profile';
}

final List<AdminMenuItem> adminMenuItems = [
  AdminMenuItem(title: 'Tổng quan', icon: Icons.dashboard_outlined, routeName: AdminRoutes.simpleDashboard),
  AdminMenuItem(title: 'Phân tích nâng cao', icon: Icons.insights_outlined, routeName: AdminRoutes.advancedDashboard),
  AdminMenuItem(title: 'Sản phẩm', icon: Icons.inventory_2_outlined, routeName: AdminRoutes.products), // ĐÃ THÊM
  AdminMenuItem(title: 'Đơn hàng', icon: Icons.receipt_long_outlined, routeName: AdminRoutes.orders),
  AdminMenuItem(title: 'Người dùng', icon: Icons.people_alt_outlined, routeName: AdminRoutes.users),
  AdminMenuItem(title: 'Mã giảm giá', icon: Icons.local_offer_outlined, routeName: AdminRoutes.coupons),
  AdminMenuItem(title: 'Hỗ trợ KH', icon: Icons.support_agent_outlined, routeName: AdminRoutes.support),
  AdminMenuItem(title: 'Hồ sơ Admin', icon: Icons.account_circle_outlined, routeName: AdminRoutes.profile),
];
