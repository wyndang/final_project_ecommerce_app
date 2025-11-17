import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; // For NumberFormat

// Providers
import 'package:final_project/providers/auth_provider.dart';
// import 'package:final_project/providers/cart_provider.dart'; // XÓA
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/providers/order_provider.dart';
// THÊM: Import provider mới
import 'package:final_project/providers/booking_provider.dart';
import 'package:final_project/providers/tour_provider.dart';

// Models
// import 'package:final_project/models/appwrite_address.dart'; // XÓA

// Widgets
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/profiles/widgets/user_profile_info_section.dart';
// import 'package:final_project/widgets/current_order_status_tracker.dart'; // XÓA (đã chuyển sang order_history)

// Screens
// import 'package:final_project/features/cart/screens/cart_screen.dart'; // XÓA
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
// import 'package:final_project/features/profiles/screens/address_list_screen.dart'; // XÓA
import 'package:final_project/features/orders/screens/order_history_screen.dart';

enum SecuritySectionState {
  idle,
  changingPassword,
  recoveringPassword,
}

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
  final _forgotPasswordEmailController = TextEditingController();

  SecuritySectionState _securityState = SecuritySectionState.idle;

  late UserProfileProvider _profileProvider;

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;


  @override
  void initState() {
    super.initState();
    _profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    _loadInitialData();

    // SỬA: Tải cả Order và Booking
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isLoggedIn) {
        Provider.of<OrderProvider>(context, listen: false).fetchUserOrders(refresh: true);
        Provider.of<BookingProvider>(context, listen: false).fetchUserBookings(refresh: true);
      }
    });
  }

  Future<void> _loadInitialData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
      // SỬA: Không cần tải địa chỉ
      await _profileProvider.loadUserProfile(authProvider.currentUser!.$id);

      // SỬA: Tải cả hai
      await Provider.of<OrderProvider>(context, listen: false).fetchUserOrders(refresh: true);
      await Provider.of<BookingProvider>(context, listen: false).fetchUserBookings(refresh: true);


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
    _forgotPasswordEmailController.dispose();
    super.dispose();
  }

  void _handleChangePassword() async {
    if (!_formKeyPassword.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final success = await _profileProvider.changePassword(
      _oldPasswordController.text,
      _newPasswordController.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Password changed successfully!' : 'Failed to change password: ${_profileProvider.error ?? "Unknown error"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        _formKeyPassword.currentState?.reset();
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmNewPasswordController.clear();
        setState(() {
          _securityState = SecuritySectionState.idle;
        });
      }
    }
  }

  void _handleForgotPassword() async {
    if (_forgotPasswordEmailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email.'), backgroundColor: Colors.orange),
      );
      return;
    }
    FocusScope.of(context).unfocus();

    await _profileProvider.requestPasswordRecovery(_forgotPasswordEmailController.text.trim());

    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(_profileProvider.error == null
                ? 'Request sent. Please check your email: ${_forgotPasswordEmailController.text.trim()}'
                : 'Failed to send request: ${_profileProvider.error}'),
            backgroundColor: _profileProvider.error == null ? Colors.green : Theme.of(context).colorScheme.error
        )
    );

    if (_profileProvider.error == null) {
      setState(() {
        _securityState = SecuritySectionState.idle;
      });
    }
  }

  // XÓA BỎ: Toàn bộ hàm `_buildAddressManagementSection` đã bị xóa.

  Widget _buildPasswordFormSection(ThemeData theme) {
    if (_securityState == SecuritySectionState.idle) {
      final buttonStyle = OutlinedButton.styleFrom(
        foregroundColor: theme.colorScheme.onSurface,
        backgroundColor: theme.cardTheme.color,
        side: BorderSide(color: theme.dividerColor, width: 1),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );
      return Row(
        key: const ValueKey('idle'),
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.key_rounded, size: 18),
              label: const Text('Change Password'),
              style: buttonStyle,
              onPressed: () {
                setState(() { _securityState = SecuritySectionState.changingPassword; });
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Forgot Password?'),
              style: buttonStyle,
              onPressed: () {
                setState(() {
                  _securityState = SecuritySectionState.recoveringPassword;
                  _forgotPasswordEmailController.text = Provider.of<AuthProvider>(context, listen: false).currentUser?.email ?? '';
                });
              },
            ),
          ),
        ],
      );
    }
    if (_securityState == SecuritySectionState.changingPassword) {
      return Form(
        key: _formKeyPassword,
        child: Column(
          key: const ValueKey('changingPassword'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _oldPasswordController,
              decoration: const InputDecoration(labelText: 'Old Password', prefixIcon: Icon(Icons.vpn_key, size: 20)),
              obscureText: true,
              validator: (value) => (value == null || value.isEmpty) ? 'Please enter your old password' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _newPasswordController,
              decoration: const InputDecoration(labelText: 'New Password', prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Please enter a new password!';
                if (value.length < 8) return 'New password must be at least 8 characters long!';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmNewPasswordController,
              decoration: const InputDecoration(labelText: 'Confirm New Password', prefixIcon: Icon(Icons.lock_reset_rounded, size: 20)),
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Please confirm your new password';
                if (value != _newPasswordController.text) return 'The confirmation password does not match';
                return null;
              },
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () { setState(() { _securityState = SecuritySectionState.idle; }); }, child: const Text('Cancel')),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: _profileProvider.isLoadingProfile
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Confirm'),
                  onPressed: _profileProvider.isLoadingProfile ? null : _handleChangePassword,
                )
              ],
            )
          ],
        ),
      );
    }
    if (_securityState == SecuritySectionState.recoveringPassword) {
      return Column(
        key: const ValueKey('recoveringPassword'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Enter your account email to receive password reset instructions.", style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          TextFormField(
            controller: _forgotPasswordEmailController,
            decoration: const InputDecoration(labelText: 'Registered Email', prefixIcon: Icon(Icons.email_outlined, size: 20)),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => (value == null || value.trim().isEmpty) ? 'Please enter your email' : null,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: () { setState(() { _securityState = SecuritySectionState.idle; }); }, child: const Text('Cancel')),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: _profileProvider.isLoadingProfile
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.outgoing_mail, size: 18),
                label: const Text('Send Request'),
                onPressed: _profileProvider.isLoadingProfile ? null : _handleForgotPassword,
              )
            ],
          )
        ],
      );
    }
    return const SizedBox.shrink();
  }

  void _navigateToCategory(BuildContext context, String categoryId, String categoryName) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      LandingScreen.routeName,
          (route) => false,
      arguments: {
        'initialCategoryId': categoryId,
        'initialCategoryName': categoryName,
      },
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
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      onSearchSubmitted: (query) {
        Navigator.pushNamedAndRemoveUntil(context, LandingScreen.routeName, (route) => false, arguments: {'initialSearchQuery': query});
      },
      // SỬA: Cung cấp TourProvider
      tourProvider: Provider.of<TourProvider>(context, listen: false),
    );

    return Scaffold(
      appBar: commonHeader,
      backgroundColor: Colors.transparent, // Sửa: Nền trong suốt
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
                        Text("Could not load user information.", style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
                        const SizedBox(height: 5),
                        Text(profileProviderConsumer.error ?? "Please try again later.", style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.refresh),
                          label: const Text("Retry"),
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
                      const SizedBox(height: 24),

                      // XÓA BỎ: Order Status Tracker

                      // XÓA BỎ: Address Management Section

                      // SỬA: Đổi tên và gom nhóm
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hoạt động', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)), // Đổi tên
                          const SizedBox(height: 12),
                          Card(
                            elevation: 1.5,
                            margin: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              children: [
                                ListTile(
                                  leading: Icon(Icons.receipt_long_outlined, color: theme.colorScheme.secondary, size: 26),
                                  title: Text('Lịch sử Đặt chỗ', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5)), // Đổi tên
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: () {
                                    Navigator.of(context).pushNamed(OrderHistoryScreen.routeName);
                                  },
                                ),
                                Divider(height: 1, indent: 16, endIndent: 16, color: theme.dividerColor.withOpacity(0.3)),
                                ListTile(
                                  leading: Icon(Icons.star_outline_rounded, color: Colors.amber.shade600, size: 28),
                                  title: Text('Điểm thưởng', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5)), // Đổi tên
                                  trailing: Text(
                                    '${NumberFormat('#,##0').format(profileProviderConsumer.userProfile?.loyaltyPoints ?? 0)} điểm', // Đổi
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.amber.shade700, fontSize: 14.5),
                                  ),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Bạn đang có ${profileProviderConsumer.userProfile?.loyaltyPoints ?? 0} điểm thưởng.')), // Đổi
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Security Section (Giữ nguyên)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bảo mật Tài khoản', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (Widget child, Animation<double> animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SizeTransition(sizeFactor: animation, axis: Axis.vertical, child: child),
                              );
                            },
                            child: _buildPasswordFormSection(theme),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Đăng xuất'),
                        onPressed: () async {
                          await authProvider.logout();
                          // XÓA: Không cần clear Cart
                          // Provider.of<CartProvider>(context, listen: false).clearLocalCartOnError();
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