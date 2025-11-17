// lib/widgets/common_app_header.dart

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/auth/screens/register_screen.dart';
import 'package:final_project/features/profiles/screens/profile_screen.dart';
import 'package:final_project/features/admin/screens/admin_layout_screen.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:final_project/features/orders/screens/order_history_screen.dart';
// import 'package:final_project/features/cart/screens/cart_screen.dart'; // XÓA
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/support/screens/support_chat_screen.dart';
import 'dart:developer' as developer;
import 'package:final_project/providers/tour_provider.dart';
import 'package:final_project/providers/product_provider.dart';

// ======================================================
// #### THÊM IMPORT CHO LOCALIZATION ####
// ======================================================
import 'package:final_project/generated/app_localizations.dart';

const double kDesktopWebBreakpoint = 768.0;
const double kSmallScreenBreakpoint = 380.0;

const Color kPastelPink = Color(0xFFFFB6C1);
const Color kPastelBlue = Color(0xFFADD8E6);
const LinearGradient kPastelGradient = LinearGradient(
  colors: [kPastelPink, kPastelBlue],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);
// BỎ DÙNG: kPastelGradientFaint
// final LinearGradient kPastelGradientFaint = LinearGradient(
//   colors: [kPastelPink.withOpacity(0.7), kPastelBlue.withOpacity(0.7)],
//   begin: Alignment.centerLeft,
//   end: Alignment.centerRight,
// );


// ======================================================
// #### BẮT ĐẦU: TẠO SLIVER DELEGATE MỚI ####
// ======================================================

// ======================================================
// #### SỬA LỖI OVERFLOW: TĂNG CHIỀU CAO THU NHỎ ####
// ======================================================
// Đây là chiều cao của header khi thu nhỏ (chứa 2 dòng)
const double kShrunkHeaderHeight = 110.0; // Tăng từ 60.0
// ======================================================

/// Delegate này quản lý việc co giãn header.
/// Nó sẽ hiển thị `FixedHeaderPart` khi mở rộng và `ShrunkHeaderContent` khi thu nhỏ.
class AppHeaderSliverDelegate extends SliverPersistentHeaderDelegate {
  // Tất cả các tham số FixedHeaderPart cần được truyền vào đây
  final double mainAppBarContentHeight;
  final double headerPaddingHorizontal;
  final double headerPaddingVerticalSmall;
  final double searchBarHeight;
  final double? searchBarMaxWidth;
  final Function() onSwitchToLandingMode;
  final Function(String) onSearchSubmitted;
  final Function()? onOrderHistoryPressed;
  final Function()? onChatSupportPressed;
  final Function(String categoryId, String categoryName) onCategorySelected;
  final String? selectedCategoryId;
  final TourProvider? tourProvider;
  final ProductProvider? productProvider;
  final Function(String bookingType)? onBookingPressed;
  final Function()? onPartnershipPressed;
  final String? selectedBookingType;

  // Chiều cao đầy đủ (maxExtent) được tính toán
  final double _fullHeaderHeight;

  AppHeaderSliverDelegate({
    required this.mainAppBarContentHeight,
    required this.headerPaddingHorizontal,
    required this.headerPaddingVerticalSmall,
    required this.searchBarHeight,
    this.searchBarMaxWidth,
    required this.onSwitchToLandingMode,
    required this.onSearchSubmitted,
    this.onOrderHistoryPressed,
    this.onChatSupportPressed,
    required this.onCategorySelected,
    this.selectedCategoryId,
    this.tourProvider,
    this.productProvider,
    this.onBookingPressed,
    this.onPartnershipPressed,
    this.selectedBookingType,
  }) : _fullHeaderHeight = _calculateFullHeaderHeight( // Tính toán chiều cao đầy đủ
    headerPaddingVerticalSmall,
    mainAppBarContentHeight,
    searchBarHeight,
  );

  // Hàm private tính toán chiều cao (lấy từ preferredSize của FixedHeaderPart)
  static double _calculateFullHeaderHeight(
      double headerPaddingVerticalSmall,
      double mainAppBarContentHeight,
      double searchBarHeight,
      ) {
    const double categoryListHeight = 48.0;
    const double categoriesHeaderSectionHeight = categoryListHeight + 16.0;
    const double bookingRowHeight = 48.0;
    final double reducedTopPaddingFactor = 0.5;
    final double reducedBottomPaddingFactor = 0.8;
    final double minimalVerticalGap = 2.0;
    double logicalTopPadding = headerPaddingVerticalSmall * reducedTopPaddingFactor;
    double topRowBottomPadding = minimalVerticalGap / 2;
    double spaceBeforeBooking = 8.0;
    double searchRowTopPadding = minimalVerticalGap / 2 + 12.0;
    double searchRowBottomPadding = (headerPaddingVerticalSmall * reducedBottomPaddingFactor) + 4.0;

    return logicalTopPadding +
        mainAppBarContentHeight +
        topRowBottomPadding +
        spaceBeforeBooking +
        bookingRowHeight +
        searchRowTopPadding +
        searchBarHeight +
        searchRowBottomPadding +
        categoriesHeaderSectionHeight;
  }


