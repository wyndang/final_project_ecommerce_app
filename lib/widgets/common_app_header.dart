// final_project/lib/widgets/common_app_header.dart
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

const double kDesktopWebBreakpoint = 768.0;

class FixedHeaderPart extends StatefulWidget implements PreferredSizeWidget {
  final double mainAppBarContentHeight;
  final double headerPaddingHorizontal;
  final double headerPaddingVerticalSmall;
  final double searchBarHeight;
  final double? searchBarMaxWidth;
  final Function() onSwitchToLandingMode;
  final Function() onCartPressed;
  final Function(String) onSearchSubmitted;
  final Function()? onOrderHistoryPressed;
  final Function()? onChatSupportPressed;

  const FixedHeaderPart({
    super.key,
    required this.mainAppBarContentHeight,
    required this.headerPaddingHorizontal,
    required this.headerPaddingVerticalSmall,
    required this.searchBarHeight,
    this.searchBarMaxWidth,
    required this.onSwitchToLandingMode,
    required this.onCartPressed,
    required this.onSearchSubmitted,
    this.onOrderHistoryPressed,
    this.onChatSupportPressed,
  });

  @override
  State<FixedHeaderPart> createState() => _FixedHeaderPartState();

  @override
  Size get preferredSize {
    final double reducedTopPaddingFactor = 0.5;
    final double reducedBottomPaddingFactor = 0.8;
    final double minimalVerticalGap = 2.0;

    double logicalTopPadding = headerPaddingVerticalSmall * reducedTopPaddingFactor;
    double topRowBottomPadding = minimalVerticalGap / 2;
    double searchRowTopPadding = minimalVerticalGap / 2;
    double searchRowBottomPadding = (headerPaddingVerticalSmall * reducedBottomPaddingFactor) + 2;

    return Size.fromHeight(
        logicalTopPadding +
            mainAppBarContentHeight +
            topRowBottomPadding +
            searchRowTopPadding +
            searchBarHeight +
            searchRowBottomPadding
    );
  }
}

