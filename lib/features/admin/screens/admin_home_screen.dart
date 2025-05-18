import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';

// TODO: Import các màn hình quản lý Admin khi chúng được tạo
// Ví dụ:
// import 'package:final_project/features/admin/screens/product_management_screen.dart';
// import 'package:final_project/features/admin/screens/order_list_admin_screen.dart';
// import 'package:final_project/features/admin/screens/user_management_screen.dart';
// import 'package:final_project/features/admin/screens/discount_code_management_screen.dart';
// import 'package:final_project/features/admin/screens/admin_dashboard_screen.dart'; // Nếu bạn tạo dashboard riêng

class AdminHomeScreen extends StatelessWidget {
  static const String routeName = '/admin-home';
  const AdminHomeScreen({super.key});

  void _logout(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout();

    // Xóa dữ liệu của các provider khác sau khi logout
    // Provider.of<UserProfileProvider>(context, listen: false).clearAllUserDataAndNotify(); // Đã có trong AuthProvider listener
    // Provider.of<CartProvider>(context, listen: false).clearLocalCartOnError();  // Đã có trong AuthProvider listener
    // Provider.of<OrderProvider>(context, listen: false).clearOrderDetail(); // và các hàm reset khác nếu cần
    // Các provider đã lắng nghe AuthProvider nên sẽ tự động reset state khi logout.

    if (Navigator.canPop(context)) {
      Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
    } else {
      // Trường hợp không có route nào để pop (ví dụ: admin home là route đầu tiên sau splash)
      Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context); // Có thể listen:true để cập nhật tên nếu thay đổi
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Bảng điều khiển Admin', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Đăng xuất',
            onPressed: () => _logout(context),
          )
        ],
      ),
      // Cân nhắc sử dụng Drawer cho nhiều mục quản lý hơn
      // drawer: AdminNavigationDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chào mừng, ${authProvider.currentUser?.name ?? 'Admin'}!',
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(
              'Quản lý cửa hàng của bạn từ đây.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
            ),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, // Số cột
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.2, // Điều chỉnh tỷ lệ để ô vuông hoặc chữ nhật hơn
              children: [
                _buildDashboardCard(
                  context: context,
                  icon: Icons.dashboard_outlined,
                  title: 'Tổng quan',
                  subtitle: 'Xem các chỉ số chính',
                  color: Colors.blue.shade700,
                  onTap: () {
                    // TODO: Điều hướng đến DashboardScreen (đơn giản hoặc nâng cao)
                    // Navigator.of(context).pushNamed(AdminDashboardScreen.routeName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chức năng Dashboard chưa được triển khai.')),
                    );
                  },
                ),
                _buildDashboardCard(
                  context: context,
                  icon: Icons.inventory_2_outlined,
                  title: 'Sản phẩm',
                  subtitle: 'Quản lý kho hàng',
                  color: Colors.green.shade700,
                  onTap: () {
                    // TODO: Điều hướng đến ProductManagementScreen
                    // Navigator.of(context).pushNamed(ProductManagementScreen.routeName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chức năng Quản lý Sản phẩm chưa được triển khai.')),
                    );
                  },
                ),
                _buildDashboardCard(
                  context: context,
                  icon: Icons.receipt_long_outlined,
                  title: 'Đơn hàng',
                  subtitle: 'Xem và xử lý đơn',
                  color: Colors.orange.shade700,
                  onTap: () {
                    // TODO: Điều hướng đến OrderListAdminScreen
                    // Navigator.of(context).pushNamed(OrderListAdminScreen.routeName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chức năng Quản lý Đơn hàng chưa được triển khai.')),
                    );
                  },
                ),
                _buildDashboardCard(
                  context: context,
                  icon: Icons.people_alt_outlined,
                  title: 'Người dùng',
                  subtitle: 'Quản lý tài khoản',
                  color: Colors.purple.shade700,
                  onTap: () {
                    // TODO: Điều hướng đến UserManagementScreen
                    // Navigator.of(context).pushNamed(UserManagementScreen.routeName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chức năng Quản lý Người dùng chưa được triển khai.')),
                    );
                  },
                ),
                _buildDashboardCard(
                  context: context,
                  icon: Icons.local_offer_outlined,
                  title: 'Mã giảm giá',
                  subtitle: 'Tạo và quản lý ưu đãi',
                  color: Colors.red.shade700,
                  onTap: () {
                    // TODO: Điều hướng đến DiscountCodeManagementScreen
                    // Navigator.of(context).pushNamed(DiscountCodeManagementScreen.routeName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chức năng Quản lý Mã giảm giá chưa được triển khai.')),
                    );
                  },
                ),
                // Bạn có thể thêm các card khác nếu cần
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 3,
      color: color.withOpacity(0.15), // Màu nền nhẹ cho card
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withOpacity(0.5), width: 0.8) // Viền nhẹ
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.9),
                child: Icon(icon, size: 22, color: Colors.white.withOpacity(0.9)),
              ),
              const Spacer(),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: theme.colorScheme.onSurface, // Sử dụng màu onSurface của theme
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: theme.colorScheme.onSurface.withOpacity(0.7), // Màu nhẹ hơn
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Nếu bạn muốn có Navigation Drawer cho Admin:
// class AdminNavigationDrawer extends StatelessWidget {
//   const AdminNavigationDrawer({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Drawer(
//       child: ListView(
//         padding: EdgeInsets.zero,
//         children: <Widget>[
//           DrawerHeader(
//             decoration: BoxDecoration(
//               color: Theme.of(context).colorScheme.primary,
//             ),
//             child: Text(
//               'Admin Menu',
//               style: TextStyle(
//                 color: Theme.of(context).colorScheme.onPrimary,
//                 fontSize: 24,
//               ),
//             ),
//           ),
//           ListTile(
//             leading: const Icon(Icons.dashboard_outlined),
//             title: const Text('Dashboard'),
//             onTap: () {
//               Navigator.pop(context); // Đóng drawer
//               // TODO: Điều hướng nếu AdminHomeScreen không phải là dashboard chính
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.inventory_2_outlined),
//             title: const Text('Quản lý Sản phẩm'),
//             onTap: () {
//               Navigator.pop(context);
//               // TODO: Navigator.of(context).pushNamed(ProductManagementScreen.routeName);
//             },
//           ),
//           // ... Thêm các mục khác
//         ],
//       ),
//     );
//   }
// }