  @override
  double get maxExtent => _fullHeaderHeight;

  @override
  double get minExtent => kShrunkHeaderHeight; // SỬA: Dùng chiều cao mới

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {

    // Tính toán phạm vi co giãn
    final double shrinkRange = maxExtent - minExtent;

    // Tính toán tỉ lệ co lại (0.0 = đang mở rộng, 1.0 = đã thu nhỏ)
    // Thêm kiểm tra 'shrinkRange > 0' để tránh lỗi chia cho 0 nếu maxExtent == minExtent
    final double shrinkPercentage = (shrinkRange > 0)
        ? (shrinkOffset / shrinkRange).clamp(0.0, 1.0)
        : 0.0;

    // Tính toán Opacity cho header đầy đủ (FixedHeaderPart)
    // Sẽ mờ dần từ 0% -> 50% co lại (biến mất hoàn toàn ở 50%)
    final double expandedOpacity = (1.0 - shrinkPercentage * 2.0).clamp(0.0, 1.0);

    // Tính toán Opacity cho header thu nhỏ (ShrunkHeaderContent)
    // Sẽ xuất hiện từ 50% -> 100% co lại (xuất hiện ở 50%, rõ hoàn toàn ở 100%)
    final double shrunkOpacity = (shrinkPercentage * 2.0 - 1.0).clamp(0.0, 1.0);

    // Sử dụng Stack để chồng 2 phiên bản header lên nhau
    // và điều khiển độ mờ của chúng để tạo hiệu ứng cross-fade.
    return Stack(
      fit: StackFit.expand, // Đảm bảo Stack lấp đầy không gian của delegate
      children: [
        // 1. Header đầy đủ (FixedHeaderPart)
        if (expandedOpacity > 0)
          Opacity(
            opacity: expandedOpacity,
            child: OverflowBox(
              minHeight: maxExtent,
              maxHeight: maxExtent,
              alignment: Alignment.topCenter,
              child: FixedHeaderPart(
                key: const ValueKey('expanded_header'),
                mainAppBarContentHeight: mainAppBarContentHeight,
                headerPaddingHorizontal: headerPaddingHorizontal,
                headerPaddingVerticalSmall: headerPaddingVerticalSmall,
                searchBarHeight: searchBarHeight,
                searchBarMaxWidth: searchBarMaxWidth,
                onSwitchToLandingMode: onSwitchToLandingMode,
                onSearchSubmitted: onSearchSubmitted,
                onOrderHistoryPressed: onOrderHistoryPressed,
                onChatSupportPressed: onChatSupportPressed,
                onCategorySelected: onCategorySelected,
                selectedCategoryId: selectedCategoryId,
                tourProvider: tourProvider,
                productProvider: productProvider,
                onBookingPressed: onBookingPressed,
                onPartnershipPressed: onPartnershipPressed,
                selectedBookingType: selectedBookingType,
              ),
            ),
          ),

        // 2. Header thu nhỏ (ShrunkHeaderContent)
        if (shrunkOpacity > 0)
          Opacity(
            opacity: shrunkOpacity,
            child: ShrunkHeaderContent(
              key: const ValueKey('shrunk_header'),
              categories: tourProvider?.categories ?? [],
              onCategorySelected: onCategorySelected,
              onBookingPressed: onBookingPressed,
              onPartnershipPressed: onPartnershipPressed,
              onSwitchToLandingMode: onSwitchToLandingMode,
            ),
          ),
      ],
    );
  }

  @override
  bool shouldRebuild(covariant AppHeaderSliverDelegate oldDelegate) {
    // Rebuild nếu bất kỳ tham số nào thay đổi
    return oldDelegate.mainAppBarContentHeight != mainAppBarContentHeight ||
        oldDelegate.headerPaddingHorizontal != headerPaddingHorizontal ||
        oldDelegate.headerPaddingVerticalSmall != headerPaddingVerticalSmall ||
        oldDelegate.searchBarHeight != searchBarHeight ||
        oldDelegate.searchBarMaxWidth != searchBarMaxWidth ||
        oldDelegate.onSwitchToLandingMode != onSwitchToLandingMode ||
        oldDelegate.onSearchSubmitted != onSearchSubmitted ||
        oldDelegate.onOrderHistoryPressed != onOrderHistoryPressed ||
        oldDelegate.onChatSupportPressed != onChatSupportPressed ||
        oldDelegate.onCategorySelected != onCategorySelected ||
        oldDelegate.selectedCategoryId != selectedCategoryId ||
        oldDelegate.tourProvider != tourProvider ||
        oldDelegate.productProvider != productProvider ||
        oldDelegate.onBookingPressed != onBookingPressed ||
        oldDelegate.onPartnershipPressed != onPartnershipPressed ||
        oldDelegate.selectedBookingType != selectedBookingType;
  }
}

// ======================================================
// #### KẾT THÚC: SLIVER DELEGATE MỚI ####
// ======================================================


// ======================================================
// #### BẮT ĐẦU: WIDGET HEADER THU NHỎ (SỬA LỖI OVERFLOW) ####
// ======================================================

// Chiều cao cho 2 dòng của header thu nhỏ
const double kShrunkTopRowHeight = 50.0;
const double kShrunkBottomRowHeight = 60.0; // kShrunkHeaderHeight - kShrunkTopRowHeight

