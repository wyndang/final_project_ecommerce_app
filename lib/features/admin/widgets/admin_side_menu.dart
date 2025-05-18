import 'package:flutter/material.dart';
import 'package:final_project/features/admin/models/admin_menu_item.dart';

class AdminSideMenu extends StatelessWidget {
  final String selectedRoute;
  final Function(String) onItemSelected;

  const AdminSideMenu({
    super.key,
    required this.selectedRoute,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 250, // Chiều rộng của menu
      color: theme.cardTheme.color?.withOpacity(0.5), // Màu nền giống card
      child: ListView(
        children: [
          // Có thể thêm DrawerHeader ở đây nếu muốn
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            child: Text(
              "QUẢN LÝ CỬA HÀNG",
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...adminMenuItems.map((item) {
            final bool isSelected = selectedRoute == item.routeName;
            return ListTile(
              leading: Icon(
                item.icon,
                color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
              ),
              title: Text(
                item.title,
                style: TextStyle(
                  color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              tileColor: isSelected ? theme.colorScheme.primary.withOpacity(0.1) : null,
              selected: isSelected,
              onTap: () => onItemSelected(item.routeName),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
              shape: RoundedRectangleBorder( // Thêm viền trái khi được chọn
                side: isSelected
                    ? BorderSide(color: theme.colorScheme.primary, width: 3.0)
                    : BorderSide.none,
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}