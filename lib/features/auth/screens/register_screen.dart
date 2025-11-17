// final_project/lib/features/auth/screens/register_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:appwrite/enums.dart';

import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/main.dart' as main_app;

import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/common_app_header.dart'; // ĐÃ IMPORT kPastelGradient
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'dart:developer' as developer;

// ================== THÊM IMPORT NÀY ==================
import 'package:final_project/widgets/blurred_container.dart';
// ===================================================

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
            method: ExecutionMethod.pOST,
          );
          developer.log("Migrate guest orders function called successfully.", name: "RegisterScreen");
        } catch (funcError) {
          developer.log("Error calling migrate guest orders function: $funcError", name: "RegisterScreen.Error");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Note: Error syncing your old orders.'), backgroundColor: Colors.orange),
            );
          }
        }

        await profileProvider.loadUserProfile(newUserId);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration successful!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);

      } catch (profileOrFunctionError) {
        developer.log("Error during post-registration (profile/function): $profileOrFunctionError", name: "RegisterScreen.Error");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account registration successful, but there was an error completing profile setup.'), backgroundColor: Colors.orange),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
        }
      }
    } else if (mounted && authProvider.error != null) {
      bool emailExistsError = (authProvider.error!.toLowerCase().contains('user with the same email already exists') ||
          authProvider.error!.toLowerCase().contains('a user with the same email already exists') ||
          authProvider.error!.toLowerCase().contains('email may already exist'));

      if (emailExistsError) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Email Already Used'),
            content: const Text(
                'This email address is already linked to an account. '
                    'Would you like to log in or recover your password?'),
            actions: <Widget>[
              TextButton(
                child: const Text('Log In'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
                },
              ),
              TextButton(
                child: const Text('Forgot Password?'),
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
            content: Text('Registration error: ${authProvider.error}'),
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
          // ================== THAY ĐỔI FONT ==================
          Text(
              'Register an Account',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: 'Sixtyfour', // THAY ĐỔI
                  fontSize: 26,
                  fontWeight: FontWeight.bold
              )
          ),
          // ===================================================
          const SizedBox(height: 25),
          TextFormField(
            controller: _fullNameController,
            decoration: const InputDecoration(labelText: 'Full Name *', prefixIcon: Icon(Icons.person_outline)),
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) => (value == null || value.trim().isEmpty) ? 'Please enter your full name' : null,
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email *', prefixIcon: Icon(Icons.email_outlined)),
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Please enter your email';
              if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                return 'Invalid email';
              }
              return null;
            },
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _addressController,
            decoration: const InputDecoration(labelText: 'Address (Optional)', prefixIcon: Icon(Icons.home_outlined)),
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _passwordController,
            decoration: const InputDecoration(labelText: 'Password *', prefixIcon: Icon(Icons.lock_outline)),
            obscureText: true,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Please enter a password';
              if (value.length < 8) return 'Password must be at least 8 characters';
              return null;
            },
          ),
          const SizedBox(height: fieldVerticalSpacing),
          TextFormField(
            controller: _confirmPasswordController,
            decoration: const InputDecoration(labelText: 'Confirm Password *', prefixIcon: Icon(Icons.lock_reset_outlined)),
            obscureText: true,
            onChanged: (value) { if (authProvider.error != null) authProvider.clearError(); },
            validator: (value) {
              if (value == null || value.isEmpty) return 'Please confirm the password';
              if (value != _passwordController.text) return 'Passwords do not match';
              return null;
            },
          ),
          const SizedBox(height: 10),
          Consumer<AuthProvider>(
            builder: (context, auth, child) {
              if (auth.error != null && !auth.isLoading && !(auth.error!.toLowerCase().contains('user with the same email already exists') || auth.error!.toLowerCase().contains('a user with the same email already exists') || auth.error!.toLowerCase().contains('email may already exist')) ) {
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

          // ========================================================
          // THAY ĐỔI: Nút bấm với Gradient
          // ========================================================
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
              minimumSize: const Size(double.infinity, 50), // Giữ nguyên Size
            ),
            onPressed: authProvider.isLoading ? null : () => _registerUser(context),
            child: Ink(
              decoration: BoxDecoration(
                // ================== THAY ĐỔI GRADIENT ==================
                gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                // ===================================================
                borderRadius: BorderRadius.circular(50),
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: 50.0), // Khớp với minimumSize
                alignment: Alignment.center,
                child: authProvider.isLoading
                    ? const SizedBox(
                    width: 24,
                    height: 24,
                    // ================== THAY ĐỔI MÀU LOADING ==================
                    child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5)
                  // ======================================================
                )
                    : const Text(
                  'Register',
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

          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Already have an account?", style: theme.textTheme.bodyMedium),
              TextButton(
                onPressed: _navigateToLogin,
                child: Text('Log In', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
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
              borderRadius: BorderRadius.circular(16.0),
              padding: EdgeInsets.all(isDesktopOrTablet ? 32.0 : 24.0),
              child: _buildRegisterForm(theme, authProvider),
            ),
            // ================== KẾT THÚC THAY ĐỔI ==================
          ),
        ),
      ),
    );
  }
}