/// Widget này là nội dung cho header khi bị thu nhỏ.
/// Nó có chiều cao cố định `kShrunkHeaderHeight`.
class ShrunkHeaderContent extends StatelessWidget implements PreferredSizeWidget {
  final List<AppwriteCategory> categories;
  final Function(String categoryId, String categoryName) onCategorySelected;
  final Function(String bookingType)? onBookingPressed;
  final Function()? onPartnershipPressed;
  final Function() onSwitchToLandingMode;

  const ShrunkHeaderContent({
    super.key,
    required this.categories,
    required this.onCategorySelected,
    this.onBookingPressed,
    this.onPartnershipPressed,
    required this.onSwitchToLandingMode,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth >= kDesktopWebBreakpoint;

    // SỬA: Lấy l10n và provider
    final l10n = AppLocalizations.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final profileProvider = Provider.of<UserProfileProvider>(context);
    final currentTheme = Theme.of(context);

    // SỬA: Màu nội dung (chữ, icon) luôn là màu sáng
    final Color headerContentColor = Colors.white;

    if (l10n == null) return const SizedBox.shrink(); // An toàn

    return Container(
      height: kShrunkHeaderHeight, // SỬA: Dùng chiều cao mới
      // Dùng nền mờ
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.7),
          backgroundBlendMode: BlendMode.darken,
          image: DecorationImage(
            image: const AssetImage('assets/images/background.jpg'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.3),
              BlendMode.darken,
            ),
          ),
          border: Border(
              bottom: BorderSide(color: Colors.white.withOpacity(0.2), width: 1.0)
          )
      ),
      // SỬA: Cấu trúc thành Column 2 dòng
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          // Dòng 1: Logo/Brand + Auth
          _buildShrunkTopRow(context, authProvider, profileProvider, currentTheme, headerContentColor),
          // Dòng 2: Nút Dịch vụ + Phân loại
          _buildShrunkBottomRow(context, l10n, isDesktop),
        ],
      ),
    );
  }

  /// Dòng 1 của Header thu nhỏ: Logo/Brand và Auth/User
  Widget _buildShrunkTopRow(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData currentTheme, Color headerContentColor) {
    return Container(
      height: kShrunkTopRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Logo và Brand (Lấy từ FixedHeaderPart)
          InkWell(
            onTap: onSwitchToLandingMode,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/logo_app.png',
                  height: 32,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(Icons.home_filled, color: headerContentColor, size: 24);
                  },
                ),
                const SizedBox(width: 6),
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => kPastelGradient.createShader(
                    Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                  ),
                  child: Text(
                    "GoLoca",
                    style: TextStyle(
                      fontFamily: 'PirataOne',
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),

          // 2. Spacer
          const Spacer(),

          // 3. Auth / User Info (Lấy từ FixedHeaderPart)
          authProvider.isLoading
              ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
          )
              : authProvider.isLoggedIn && authProvider.currentUser != null
              ? _buildUserInfoDisplay(context, authProvider, profileProvider, currentTheme, headerContentColor)
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  minimumSize: Size(60, 30),
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    color: kPastelPink,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: Text(
                      "Đăng nhập",
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'Caudex', color: Colors.black),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6.0),
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed(RegisterScreen.routeName),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  minimumSize: Size(60, 30),
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    color: kPastelBlue,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: Text(
                      "Đăng ký",
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'Caudex', color: Colors.black),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dòng 2 của Header thu nhỏ: Nút Dịch vụ và Phân loại
  Widget _buildShrunkBottomRow(BuildContext context, AppLocalizations l10n, bool isDesktop) {
    return Expanded(
      child: Container(
        // Thêm một đường viền mờ phía trên để tách biệt 2 dòng
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1), width: 0.5)),
        ),
        alignment: Alignment.center,
        child: isDesktop
            ? _buildShrunkDesktopContent(context, l10n)
            : _buildShrunkMobileContent(context, l10n),
      ),
    );
  }


  /// Layout thu nhỏ cho Mobile (Chỉ các nút dropdown)
  Widget _buildShrunkMobileContent(BuildContext context, AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center, // SỬA: Căn giữa
      children: [
        // 1. Nút Dịch vụ (Dropdown)
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'flights' || value == 'hotels') {
              onBookingPressed?.call(value);
            } else if (value == 'partnership') {
              onPartnershipPressed?.call();
            }
          },
          child: _buildShrunkButton(
            context,
            "Dịch vụ",
            Icons.room_service_outlined,
          ),
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: 'flights',
              child: ListTile(
                leading: Icon(Icons.flight_takeoff),
                title: Text(l10n.bookFlight),
              ),
            ),
            PopupMenuItem<String>(
              value: 'hotels',
              child: ListTile(
                leading: Icon(Icons.hotel),
                title: Text(l10n.bookHotel),
              ),
            ),
            PopupMenuItem<String>(
              value: 'partnership',
              child: ListTile(
                leading: Icon(Icons.handshake_outlined),
                title: Text("Liên hệ hỗ trợ - hợp tác"),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12), // SỬA: Tăng khoảng cách
        // 2. Nút Phân loại Tours (Dropdown)
        PopupMenuButton<AppwriteCategory>(
          onSelected: (category) {
            onCategorySelected(category.categoryId, category.name);
          },
          child: _buildShrunkButton(
            context,
            "Phân loại Tours",
            Icons.category_outlined,
          ),
          itemBuilder: (BuildContext context) {
            // Thêm "Tất cả" vào danh sách
            final allCategories = [
              AppwriteCategory(id: 'cat0', categoryId: 'cat0', name: 'Tất cả', iconIdentifier: 'grid_view_rounded'),
              ...categories
            ];
            return allCategories.map((AppwriteCategory category) {
              return PopupMenuItem<AppwriteCategory>(
                value: category,
                child: ListTile(
                  leading: Icon(category.iconData, size: 20),
                  title: Text(category.name),
                ),
              );
            }).toList();
          },
        ),
      ],
    );
  }

  /// Layout thu nhỏ cho Desktop (Các nút)
  Widget _buildShrunkDesktopContent(BuildContext context, AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center, // SỬA: Căn giữa
      children: [
        // 1. Các nút dịch vụ (giống _bookingRow)
        _bookingButton(context, l10n.bookFlight, Icons.flight_takeoff, () => onBookingPressed?.call('flights'), false),
        const SizedBox(width: 8),
        _bookingButton(context, l10n.bookHotel, Icons.hotel, () => onBookingPressed?.call('hotels'), false),
        const SizedBox(width: 8),
        _bookingButton(context, "Liên hệ hỗ trợ - hợp tác", Icons.handshake_outlined, onPartnershipPressed, false),

        const VerticalDivider(indent: 12, endIndent: 12, color: Colors.white30, width: 24),

        // 2. Dropdown Categories
        PopupMenuButton<AppwriteCategory>(
          onSelected: (category) {
            onCategorySelected(category.categoryId, category.name);
          },
          // Nút bấm
          child: _buildShrunkButton(
            context,
            "Phân loại Tours",
            Icons.category_outlined,
          ),
          // Danh sách menu
          itemBuilder: (BuildContext context) {
            // Thêm "Tất cả" vào danh sách
            final allCategories = [
              AppwriteCategory(id: 'cat0', categoryId: 'cat0', name: 'Tất cả', iconIdentifier: 'grid_view_rounded'),
              ...categories
            ];
            return allCategories.map((AppwriteCategory category) {
              return PopupMenuItem<AppwriteCategory>(
                value: category,
                child: ListTile(
                  leading: Icon(category.iconData, size: 20),
                  title: Text(category.name),
                ),
              );
            }).toList();
          },
        ),
      ],
    );
  }

  // Nút helper cho layout thu nhỏ (Mobile)
  Widget _buildShrunkButton(BuildContext context, String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white.withOpacity(0.8)),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  // Lấy lại hàm _bookingButton từ FixedHeaderPart
  Widget _bookingButton(BuildContext context, String title, IconData icon, VoidCallback? onPressed, bool isSelected) {
    final Color selectedBg = Colors.white;
    final Color selectedFg = Colors.black87;
    final Color defaultBg = Colors.black.withOpacity(0.5);
    final Color defaultFg = Colors.white.withOpacity(0.8);

    return ElevatedButton.icon(
      icon: Icon(
        icon,
        size: 16,
        color: isSelected ? selectedFg : defaultFg,
      ),
      label: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSelected ? selectedFg : defaultFg,
        ),
      ),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? selectedBg : defaultBg,
        foregroundColor: isSelected ? selectedFg : defaultFg,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }

  // Lấy lại hàm _buildUserInfoDisplay từ FixedHeaderPart
  Widget _buildUserInfoDisplay(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData currentTheme, Color headerContentColor) {
    String displayName = "User";
    if (authProvider.currentUser != null && authProvider.currentUser!.name.isNotEmpty) {
      displayName = authProvider.currentUser!.name;
    }
    Color nameColor = headerContentColor;

    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(ProfileScreen.routeName);
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: currentTheme.colorScheme.surface.withOpacity(0.8),
              backgroundImage: (profileProvider.userProfile?.avatarUrl != null &&
                  profileProvider.userProfile!.avatarUrl!.isNotEmpty)
                  ? NetworkImage(profileProvider.userProfile!.avatarUrl!)
                  : null,
              child: (profileProvider.userProfile?.avatarUrl == null ||
                  profileProvider.userProfile!.avatarUrl!.isEmpty)
                  ? Icon(Icons.beach_access_sharp, size: 20, color: currentTheme.colorScheme.primary)
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                displayName,
                style: currentTheme.textTheme.labelMedium?.copyWith(
                    color: nameColor,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Caudex',
                    fontSize: 11.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }


  @override
  Size get preferredSize => const Size.fromHeight(kShrunkHeaderHeight); // SỬA: Dùng chiều cao mới
}

