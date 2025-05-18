// final_project/lib/features/auth/screens/register_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:appwrite/enums.dart'; // Đảm bảo import này

import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/main.dart' as main_app;

import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'dart:developer' as developer;


class RegisterScreen extends StatefulWidget {
  static const String routeName = '/register';
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isLoggedIn) {
        Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
      }
      authProvider.clearError();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _fullNameController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _registerUser(BuildContext context) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    bool registrationSuccess = await authProvider.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _fullNameController.text.trim(),
    );

    if (mounted && registrationSuccess && authProvider.currentUser != null) {
      final newUserId = authProvider.currentUser!.$id;
      final userEmail = _emailController.text.trim();

      try {
        // Sửa lỗi: Gọi đúng tên hàm
        await appwriteService.createUserProfile(
          userId: newUserId,
          fullName: _fullNameController.text.trim(),
          address: _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : null,
        );
        developer.log("User Profile created for $newUserId", name: "RegisterScreen");

        try {
          developer.log("Calling Function to migrate guest orders for user $newUserId, email $userEmail", name: "RegisterScreen");
          await main_app.functions.createExecution(
            functionId: main_app.YOUR_MIGRATE_GUEST_ORDERS_FUNCTION_ID,
            body: jsonEncode({'newUserId': newUserId, 'userEmail': userEmail}),
            method: ExecutionMethod.pOST, // Sử dụng enum từ Appwrite
          );
          developer.log("Migrate guest orders function called successfully.", name: "RegisterScreen");
        } catch (funcError) {
          developer.log("Error calling migrate guest orders function: $funcError", name: "RegisterScreen.Error");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Lưu ý: Lỗi khi đồng bộ đơn hàng cũ của bạn.'), backgroundColor: Colors.orange),
            );
          }
        }

        await profileProvider.loadUserProfile(newUserId); // Tải profile sau khi tạo
        // Provider.of<CartProvider>(context, listen: false).loadCart(newUserId); // Có thể load lại giỏ hàng

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đăng ký thành công!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);

      } catch (profileOrFunctionError) {
        developer.log("Error during post-registration (profile/function): $profileOrFunctionError", name: "RegisterScreen.Error");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đăng ký tài khoản thành công, nhưng có lỗi khi hoàn tất thiết lập hồ sơ.'), backgroundColor: Colors.orange),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
        }
      }
    } else if (mounted && authProvider.error != null) {
      bool emailExistsError = (authProvider.error!.toLowerCase().contains('user with the same email already exists') ||
          authProvider.error!.toLowerCase().contains('a user with the same email already exists') ||
          authProvider.error!.toLowerCase().contains('email có thể đã tồn tại'));

      if (emailExistsError) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Email đã được sử dụng'),
            content: const Text(
                'Địa chỉ email này đã được liên kết với một tài khoản. '
                    'Bạn có muốn đăng nhập hoặc khôi phục mật khẩu không?'),
            actions: <Widget>[
              TextButton(
                child: const Text('Đăng nhập'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
                },
              ),
              TextButton(
                child: const Text('Quên mật khẩu?'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  final userProfileProviderForDialog = Provider.of<UserProfileProvider>(context, listen: false);
                  userProfileProviderForDialog.showForgotPasswordDialog(context, _emailController.text.trim());
                },
              ),
              TextButton(
                child: const Text('OK'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi đăng ký: ${authProvider.error}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }
  void _navigateToHome() {
    Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
  }

  void _navigateToLogin() {
    Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
  }

  void _handleSearchSubmitted(String query) {
    Navigator.pushNamedAndRemoveUntil(
      context, LandingScreen.routeName, (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }

  Widget _buildRegisterForm(ThemeData theme, AuthProvider authProvider) {
    const double fieldVerticalSpacing = 18.0;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Đăng ký tài khoản', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 25),
          TextFormField(
            controller: _fullNameController,
            decoration: const InputDecoration(labelText: 'Họ và Tên *', prefixIcon: Icon(Icons.person_outline)),
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập họ và tên' : null,
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email *', prefixIcon: Icon(Icons.email_outlined)),
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Vui lòng nhập email';
              if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                return 'Email không hợp lệ';
              }
              return null;
            },
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _addressController,
            decoration: const InputDecoration(labelText: 'Địa chỉ (Tùy chọn)', prefixIcon: Icon(Icons.home_outlined)),
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _passwordController,
            decoration: const InputDecoration(labelText: 'Mật khẩu *', prefixIcon: Icon(Icons.lock_outline)),
            obscureText: true,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
              if (value.length < 8) return 'Mật khẩu phải có ít nhất 8 ký tự';
              return null;
            },
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _confirmPasswordController,
            decoration: const InputDecoration(labelText: 'Xác nhận Mật khẩu *', prefixIcon: Icon(Icons.lock_reset_outlined)),
            obscureText: true,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng xác nhận mật khẩu';
              if (value != _passwordController.text) return 'Mật khẩu không khớp';
              return null;
            },
          ),
          const SizedBox(height: 10),
          Consumer<AuthProvider>(
            builder: (context, auth, child) {
              if (auth.error != null && !auth.isLoading && !(auth.error!.toLowerCase().contains('user with the same email already exists') || auth.error!.toLowerCase().contains('a user with the same email already exists') || auth.error!.toLowerCase().contains('email có thể đã tồn tại')) ) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0, top: 5.0),
                  child: Text(
                    auth.error!,
                    style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            style: theme.elevatedButtonTheme.style?.copyWith(
              minimumSize: MaterialStateProperty.all(const Size(double.infinity, 50)),
            ),
            onPressed: authProvider.isLoading ? null : () => _registerUser(context),
            child: authProvider.isLoading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('Đăng ký'),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Đã có tài khoản?", style: theme.textTheme.bodyMedium),
              TextButton(
                onPressed: _navigateToLogin,
                child: Text('Đăng nhập', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktopOrTablet = screenWidth > 720;
    double maxFormWidth = isDesktopOrTablet ? 480 : screenWidth * 0.9;

    return Scaffold(
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: _mainAppBarContentHeight,
        headerPaddingHorizontal: _headerPaddingHorizontal,
        headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
        searchBarHeight: _searchBarHeight,
        onSwitchToLandingMode: _navigateToHome,
        onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
        onSearchSubmitted: _handleSearchSubmitted,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: BoxConstraints(maxWidth: maxFormWidth),
            padding: EdgeInsets.symmetric(
                horizontal: isDesktopOrTablet ? 40.0 : 20.0,
                vertical: 30.0
            ),
            child: Card(
              elevation: isDesktopOrTablet ? 8.0 : 4.0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
              color: theme.cardTheme.color?.withOpacity(0.95),
              child: Padding(
                padding: EdgeInsets.all(isDesktopOrTablet ? 32.0 : 24.0),
                child: _buildRegisterForm(theme, authProvider),
              ),
            ),
          ),
        ),
      ),
    );
  }
}