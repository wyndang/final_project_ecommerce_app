// final_project/lib/features/profiles/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; // Cho NumberFormat

// Providers
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
// Models
import 'package:final_project/models/appwrite_address.dart';
// Widgets
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/profiles/widgets/user_profile_info_section.dart';
// Screens
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/profiles/screens/address_list_screen.dart';
import 'package:final_project/features/orders/screens/order_history_screen.dart'; // THÊM MÀN HÌNH LỊCH SỬ ĐƠN HÀNG


class ProfileScreen extends StatefulWidget {
  static const String routeName = '/profile';
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  final _formKeyPassword = GlobalKey<FormState>();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmNewPasswordController = TextEditingController();

  late UserProfileProvider _profileProvider;

  // Header dimensions
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;


  @override
  void initState() {
    super.initState();
    _profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
      await _profileProvider.loadUserProfile(authProvider.currentUser!.$id);
      if (!_profileProvider.errorOccurredLoadingProfilePublic && _profileProvider.userProfile != null) {
        await _profileProvider.loadAddresses(authProvider.currentUser!.$id);
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }

  void _changePassword() async {
    if (!_formKeyPassword.currentState!.validate()) return;
    final success = await _profileProvider.changePassword(
      _oldPasswordController.text,
      _newPasswordController.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Đổi mật khẩu thành công!' : 'Đổi mật khẩu thất bại: ${_profileProvider.error ?? "Lỗi không xác định"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        _formKeyPassword.currentState?.reset();
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmNewPasswordController.clear();
      }
    }
  }

  void _showForgotPasswordDialog() {
    final authP = Provider.of<AuthProvider>(context, listen: false);
    _profileProvider.showForgotPasswordDialog(context, authP.currentUser?.email);
  }

  Widget _buildAddressManagementSection(ThemeData theme, UserProfileProvider profileProviderConsumer) {
    // MODIFIED: Declare and determine defaultAddress BEFORE returning the Column
    AppwriteAddress? defaultAddress;
    if (profileProviderConsumer.userProfile?.defaultShippingAddressId != null &&
        profileProviderConsumer.addresses.isNotEmpty) {
      try {
        defaultAddress = profileProviderConsumer.addresses.firstWhere(
                (addr) => addr.id == profileProviderConsumer.userProfile!.defaultShippingAddressId);
      } catch (e) { /* no-op, defaultAddress will remain null */ }
    } else if (profileProviderConsumer.addresses.isNotEmpty) {
      try {
        defaultAddress = profileProviderConsumer.addresses.firstWhere((addr) => addr.isDefault);
      } catch (e) { /* no-op, defaultAddress will remain null */ }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Địa chỉ Giao hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
            TextButton.icon(
              icon: Icon(Icons.edit_location_alt_outlined, size: 20, color: theme.colorScheme.primary),
              label: Text("Quản lý", style: TextStyle(color: theme.colorScheme.primary, fontSize: 13, fontWeight: FontWeight.w500)),
              onPressed: () {
                Navigator.of(context).pushNamed(AddressListScreen.routeName);
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            )
          ],
        ),
        const SizedBox(height: 12),
        // Use conditional rendering based on the determined defaultAddress
        if (profileProviderConsumer.isLoadingAddresses && defaultAddress == null) ...[
          const Center(child: SizedBox(height: 50, child: CircularProgressIndicator(strokeWidth: 2))),
        ] else if (defaultAddress != null) ...[
          Card(
            elevation: 1.5,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              leading: Icon(Icons.home_work_outlined, color: theme.colorScheme.primary, size: 30),
              title: Text(defaultAddress.recipientName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 15)),
              subtitle: Text(
                "${defaultAddress.streetAddress}, ${defaultAddress.ward}\n${defaultAddress.district}, ${defaultAddress.city}\nSĐT: ${defaultAddress.phone}",
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4, fontSize: 12),
              ),
              isThreeLine: true,
              trailing: Chip(
                label: const Text('Mặc định'),
                backgroundColor: theme.colorScheme.primary.withAlpha(30),
                labelStyle: TextStyle(fontSize: 9.5, color: theme.colorScheme.primary, fontWeight: FontWeight.w500),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ] else ...[
          InkWell(
            onTap: () => Navigator.of(context).pushNamed(AddressListScreen.routeName),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                  border: Border.all(color: theme.dividerColor.withAlpha(178)),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_location_outlined, color: theme.textTheme.bodyMedium?.color?.withAlpha(178), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "Chưa có địa chỉ mặc định. Quản lý ngay!",
                    style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: theme.textTheme.bodyMedium?.color?.withAlpha(178)),
                  ),
                ],
              ),
            ),
          ),
        ]
      ],
    );
  }

  Widget _buildOrderAndLoyaltySection(ThemeData theme, UserProfileProvider profileProviderConsumer) {
    // Ensure loyaltyPoints is accessed safely
    final loyaltyPoints = profileProviderConsumer.userProfile?.loyaltyPoints ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Đơn hàng & Điểm thưởng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Card(
          elevation: 1.5,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.receipt_long_outlined, color: theme.colorScheme.secondary, size: 26),
                title: Text('Lịch sử đơn hàng', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).pushNamed(OrderHistoryScreen.routeName);
                },
              ),
              Divider(height: 1, indent: 16, endIndent: 16, color: theme.dividerColor.withOpacity(0.3)),
              ListTile(
                leading: Icon(Icons.star_outline_rounded, color: Colors.amber.shade600, size: 28),
                title: Text('Điểm thưởng của bạn', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5)),
                trailing: Text(
                  NumberFormat('#,##0').format(loyaltyPoints) + ' điểm',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.amber.shade700, fontSize: 14.5),
                ),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Bạn đang có $loyaltyPoints điểm thưởng.')),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordFormSection(ThemeData theme) {
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: theme.colorScheme.onSurface,
      backgroundColor: theme.cardTheme.color,
      side: BorderSide(color: theme.dividerColor, width: 1),
      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    return Form(
      key: _formKeyPassword,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bảo mật Tài khoản', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          TextFormField(
            controller: _oldPasswordController,
            decoration: const InputDecoration(labelText: 'Mật khẩu cũ', prefixIcon: Icon(Icons.vpn_key, size: 20)),
            obscureText: true,
            validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập mật khẩu cũ' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _newPasswordController,
            decoration: const InputDecoration(labelText: 'Mật khẩu mới', prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
            obscureText: true,
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu mới!';
              if (value.length < 8) return 'Mật khẩu mới phải có ít nhất 8 ký tự!';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmNewPasswordController,
            decoration: const InputDecoration(labelText: 'Xác nhận mật khẩu mới', prefixIcon: Icon(Icons.lock_reset_rounded, size: 20)),
            obscureText: true,
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng xác nhận mật khẩu mới';
              if (value != _newPasswordController.text) return 'Mật khẩu xác nhận không khớp';
              return null;
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: _profileProvider.isLoadingProfile
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.key_rounded, size: 18),
                  label: const Text('Đổi mật khẩu'),
                  style: buttonStyle,
                  onPressed: _profileProvider.isLoadingProfile ? null : _changePassword,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Quên mật khẩu?'),
                  style: buttonStyle,
                  onPressed: _showForgotPasswordDialog,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    if (!authProvider.isLoggedIn || authProvider.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(LoginScreen.routeName, (route) => false);
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    double maxContentWidth = 600;
    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: (query) {
        Navigator.pushNamedAndRemoveUntil(context, LandingScreen.routeName, (route) => false, arguments: {'initialSearchQuery': query});
      },
    );

    return Scaffold(
      appBar: commonHeader,
      body: RefreshIndicator(
        onRefresh: _loadInitialData,
        backgroundColor: theme.cardTheme.color,
        color: theme.colorScheme.primary,
        child: SingleChildScrollView(
          child: Consumer<UserProfileProvider>(
            builder: (context, profileProviderConsumer, child) {
              if (profileProviderConsumer.isLoadingProfile && profileProviderConsumer.userProfile == null && !profileProviderConsumer.errorOccurredLoadingProfilePublic) {
                return const Center(heightFactor: 6, child: CircularProgressIndicator());
              }
              if (profileProviderConsumer.errorOccurredLoadingProfilePublic && profileProviderConsumer.userProfile == null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 50),
                        const SizedBox(height: 10),
                        Text("Không thể tải thông tin người dùng.", style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
                        const SizedBox(height: 5),
                        Text(profileProviderConsumer.error ?? "Vui lòng thử lại sau.", style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: const Text("Thử lại"),
                          onPressed: _loadInitialData,
                        )
                      ],
                    ),
                  ),
                );
              }

              return Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const UserProfileInfoSection(),
                      const SizedBox(height: 32),
                      _buildAddressManagementSection(theme, profileProviderConsumer),
                      const SizedBox(height: 32),
                      _buildOrderAndLoyaltySection(theme, profileProviderConsumer),
                      const SizedBox(height: 32),
                      _buildPasswordFormSection(theme),
                      const SizedBox(height: 40),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Đăng xuất'),
                        onPressed: () async {
                          await authProvider.logout();
                          Provider.of<CartProvider>(context, listen: false).clearLocalCartOnError();
                          _profileProvider.clearAllUserDataAndNotify();
                          if (mounted) Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.errorContainer.withAlpha(178),
                            foregroundColor: theme.colorScheme.onErrorContainer,
                            minimumSize: const Size(double.infinity, 48)
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}