// ======================================================
// #### KẾT THÚC: WIDGET HEADER THU NHỎ MỚI ####
// ======================================================


/// =================================================================
/// ####               FIXED HEADER PART (Nguyên bản)             ####
/// Đây là widget header đầy đủ của bạn, không thay đổi cấu trúc.
/// =================================================================
class FixedHeaderPart extends StatefulWidget implements PreferredSizeWidget {
  final double mainAppBarContentHeight;
  final double headerPaddingHorizontal;
  final double headerPaddingVerticalSmall;
  final double searchBarHeight;
  final double? searchBarMaxWidth;
  final Function() onSwitchToLandingMode;
  // final Function() onCartPressed; // XÓA
  final Function(String) onSearchSubmitted;
  final Function()? onOrderHistoryPressed;
  final Function()? onChatSupportPressed;
  final Function(String categoryId, String categoryName) onCategorySelected;
  final String? selectedCategoryId;

  final TourProvider? tourProvider;
  final ProductProvider? productProvider;

  // ======================================================
  // #### BƯỚC 1: THÊM CALLBACK MỚI (TUỲ CHỌN) ####
  // ======================================================
  final Function(String bookingType)? onBookingPressed; // Thêm '?' để là optional
  // ======================================================
  // #### THÊM MỚI: CALLBACK CHO NÚT HỢP TÁC ####
  // ======================================================
  final Function()? onPartnershipPressed; // Thêm '?' để là optional