class _FixedHeaderPartState extends State<FixedHeaderPart> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildUserInfoDisplay(BuildContext context, AuthProvider authProvider, UserProfileProvider profileProvider, ThemeData currentTheme, Color headerContentColor) {
    String displayName = "User";
    if (authProvider.currentUser != null && authProvider.currentUser!.name.isNotEmpty) {
      displayName = authProvider.currentUser!.name;
    }
    String roleText = authProvider.isAdmin ? "Admin" : "User";
    Color nameColor = currentTheme.colorScheme.primary;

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
                  ? Icon(Icons.person_outline, size: 20, color: headerContentColor.withOpacity(0.85))
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    displayName,
                    style: currentTheme.textTheme.labelMedium?.copyWith(
                        color: nameColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    roleText,
                    style: currentTheme.textTheme.labelSmall?.copyWith(
                        color: headerContentColor.withOpacity(0.85),
                        fontSize: 9.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainAppBarContent(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    final Color headerContentColor = Colors.white;
    final AuthProvider authProvider = Provider.of<AuthProvider>(context);
    final UserProfileProvider profileProvider = Provider.of<UserProfileProvider>(context);

    final double screenWidth = MediaQuery.of(context).size.width;
    final bool showWebSpecificIcons = kIsWeb && authProvider.isLoggedIn && screenWidth >= kDesktopWebBreakpoint;

    final double effectiveSearchBarMaxWidth = widget.searchBarMaxWidth ?? 450.0;
    final double reducedTopPaddingFactor = 0.5;
    final double reducedBottomPaddingFactor = 0.8;
    final double minimalVerticalGap = 2.0;

    bool isAdminAndInUserView = authProvider.isAdmin && !authProvider.isInAdminView;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black, Color(0xFF212121), Color(0xFF424242), Color(0xFF424242),
            Color(0xFF616161), Color(0xFF9E9E9E), Color(0xFF9E9E9E), Color(0xFFE0E0E0)
          ],
          stops: [0.0, 0.3, 0.6, 0.85, 0.95, 0.99, 0.99, 1.0],
          begin: Alignment.centerLeft, end: Alignment.centerRight,
        ),
      ),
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
                      child: Icon(Icons.home_outlined, color: headerContentColor, size: 26),
                    ),
                  ),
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
                              return Icon(Icons.storefront, color: headerContentColor, size: 26);
                            },
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              "ChitsTech",
                              style: TextStyle(
                                fontFamily: 'Yellowtail',
                                color: const Color.fromRGBO(187, 161, 132, 1),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- ACTION ITEMS WITH IMPROVED SPACING ---
                  if (isAdminAndInUserView) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 0.0), // No specific right padding here, use SizedBox
                      child: TextButton(
                        onPressed: () {
                          authProvider.switchToAdminView();
                          Navigator.of(context).pushNamedAndRemoveUntil(AdminLayoutScreen.routeName, (route) => false);
                        },
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            backgroundColor: Colors.black.withOpacity(0.7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.manage_accounts_rounded, size: 16, color: headerContentColor.withOpacity(0.9)),
                            const SizedBox(width: 4),
                            Text("Management", style: TextStyle(color: headerContentColor.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis,),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0), // Space after admin button
                  ],

                  authProvider.isLoading
                      ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  )
                      : authProvider.isLoggedIn && authProvider.currentUser != null
                      ? _buildUserInfoDisplay(context, authProvider, profileProvider, currentTheme, headerContentColor)
                      : Row( // Login/Register Buttons
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton(
                          onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromRGBO(147,124,97,1).withOpacity(0.5),
                              foregroundColor: headerContentColor,
                              side: BorderSide(color: headerContentColor.withOpacity(0.5)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              textStyle: const TextStyle(fontSize: 9.0, fontWeight: FontWeight.w500)
                          ),
                          child: const Text("Đăng nhập")
                      ),
                      const SizedBox(width: 6.0), // Increased space between Login and Register
                      TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(RegisterScreen.routeName),
                          style: TextButton.styleFrom(
                              backgroundColor: Colors.black.withOpacity(0.25),
                              foregroundColor: headerContentColor.withOpacity(0.85),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              textStyle: const TextStyle(fontSize: 9.0, fontWeight: FontWeight.w500),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          child: const Text("Đăng ký")
                      ),
                    ],
                  ),

                  const SizedBox(width: 8.0), // Consistent large space after Auth block

                  if (showWebSpecificIcons) ...[
                    if (widget.onChatSupportPressed != null) ...[
                      IconButton(
                        tooltip: "Chat Hỗ trợ",
                        icon: Icon(
                          Icons.support_agent_outlined,
                          color: headerContentColor.withOpacity(0.9),
                          size: (currentTheme.appBarTheme.iconTheme?.size ?? 20),
                        ),
                        onPressed: widget.onChatSupportPressed,
                        padding: const EdgeInsets.symmetric(horizontal: 6.0), // Adjusted for better spacing
                        constraints: const BoxConstraints(),
                      ),
                      // Add space only if the next icon is also present
                      if (widget.onOrderHistoryPressed != null) const SizedBox(width: 4.0),
                    ],

                    if (widget.onOrderHistoryPressed != null) ...[
                      IconButton(
                        tooltip: "Lịch sử đơn hàng",
                        icon: Icon(
                          Icons.receipt_long_outlined,
                          color: headerContentColor.withOpacity(0.9),
                          size: (currentTheme.appBarTheme.iconTheme?.size ?? 20),
                        ),
                        onPressed: widget.onOrderHistoryPressed,
                        padding: const EdgeInsets.symmetric(horizontal: 6.0), // Adjusted for better spacing
                        constraints: const BoxConstraints(),
                      ),
                    ],
                    // Space after the web icons block, only if at least one was shown
                    if (widget.onChatSupportPressed != null || widget.onOrderHistoryPressed != null)
                      const SizedBox(width: 8.0),
                  ],

                  // Cart Icon
                  Padding(
                    padding: const EdgeInsets.only(right: 4.0), // Minimal right padding for the end
                    child: InkWell(
                      onTap: widget.onCartPressed,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.shopping_cart_outlined,
                          color: const Color.fromRGBO(162, 137, 108, 1),
                          size: (currentTheme.appBarTheme.iconTheme?.size ?? 20) + 2,
                        ),
                      ),
                    ),
                  ),
                  // --- END OF ACTION ITEMS ---
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                widget.headerPaddingHorizontal,
                minimalVerticalGap / 2,
                widget.headerPaddingHorizontal,
                (widget.headerPaddingVerticalSmall * reducedBottomPaddingFactor) + 2
            ),
            child: Center(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: effectiveSearchBarMaxWidth,
                ),
                height: widget.searchBarHeight,
                child: TextField(
                  controller: _searchController,
                  style: textTheme.bodyMedium?.copyWith(fontSize: 10, color: Colors.black87),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: "Tìm kiếm sản phẩm...",
                    fillColor: Colors.white.withOpacity(0.85),
                    filled: true,
                    hintStyle: TextStyle(color: Colors.grey.shade700, fontSize: 10),
                    prefixIcon: Icon(Icons.search, size: (currentTheme.iconTheme.size ?? 16) - 1, color: Colors.grey.shade700),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22.0),
                      borderSide: BorderSide(color:Colors.white,style:BorderStyle.solid),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22.0),
                      borderSide: BorderSide(color: currentTheme.colorScheme.primary.withOpacity(0.7), width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: _buildMainAppBarContent(context),
    );
  }
}

