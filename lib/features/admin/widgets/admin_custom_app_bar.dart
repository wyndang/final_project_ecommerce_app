import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/features/home/screens/landing_screen.dart'; // Để User View

class AdminCustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onMenuPressed;
  final bool showMenuButton;
  final Function(String)? onProfileNavigate;
  final Function()? onSwitchToUserView; // Đã có
  final Function()? onLogoutPressed; // Thêm callback cho logout

  const AdminCustomAppBar({
    super.key,
    this.onMenuPressed,
    this.showMenuButton = false,
    this.onProfileNavigate,
    this.onSwitchToUserView,
    this.onLogoutPressed,
  });

  Widget _buildAdminInfoSection(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData theme) {
    String displayName = "Admin";
    if (authProvider.currentUser!.name.isNotEmpty) {
      displayName = authProvider.currentUser!.name.split(" ").first;
    }
    // Admin luôn có vai trò "Admin" trong view này
    Color nameColor = theme.colorScheme.secondary; // Màu chủ đạo cho tên Admin

    return TextButton.icon(
      icon: CircleAvatar(
        radius: 15, // Tăng kích thước avatar
        backgroundColor: theme.colorScheme.surface.withOpacity(0.7),
        backgroundImage: (profileProvider.userProfile?.avatarUrl != null &&
            profileProvider.userProfile!.avatarUrl!.isNotEmpty)
            ? NetworkImage(profileProvider.userProfile!.avatarUrl!)
            : null,
        child: (profileProvider.userProfile?.avatarUrl == null ||
            profileProvider.userProfile!.avatarUrl!.isEmpty)
            ? Icon(Icons.shield_outlined, size: 18, color: theme.colorScheme.onSurface.withOpacity(0.8)) // Icon admin
            : null,
      ),
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            displayName,
            style: theme.textTheme.labelMedium?.copyWith(
                color: nameColor, // Màu chủ đạo
                fontWeight: FontWeight.w600,
                fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            "Admin", // Vai trò
            style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
                fontSize: 9.5),
          ),
        ],
      ),
      onPressed: () {
        if (onProfileNavigate != null) {
          onProfileNavigate!('/admin/profile');
        }
      },
      style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false); // listen:false vì nút logout sẽ tự điều hướng
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    return AppBar(
      automaticallyImplyLeading: !showMenuButton && Navigator.canPop(context), // Hiển thị nút back nếu có thể và không có nút menu
      leading: showMenuButton
          ? IconButton(
        icon: Icon(Icons.menu, color: theme.iconTheme.color),
        onPressed: onMenuPressed,
        tooltip: 'Mở menu',
      )
          : null,
      titleSpacing: showMenuButton ? 0 : NavigationToolbar.kMiddleSpacing,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/logo_app.png',
            height: 35,
            errorBuilder: (context, error, stackTrace) {
              return Icon(Icons.storefront, color: theme.iconTheme.color, size: 26);
            },
          ),
          const SizedBox(width: 8),
          Text(
            "ChitsTech", // Tên cửa hàng
            style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Yellowtail',
                color: theme.colorScheme.secondary),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: Icon(Icons.storefront_outlined, size: 18, color: Colors.black.withOpacity(0.8)),
          label: Text("User View", style: theme.textTheme.labelMedium?.copyWith(color: Colors.black.withOpacity(0.95), fontSize: 11.5, fontWeight: FontWeight.w500)),
          onPressed: onSwitchToUserView, // Sử dụng callback đã truyền
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              backgroundColor: Colors.white.withOpacity(0.9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
          ),
        ),
        const SizedBox(width: 8),
        if (authProvider.isLoggedIn && authProvider.currentUser != null)
          _buildAdminInfoSection(context, authProvider, profileProvider, theme),

        IconButton(
          icon: Icon(Icons.logout_outlined, color: theme.iconTheme.color?.withOpacity(0.8)),
          tooltip: 'Đăng xuất',
          onPressed: onLogoutPressed, // Sử dụng callback đã truyền
        ),
        const SizedBox(width: 8),
      ],
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 1,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}