  // ======================================================
  // #### THÊM MỚI: TRƯỜNG ĐỂ TRACK BOOKING TYPE ####
  // ======================================================
  final String? selectedBookingType; // Thêm '?' để là optional

  const FixedHeaderPart({
    super.key,
    required this.mainAppBarContentHeight,
    required this.headerPaddingHorizontal,
    required this.headerPaddingVerticalSmall,
    required this.searchBarHeight,
    this.searchBarMaxWidth,
    required this.onSwitchToLandingMode,
    // required this.onCartPressed, // XÓA
    required this.onSearchSubmitted,
    this.onOrderHistoryPressed,
    this.onChatSupportPressed,
    required this.onCategorySelected,
    this.selectedCategoryId,
    this.tourProvider,
    this.productProvider,

    // ======================================================
    // #### BƯỚC 2: THÊM VÀO CONSTRUCTOR (KHÔNG CÓ 'required') ####
    // ======================================================
    this.onBookingPressed,
    // ======================================================
    // #### THÊM MỚI: THÊM NÚT HỢP TÁC VÀO CONSTRUCTOR ####
    // ======================================================
    this.onPartnershipPressed,

    // ======================================================
    // #### THÊM MỚI: THÊM VÀO CONSTRUCTOR ####
    // ======================================================
    this.selectedBookingType,
  });

  @override
  State<FixedHeaderPart> createState() => _FixedHeaderPartState();

  @override
  Size get preferredSize {
    // Chiều cao này bây giờ được tính toán và sử dụng bởi AppHeaderSliverDelegate
    return Size.fromHeight(
        AppHeaderSliverDelegate._calculateFullHeaderHeight(
          this.headerPaddingVerticalSmall,
          this.mainAppBarContentHeight,
          this.searchBarHeight,
        )
    );
  }
}

class _FixedHeaderPartState extends State<FixedHeaderPart> {
  final TextEditingController _searchController = TextEditingController();

  List<AppwriteCategory> _appwriteCategories = [];
  bool _isLoadingCategories = true;

