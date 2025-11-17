// final_project/lib/features/admin/widgets/admin_custom_app_bar.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
// import 'package:final_project/features/home/screens/landing_screen.dart'; // Không cần thiết ở đây

class AdminCustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title; // THÊM THAM SỐ THIẾU
  final VoidCallback? onMenuPressed;
  final bool isDesktop; // THÊM THAM SỐ THIẾU
  final VoidCallback? onProfilePressed; // Thay thế cho onProfileNavigate
  final Function()? onSwitchToUserView;
  final Function()? onLogoutPressed;

  const AdminCustomAppBar({
    super.key,
    required this.title, // REQUIRED
    this.onMenuPressed,
    this.onProfilePressed, // Sử dụng cho Desktop (điều hướng) hoặc Mobile (mở Profile)
    this.onSwitchToUserView,
    this.onLogoutPressed,
    this.isDesktop = false, // REQUIRED
  });

  Widget _buildAdminInfoSection(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData theme) {
    String displayName = "Admin";
    if (authProvider.currentUser?.name.isNotEmpty == true) {
      displayName = authProvider.currentUser!.name.split(" ").first;
    }
    Color nameColor = theme.colorScheme.secondary;

    return TextButton.icon(
      icon: CircleAvatar(
        radius: 15,
        backgroundColor: theme.colorScheme.surface.withOpacity(0.7),
        backgroundImage: (profileProvider.userProfile?.avatarUrl != null &&
            profileProvider.userProfile!.avatarUrl!.isNotEmpty)
            ? NetworkImage(profileProvider.userProfile!.avatarUrl!)
            : null,
        child: (profileProvider.userProfile?.avatarUrl == null ||
            profileProvider.userProfile!.avatarUrl!.isEmpty)
            ? Icon(Icons.shield_outlined, size: 18, color: theme.colorScheme.onSurface.withOpacity(0.8))
            : null,
      ),
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            displayName,
            style: theme.textTheme.labelMedium?.copyWith(
                color: nameColor,
                fontWeight: FontWeight.w600,
                fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            "Admin",
            style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
                fontSize: 9.5),
          ),
        ],
      ),
      onPressed: onProfilePressed, // Sử dụng callback onProfilePressed
      style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    // Xử lý tiêu đề và nút menu cho cả hai chế độ
    Widget titleWidget;
    if (isDesktop) {
      titleWidget = Text(
        title,
        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      );
    } else {
      // Mobile view: Hiển thị logo/tên app hoặc tiêu đề màn hình
      final screenWidth = MediaQuery.of(context).size.width;
      final bool showLogoAndTitle = screenWidth > 380.0;

      titleWidget = showLogoAndTitle ? Row(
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
            "GoLoca",
            style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'PirataOne',
                color: theme.colorScheme.secondary),
          ),
        ],
      ) : Text(title, style: theme.textTheme.titleMedium); // Fallback to screen title
    }

    return AppBar(
      // === Mobile/Web AppBar ===
      automaticallyImplyLeading: !isDesktop && onMenuPressed == null && Navigator.canPop(context),
      leading: isDesktop ? null : (onMenuPressed != null
          ? IconButton(
        icon: Icon(Icons.menu, color: theme.iconTheme.color),
        onPressed: onMenuPressed,
        tooltip: 'Mở menu',
      )
          : null),

      // === Tiêu đề ===
      title: titleWidget,
      centerTitle: isDesktop,
      titleSpacing: isDesktop ? 0 : NavigationToolbar.kMiddleSpacing,

      // === Actions ===
      actions: [
        // Nút chuyển đổi chế độ xem người dùng
        TextButton.icon(
          icon: Icon(Icons.storefront_outlined, size: 18, color: Colors.black.withOpacity(0.8)),
          label: Text("User View", style: theme.textTheme.labelMedium?.copyWith(color: Colors.black.withOpacity(0.95), fontSize: 11.5, fontWeight: FontWeight.w500)),
          onPressed: onSwitchToUserView,
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              backgroundColor: Colors.white.withOpacity(0.9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
          ),
        ),
        const SizedBox(width: 8),

        // Thông tin Admin
        if (authProvider.isLoggedIn && authProvider.currentUser != null)
          _buildAdminInfoSection(context, authProvider, profileProvider, theme),

        // Nút Logout
        IconButton(
          icon: Icon(Icons.logout_outlined, color: theme.iconTheme.color?.withOpacity(0.8)),
          tooltip: 'Log out',
          onPressed: onLogoutPressed,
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