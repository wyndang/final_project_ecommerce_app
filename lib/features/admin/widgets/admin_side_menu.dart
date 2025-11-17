// final_project/lib/features/admin/widgets/admin_side_menu.dart
import 'package:flutter/material.dart';
import 'package:final_project/features/admin/models/admin_menu_item.dart';

class AdminSideMenu extends StatelessWidget {
  // THAY ĐỔI: Nhận trực tiếp đối tượng Menu Item hiện tại
  final AdminMenuItem currentSelectedItem;
  // THAY ĐỔI: Nhận danh sách đầy đủ các Menu Item
  final List<AdminMenuItem> menuItems;
  // THAY ĐỔI: Callback trả về đối tượng AdminMenuItem được chọn
  final Function(AdminMenuItem) onMenuItemSelected;

  // LƯU Ý: Đã xóa selectedRoute và onItemSelected cũ

  const AdminSideMenu({
    super.key,
    required this.currentSelectedItem,
    required this.menuItems,
    required this.onMenuItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktopOrWeb = MediaQuery.of(context).size.width >= 768;
    final selectedRoute = currentSelectedItem.routeName; // Lấy routeName từ đối tượng

    return Container(
      width: isDesktopOrWeb ? 250 : null,
      color: Colors.black.withOpacity(0.9),
      child: Column(
        children: [
          if (isDesktopOrWeb) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
              child: Text('Admin Panel',
                  style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.secondary, fontSize: 24)),
            ),
            const Divider(color: Colors.white10, height: 1),
          ],
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // FIX: Lặp qua menuItems được truyền vào (không dùng adminMenuItems)
                ...menuItems.map((item) {
                  final isSelected = selectedRoute == item.routeName;
                  return _buildMenuItem(
                    item: item,
                    isSelected: isSelected,
                    theme: theme,
                    // FIX: Trả về đối tượng AdminMenuItem khi được chọn
                    onTap: () => onMenuItemSelected(item),
                  );
                }).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required AdminMenuItem item,
    required bool isSelected,
    required ThemeData theme,
    required VoidCallback onTap,
  }) {
    // (Hàm này giữ nguyên cấu trúc ngoại trừ callback onTap)
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.secondary.withOpacity(0.15)
              : Colors.transparent,
          border: isSelected
              ? Border(left: BorderSide(color: theme.colorScheme.secondary, width: 4))
              : null,
        ),
        child: Row(
          children: [
            Icon(item.icon,
                color: isSelected ? theme.colorScheme.secondary : Colors.white70,
                size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.title,
                style: theme.textTheme.titleMedium?.copyWith(
                    color: isSelected ? theme.colorScheme.secondary : Colors.white,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}