  // ########## SỬA LỖI ##########
  // Bỏ 'final' để có thể gán lại bên dưới
  AppwriteCategory _allCategory = AppwriteCategory(
    id: 'cat0',
    categoryId: 'cat0',
    name: 'All', // Sẽ được dịch bởi logic sau
    iconIdentifier: 'grid_view_rounded',
  );
  // #############################

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;
    setState(() { _isLoadingCategories = true; });
    try {
      // SỬA: Dùng widget.tourProvider nếu có, nếu không thì tìm
      TourProvider? provider = widget.tourProvider ?? (context.mounted ? Provider.of<TourProvider>(context, listen: false) : null);

      if (provider == null) {
        throw Exception("TourProvider not found");
      }

      // ########## SỬA LỖI ##########
      // Gán lại toàn bộ đối tượng thay vì gán vào trường 'name' final
      _allCategory = AppwriteCategory(
        id: 'cat0',
        categoryId: 'cat0',
        // ======================================================
        // #### SỬA LỖI: DÙNG STRING CỐ ĐỊNH ####
        // ======================================================
        name: 'Tất cả', // Lỗi l10n.allCategories
        iconIdentifier: 'grid_view_rounded',
      );
      // #############################

      // SỬA: Dùng `TourProvider`
      if (provider.categories.isEmpty) {
        await provider.fetchCategories();
      }
      if (mounted) {
        _appwriteCategories = [_allCategory, ...provider.categories];
      }

      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }

    } catch (e) {
      developer.log("Lỗi tải categories trong FixedHeaderPart: $e", name: "FixedHeaderPart");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Không thể tải danh mục: ${e.toString()}")),
        );
        setState(() {
          _appwriteCategories = [_allCategory];
          _isLoadingCategories = false;
        });
      }
    }
  }

  Widget _buildUserInfoDisplay(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData currentTheme, Color headerContentColor) {
    String displayName = "User";
    if (authProvider.currentUser != null && authProvider.currentUser!.name.isNotEmpty) {
      displayName = authProvider.currentUser!.name;
    }
    // SỬA: Màu tên dựa trên headerContentColor (vì nền đã tối)
    Color nameColor = headerContentColor; // Sửa thành màu trắng/sáng

    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(ProfileScreen.routeName);
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min, // SỬA LỖI GÕ MÁY (Xoá 'MainAxisSize:' thừa)
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: currentTheme.colorScheme.surface.withOpacity(0.8),
              backgroundImage: (profileProvider.userProfile?.avatarUrl != null &&
                  profileProvider.userProfile!.avatarUrl!.isNotEmpty)
                  ? NetworkImage(profileProvider.userProfile!.avatarUrl!)
                  : null,
              child: (profileProvider.userProfile?.avatarUrl == null ||
                  profileProvider.userProfile!.avatarUrl!.isEmpty)
                  ? Icon(Icons.beach_access_sharp, size: 20, color: currentTheme.colorScheme.primary) // Đổi màu icon placeholder
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                displayName,
                style: currentTheme.textTheme.labelMedium?.copyWith(
                    color: nameColor,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Caudex',
                    fontSize: 11.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySectionContent(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    // ======================================================
    // #### SỬA: Màu và size theo yêu cầu ####
    // ======================================================
    final Color itemColor = Colors.white; // SỬA: Chữ trắng (was white70)
    final Color selectedTextColor = Colors.black87; // SỬA: Chữ đen
    // final Color selectedBgColor = kPastelBlue; // SỬA: Nền xanh pastel (Không dùng nữa, đổi sang trắng)

    const double categoryListHeight = 48.0; // SỬA: Tăng (was 40.0)
    const double categoriesHeaderSectionHeight = categoryListHeight + 16.0; // Giờ là 64.0

    if (_isLoadingCategories && _appwriteCategories.length <= 1) {
      return SizedBox(
        height: categoriesHeaderSectionHeight,
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
      );
    }

    return Container(
      // SỬA: Nền trong suốt vì header đã có nền
      color: Colors.transparent,
      height: categoriesHeaderSectionHeight,
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: widget.headerPaddingHorizontal),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _appwriteCategories.map((category) {
              // ======================================================
              // #### SỬA LỖI LOGIC CATEGORY ####
              // ======================================================
              bool isSelected = widget.selectedCategoryId == category.categoryId;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: FilterChip(
                  label: Text(category.name),
                  avatar: Icon(
                    category.iconData,
                    size: 17, // SỬA: Tăng size (was 16)
                    color: isSelected ? selectedTextColor : itemColor, // SỬA: Đổi màu
                  ),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    widget.onCategorySelected(category.categoryId, category.name);
                  },
                  // ======================================================
                  // #### SỬA: Style theo yêu cầu (Nền trắng khi chọn) ####
                  // ======================================================
                  backgroundColor: isSelected
                      ? Colors.white // SỬA: Nền trắng
                      : Colors.black.withOpacity(0.6), // Nền tối mờ
                  labelStyle: currentTheme.textTheme.labelSmall?.copyWith(
                      color: isSelected ? selectedTextColor : itemColor, // SỬA: Đổi màu
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 12 // SỬA: Tăng size (was 11)
                  ),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: isSelected
                          ? Colors.white.withOpacity(0.0) // SỬA: Viền cùng màu nền
                          : Colors.white.withOpacity(0.0), // Viền trắng mờ
                      width: 1.0,
                    ),
                  ),
                  checkmarkColor: selectedTextColor, // SỬA: Đổi màu
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0), // SỬA: Tăng padding (was 10, 8)
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ======================================================
  // #### BƯỚC 3: SỬA CÁC HÀM HELPER CHO NÚT BOOKING ####
  // ======================================================

  // HÀNG MỚI CHO ĐẶT VÉ VÀ KHÁCH SẠN
  // SỬA: Thêm tham số selectedBookingType
  Widget _buildBookingRow(BuildContext context, AppLocalizations l10n, bool isMobile, String? selectedBookingType) {
    // Các nút này sẽ luôn ở giữa
    MainAxisAlignment alignment = MainAxisAlignment.center;

    return Row(
      mainAxisAlignment: alignment,
      children: [
        _bookingButton(
          context,
          l10n.bookFlight, // Giữ lại vì key này đã có
          Icons.flight_takeoff,
          // SỬA: Gọi callback, kiểm tra null bằng '?.'
              () => widget.onBookingPressed?.call('flights'),
          // SỬA: Thêm trạng thái selected
          selectedBookingType == 'flights',
        ),
        const SizedBox(width: 16),
        _bookingButton(
          context,
          l10n.bookHotel, // Giữ lại vì key này đã có
          Icons.hotel,
          // SỬA: Gọi callback, kiểm tra null bằng '?.'
              () => widget.onBookingPressed?.call('hotels'),
          // SỬA: Thêm trạng thái selected
          selectedBookingType == 'hotels',
        ),
        // ======================================================
        // #### THÊM MỚI: NÚT HỢP TÁC ####
        // ======================================================
        const SizedBox(width: 16),
        _bookingButton(
          context,
          "Liên hệ hỗ trợ - hợp tác", // Yêu cầu dùng string này
          Icons.handshake_outlined,
          // SỬA: Gọi callback mới, kiểm tra null bằng '?.'
              () => widget.onPartnershipPressed?.call(),
          // SỬA: Thêm trạng thái selected
          selectedBookingType == 'partnership',
        ),
        // ======================================================
      ],
    );
  }

  // Widget trợ giúp cho các nút đặt vé mới
  // SỬA: Tham số cuối là VoidCallback? và bool isSelected
  Widget _bookingButton(BuildContext context, String title, IconData icon, VoidCallback? onPressed, bool isSelected) {
    final theme = Theme.of(context);

    // ======================================================
    // #### SỬA: Định nghĩa style dựa trên isSelected ####
    // ======================================================

    // Style khi được chọn (Giống category: nền trắng, chữ đen)
    final Color selectedBg = Colors.white;
    final Color selectedFg = Colors.black87;

    // Style khi không được chọn (Style gốc)
    final Color defaultBg = Colors.black.withOpacity(0.5);
    final Color defaultFg = Colors.white.withOpacity(0.8);
    // ======================================================

    return ElevatedButton.icon(
      icon: Icon(
        icon,
        size: 16,
        color: isSelected ? selectedFg : defaultFg, // SỬA: Đổi màu icon
      ),
      label: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSelected ? selectedFg : defaultFg, // SỬA: Đổi màu chữ
        ),
      ),
      // SỬA: Dùng onPressed được truyền vào
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        // SỬA: Style cho nền
        backgroundColor: isSelected ? selectedBg : defaultBg, // SỬA: Đổi màu nền
        foregroundColor: isSelected ? selectedFg : defaultFg, // SỬA: Đổi màu foreground
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }
  // ======================================================


  @override
  Widget build(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    // SỬA: Màu nội dung header (chữ, icon) luôn là màu sáng do nền tối
    final Color headerContentColor = Colors.white;
    final AuthProvider authProvider = Provider.of<AuthProvider>(context);
    final UserProfileProvider profileProvider = Provider.of<UserProfileProvider>(context);

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool showWebSpecificIcons = kIsWeb && authProvider.isLoggedIn && screenWidth >= kDesktopWebBreakpoint;
    final bool showLogoAndTitle = screenWidth > kSmallScreenBreakpoint;

    final double effectiveSearchBarMaxWidth = widget.searchBarMaxWidth ?? 450.0;
    final double reducedTopPaddingFactor = 0.5;
    final double reducedBottomPaddingFactor = 0.8;
    final double minimalVerticalGap = 2.0;

    bool isAdminAndInUserView = authProvider.isAdmin && !authProvider.isInAdminView;

    // ======================================================
    // #### THÊM 2 BIẾN: l10n và isMobile ####
    // ======================================================
    // SỬA: Kiểm tra l10n != null
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      // Xử lý khi l10n chưa tải kịp, có thể hiển thị loading
      return Container(color: Colors.black, child: const Center(child: CircularProgressIndicator()));
    }
    final bool isMobile = screenWidth < kDesktopWebBreakpoint;
    // ======================================================

    // ======================================================
    // #### SỬA ĐỔI CHÍNH ####
    // ======================================================
    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: Container(
        // ======================================================
        // #### SỬA NỀN HEADER (BACKGROUND) ####
        // ======================================================
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage('assets/images/background.jpg'), // THÊM HÌNH NÀY VÀO ASSETS
            fit: BoxFit.cover,
            // Lớp phủ màu đen
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.3),
              BlendMode.darken,
            ),
          ),
        ),
        // ======================================================
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  widget.headerPaddingHorizontal,
                  (widget.headerPaddingVerticalSmall * reducedTopPaddingFactor) + MediaQuery.of(context).padding.top,
                  widget.headerPaddingHorizontal,
                  minimalVerticalGap / 2
              ),
              child: SizedBox(
                height: widget.mainAppBarContentHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: widget.onSwitchToLandingMode,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4.0, right: 10.0),
                        child: Icon(Icons.home, color: headerContentColor, size: 28),
                      ),
                    ),
                    if (showLogoAndTitle)
                      Expanded(
                        child: GestureDetector(
                          onTap: widget.onSwitchToLandingMode,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/images/logo_app.png',
                                height: 38,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(Icons.home_filled, color: headerContentColor, size: 26);
                                },
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: ShaderMask(
                                  blendMode: BlendMode.srcIn,
                                  shaderCallback: (bounds) => kPastelGradient.createShader(
                                    Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                                  ),
                                  child: Text(
                                    "GoLoca",
                                    style: TextStyle(
                                      fontFamily: 'PirataOne',
                                      color: Colors.white, // Giữ màu trắng cho shader
                                      fontSize: 25,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if(!showLogoAndTitle) const Spacer(),
                    if (isAdminAndInUserView) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 0.0),
                        child: TextButton(
                          onPressed: () {
                            authProvider.switchToAdminView();
                            Navigator.of(context).pushNamedAndRemoveUntil(AdminLayoutScreen.routeName, (route) => false);
                          },
                          style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              backgroundColor: Color(0xFFE6A4B4),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.manage_accounts_rounded, size: 16, color: Colors.pinkAccent.withOpacity(0.8)),
                              const SizedBox(width: 4),
                              Text("Management", style: TextStyle(color: Colors.black.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis,),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                    ],
                    authProvider.isLoading
                        ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.0),
                      child: SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                    )
                        : authProvider.isLoggedIn && authProvider.currentUser != null
                        ? _buildUserInfoDisplay(context, authProvider, profileProvider, currentTheme, headerContentColor)
                        : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ======================================================
                        // #### SỬA NÚT ĐĂNG NHẬP (MÀU HỒNG) ####
                        // ======================================================
                        TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                            minimumSize: Size(60, 30),
                          ),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: kPastelPink, // SỬA: Nền hồng
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              alignment: Alignment.center,
                              child: Text(
                                "Đăng nhập", // SỬA LỖI: Dùng string cố định
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'Caudex', color: Colors.black), // SỬA: Chữ đen
                              ),
                            ),
                          ),
                        ),
                        // ======================================================
                        const SizedBox(width: 6.0),
                        // ======================================================
                        // #### SỬA NÚT ĐĂNG KÝ (MÀU XANH) ####
                        // ======================================================
                        TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(RegisterScreen.routeName),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                            minimumSize: Size(60, 30),
                          ),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: kPastelBlue, // SỬA: Nền xanh
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              alignment: Alignment.center,
                              child: Text(
                                "Đăng ký", // SỬA LỖI: Dùng string cố định
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'Caudex', color: Colors.black),
                              ),
                            ),
                          ),
                        ),
                        // ======================================================
                      ],
                    ),
                    const SizedBox(width: 8.0),
                    if (showWebSpecificIcons) ...[
                      if (widget.onChatSupportPressed != null && !authProvider.isAdmin) ...[
                        IconButton(
                          tooltip: "Chat Hỗ trợ", // SỬA LỖI: Dùng string cố định
                          icon: Icon(
                            Icons.support_agent_outlined,
                            color: headerContentColor.withOpacity(0.9),
                            size: (currentTheme.appBarTheme.iconTheme?.size ?? 20),
                          ),
                          onPressed: widget.onChatSupportPressed,
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          constraints: const BoxConstraints(),
                        ),
                        if (widget.onOrderHistoryPressed != null) const SizedBox(width: 4.0),
                      ],
                      if (widget.onOrderHistoryPressed != null) ...[
                        IconButton(
                          tooltip: "Lịch sử đặt chỗ", // SỬA LỖI: Dùng string cố định
                          icon: Icon(
                            Icons.receipt_long_outlined,
                            color: headerContentColor.withOpacity(0.9),
                            size: (currentTheme.appBarTheme.iconTheme?.size ?? 20),
                          ),
                          onPressed: widget.onOrderHistoryPressed,
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                      if ((widget.onChatSupportPressed != null && !authProvider.isAdmin) || widget.onOrderHistoryPressed != null)
                        const SizedBox(width: 8.0),
                    ],

                    // XÓA NÚT GIỎ HÀNG
                  ],
                ),
              ),
            ),

            // ======================================================
            // #### THÊM HÀNG BOOKING VÀO ĐÂY ####
            // ======================================================
            const SizedBox(height: 8), // Khoảng cách
            // SỬA: Truyền thêm widget.selectedBookingType
            _buildBookingRow(context, l10n, isMobile, widget.selectedBookingType),
            // ======================================================

            Padding(
              // ======================================================
              // #### SỬA: Tăng padding cho thanh tìm kiếm ####
              // ======================================================
              padding: EdgeInsets.fromLTRB(
                  widget.headerPaddingHorizontal,
                  minimalVerticalGap / 2 + 12, // SỬA: Tăng padding top (was 8)
                  widget.headerPaddingHorizontal,
                  (widget.headerPaddingVerticalSmall * reducedBottomPaddingFactor) + 4 // SỬA: Tăng padding bottom (was 2)
              ),
              child: Center(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: effectiveSearchBarMaxWidth,
                  ),
                  height: widget.searchBarHeight,
                  child: TextField(
                    controller: _searchController,
                    // ======================================================
                    // #### SỬA: Style thanh tìm kiếm ####
                    // ======================================================
                    style: textTheme.bodyMedium?.copyWith(color: Colors.black, fontSize: 13), // SỬA: Tăng font
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search, color: Colors.white, size: 20), // SỬA: Thêm icon
                      hintText: "Tìm kiếm trải nghiệm...", // SỬA LỖI: Dùng string cố định
                      fillColor: Colors.black.withOpacity(0.5),
                      hintStyle: TextStyle(color: Colors.white54, fontSize: 13), // SỬA: Tăng font
                      // (Các style khác (viền, v.v.) được lấy từ theme)
                    ),
                    onSubmitted: (query) {
                      if (query.isNotEmpty) {
                        widget.onSearchSubmitted(query);
                        _searchController.clear();
                      }
                    },
                  ),
                ),
              ),
            ),

            // ======================================================
            // #### SỬA ĐỔI CHÍNH ####
            // ======================================================
            _buildCategorySectionContent(context),
          ],
        ),
      ),
    );
  }
}