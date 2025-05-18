// final_project/lib/features/auth/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/register_screen.dart';
import 'package:final_project/features/admin/screens/admin_layout_screen.dart';
// IMPORT THE NEW HEADER WIDGET
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = '/login';
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Header dimensions
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90; // Height for FixedHeaderPart content

  late UserProfileProvider _userProfileProviderForDialogs;

  @override
  void initState() {
    super.initState();
    _userProfileProviderForDialogs = Provider.of<UserProfileProvider>(context, listen: false);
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
    _passwordController.dispose();
    super.dispose();
  }

  void _loginUser(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      // Không cần lấy cartProvider và profileProvider ở đây nữa vì AuthProvider sẽ xử lý load sau login

      final success = await authProvider.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (mounted) {
        if (success && authProvider.currentUser != null) { // Đảm bảo currentUser không null
          // Tải dữ liệu user (profile, cart) sau khi đăng nhập thành công
          // AuthProvider đã gọi _checkAdminStatus bên trong login()
          // Các provider khác nên lắng nghe sự thay đổi của AuthProvider để tự load dữ liệu
          // Ví dụ: UserProfileProvider và CartProvider có thể có listener cho AuthProvider
          // Hoặc bạn có thể trigger load ở đây:
          final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
          final cartProvider = Provider.of<CartProvider>(context, listen: false);
          await profileProvider.loadUserProfile(authProvider.currentUser!.$id); // Load profile
          if (!profileProvider.errorOccurredLoadingProfilePublic && profileProvider.userProfile != null) {
            await profileProvider.loadAddresses(authProvider.currentUser!.$id); // Load addresses
          }
          await cartProvider.loadCart(authProvider.currentUser!.$id); // Load cart

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đăng nhập thành công!'), backgroundColor: Colors.green),
          );

          if (authProvider.isAdmin) {
            Navigator.of(context).pushNamedAndRemoveUntil(AdminLayoutScreen.routeName, (route) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
          }
        } else {
          if (authProvider.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Lỗi đăng nhập: ${authProvider.error}'),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (!success) { // Trường hợp login thất bại mà không có lỗi cụ thể từ provider
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Đăng nhập thất bại. Vui lòng thử lại.'),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        }
      }
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
  }

  void _navigateToRegister() {
    Navigator.of(context).pushReplacementNamed(RegisterScreen.routeName);
  }

  void _handleSearchSubmitted(String query) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      LandingScreen.routeName,
          (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }

  void _showForgotPasswordDialogInLogin() {
    final authP = Provider.of<AuthProvider>(context, listen: false);
    _userProfileProviderForDialogs.showForgotPasswordDialog(context, authP.currentUser?.email);
  }


  Widget _buildLoginForm(ThemeData theme, AuthProvider authProvider) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Đăng nhập',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 30),
          TextFormField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'Nhập email của bạn',
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) {
              if (authProvider.error != null) {
                authProvider.clearError();
              }
            },
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Vui lòng nhập email';
              if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                return 'Email không hợp lệ';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Mật khẩu',
              hintText: 'Nhập mật khẩu của bạn',
              prefixIcon: const Icon(Icons.lock_outline),
            ),
            obscureText: true,
            onChanged: (value) {
              if (authProvider.error != null) {
                authProvider.clearError();
              }
            },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
              if (value.length < 8) return 'Mật khẩu phải có ít nhất 8 ký tự';
              return null;
            },
          ),
          const SizedBox(height: 15),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPasswordDialogInLogin,
              child: const Text('Quên mật khẩu?'),
            ),
          ),
          const SizedBox(height: 25),
          if (authProvider.error != null && !authProvider.isLoading)
            Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Text(
                authProvider.error!,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ElevatedButton(
            style: theme.elevatedButtonTheme.style?.copyWith(
              minimumSize: MaterialStateProperty.all(const Size(double.infinity, 50)),
            ),
            onPressed: authProvider.isLoading ? null : () => _loginUser(context),
            child: authProvider.isLoading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('Đăng nhập'),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Chưa có tài khoản?", style: theme.textTheme.bodyMedium),
              TextButton(
                onPressed: _navigateToRegister,
                child: Text('Đăng ký ngay', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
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
    double maxFormWidth = isDesktopOrTablet ? 450 : screenWidth * 0.9;

    return Scaffold(
      // Use FixedHeaderPart for the appBar
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: _mainAppBarContentHeight,
        headerPaddingHorizontal: _headerPaddingHorizontal,
        headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
        searchBarHeight: _searchBarHeight,
        onSwitchToLandingMode: _navigateToHome,
        onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
        onSearchSubmitted: _handleSearchSubmitted,
      ),
      body: Center( // Center the form content
        child: SingleChildScrollView( // Allow scrolling if form is too long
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
                child: _buildLoginForm(theme, authProvider),
              ),
            ),
          ),
        ),
      ),
    );
  }
}