// CategoriesHeaderSliver class remains unchanged from your provided code
class CategoriesHeaderSliver extends StatefulWidget {
  final double categoriesHeaderSectionHeight;
  final Function(String categoryId, String categoryName) onCategorySelected;
  final String? selectedCategoryId;
  final double headerPaddingHorizontal;
  final double categoryTitlePaddingTop;
  final double categoryTitlePaddingBottom;
  final double categoryIconRadius;
  final double categoryIconSize;
  final double categoryTextFontSize;
  final double categoryListHeight;

  const CategoriesHeaderSliver({
    super.key,
    required this.categoriesHeaderSectionHeight,
    required this.onCategorySelected,
    this.selectedCategoryId,
    required this.headerPaddingHorizontal,
    required this.categoryTitlePaddingTop,
    required this.categoryTitlePaddingBottom,
    required this.categoryIconRadius,
    required this.categoryIconSize,
    required this.categoryTextFontSize,
    required this.categoryListHeight,
  });

  @override
  State<CategoriesHeaderSliver> createState() => _CategoriesHeaderSliverState();
}

class _CategoriesHeaderSliverState extends State<CategoriesHeaderSliver> {
  List<AppwriteCategory> _appwriteCategories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;
    setState(() { _isLoadingCategories = true; });
    try {
      final appwriteService = Provider.of<AppwriteService>(context, listen: false);
      _appwriteCategories = await appwriteService.getCategories();
    } catch (e) {
      print("Lỗi tải categories trong CategoriesHeaderSliver: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Không thể tải danh mục: ${e.toString()}")),
        );
      }
    }
    if (mounted) {
      setState(() { _isLoadingCategories = false; });
    }
  }

  Widget _buildCategorySectionContent(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    final Color itemColorOnHeader = Colors.white.withOpacity(0.7);
    final Color categoryIconBg = Color.fromRGBO(147,124,97,1);

    if (_isLoadingCategories) {
      return SizedBox(
        height: widget.categoryListHeight,
        child: const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.0)),
      );
    }
    if (_appwriteCategories.isEmpty && !_isLoadingCategories) {
      return SizedBox(
        height: widget.categoryListHeight,
        child: Center(child: Text("Không có danh mục nào.", style: TextStyle(color: itemColorOnHeader))),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.headerPaddingHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: widget.categoryTitlePaddingTop, bottom: widget.categoryTitlePaddingBottom),
            child: Text(
              "Popular Categories",
              style: textTheme.titleMedium?.copyWith(color: Colors.white.withOpacity(0.7), fontSize: 13,fontWeight: FontWeight.bold),
            ),
          ),
          Center(
            child: SizedBox(
              height: widget.categoryListHeight,
              child: ListView.builder(
                shrinkWrap: true,
                scrollDirection: Axis.horizontal,
                itemCount: _appwriteCategories.length,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  final category = _appwriteCategories[index];
                  bool isSelected = widget.selectedCategoryId == category.categoryId;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: InkWell(
                      onTap: () => widget.onCategorySelected(category.categoryId, category.name),
                      borderRadius: BorderRadius.circular(widget.categoryIconRadius + 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: EdgeInsets.all(isSelected ? 1.5 : 0.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: isSelected ? Border.all(color: Colors.white, width: 1.5) : null,
                            ),
                            child: CircleAvatar(
                              radius: widget.categoryIconRadius,
                              backgroundColor: categoryIconBg,
                              child: Icon(
                                category.iconData,
                                size: widget.categoryIconSize,
                                color: itemColorOnHeader,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3.5),
                          Text(
                            category.name,
                            style: textTheme.labelSmall?.copyWith(
                                color: itemColorOnHeader.withOpacity(isSelected ? 1.0 : 0.9),
                                fontSize: widget.categoryTextFontSize,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.black,
      ),
      height: widget.categoriesHeaderSectionHeight,
      child: _buildCategorySectionContent(context),
    );
  }
}