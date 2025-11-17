// final_project/lib/features/auth/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/register_screen.dart';
import 'package:final_project/features/admin/screens/admin_layout_screen.dart';
import 'package:final_project/widgets/common_app_header.dart'; // ĐÃ IMPORT kPastelGradient
import 'package:final_project/features/cart/screens/cart_screen.dart';

// ================== THÊM IMPORT NÀY ==================
import 'package:final_project/widgets/blurred_container.dart';
// ===================================================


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

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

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

  void _loginUser(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (mounted) {
        if (success && authProvider.currentUser != null) {
          final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
          final cartProvider = Provider.of<CartProvider>(context, listen: false);
          await profileProvider.loadUserProfile(authProvider.currentUser!.$id);
          if (!profileProvider.errorOccurredLoadingProfilePublic && profileProvider.userProfile != null) {
            await profileProvider.loadAddresses(authProvider.currentUser!.$id);
          }
          await cartProvider.loadCart(authProvider.currentUser!.$id);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login successful!'), backgroundColor: Colors.green),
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
                content: Text('Login error: ${authProvider.error}'),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (!success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Login failed. Please try again.'),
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
            'Log in',
            textAlign: TextAlign.center,
            // ================== THAY ĐỔI FONT ==================
            style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: 'Sixtyfour',
                fontSize: 26,
                fontWeight: FontWeight.bold
            ),
            // ===================================================
          ),
          const SizedBox(height: 30),
          TextFormField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'Enter your email',
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) {
              if (authProvider.error != null) {
                authProvider.clearError();
              }
            },
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Please enter your email';
              if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                return 'Invalid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline),
            ),
            obscureText: true,
            onChanged: (value) {
              if (authProvider.error != null) {
                authProvider.clearError();
              }
            },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Please enter your password';
              if (value.length < 8) return 'Password must be at least 8 characters';
              return null;
            },
          ),
          const SizedBox(height: 15),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPasswordDialogInLogin,
              child: const Text('Forgot password?'),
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

          // ========================================================
          // THAY ĐỔI: Nút bấm với Gradient VÀ Loading Indicator
          // ========================================================
          ElevatedButton(
            onPressed: authProvider.isLoading ? null : () => _loginUser(context),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                minimumSize: const Size(double.infinity, 48) // Giữ nguyên Size
            ),
            child: Ink(
              decoration: BoxDecoration(
                // ================== THAY ĐỔI GRADIENT ==================
                gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                // ===================================================
                borderRadius: BorderRadius.circular(50),
              ),
              child: Container(
                constraints: BoxConstraints(minHeight: 48.0), // Khớp với minimumSize
                alignment: Alignment.center,
                child: authProvider.isLoading // THÊM LOGIC LOADING
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  // ================== THAY ĐỔI MÀU LOADING ==================
                  child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5),
                  // ======================================================
                )
                    : const Text( // Giữ nguyên Text
                  'Đăng nhập',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Caudex',
                      fontSize: 14,
                      // ================== THAY ĐỔI MÀU CHỮ ==================
                      color: Colors.black // ĐỔI SANG ĐEN
                    // ====================================================
                  ),
                ),
              ),
            ),
          ),
          // ================== KẾT THÚC THAY ĐỔI ==================

          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Don't have an account?", style: theme.textTheme.bodyMedium),
              TextButton(
                onPressed: _navigateToRegister,
                child: Text('Register now', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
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
      // ================== THAY ĐỔI NỀN ==================
      backgroundColor: Colors.transparent,
      // ==================================================
      appBar: FixedHeaderPart(
        mainAppBarContentHeight: _mainAppBarContentHeight,
        headerPaddingHorizontal: _headerPaddingHorizontal,
        headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
        searchBarHeight: _searchBarHeight,
        onSwitchToLandingMode: _navigateToHome,
        onSearchSubmitted: _handleSearchSubmitted,
        onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
        selectedCategoryId: null,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: BoxConstraints(maxWidth: maxFormWidth),
            padding: EdgeInsets.symmetric(
                horizontal: isDesktopOrTablet ? 40.0 : 20.0,
                vertical: 30.0
            ),
            // ========================================================
            // THAY ĐỔI: Dùng BlurredContainer thay cho Card
            // ========================================================
            child: BlurredContainer(
              borderRadius: BorderRadius.circular(16.0), // Giữ nguyên bo góc
              padding: EdgeInsets.all(isDesktopOrTablet ? 32.0 : 24.0), // Giữ nguyên padding
              child: _buildLoginForm(theme, authProvider),
            ),
            // ================== KẾT THÚC THAY ĐỔI ==================
          ),
        ),
      ),
    );
  }
}