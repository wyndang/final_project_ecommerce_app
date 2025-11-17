// final_project/lib/features/auth/screens/reset_password_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/providers/auth_provider.dart'; // To clear errors if any
import 'package:final_project/widgets/common_app_header.dart'; // IMPORT ĐỂ LẤY kPastelGradient

// ================== THÊM IMPORT NÀY ==================
import 'package:final_project/widgets/blurred_container.dart';
// ===================================================

class ResetPasswordScreen extends StatefulWidget {
  static const routeName = '/reset-password-handler'; // Route usually called from deep link
  final String userId;
  final String secret;

  const ResetPasswordScreen({super.key, required this.userId, required this.secret});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submitResetPassword() async {
    setState(() { _error = null; });
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() { _isLoading = true; });
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      await appwriteService.confirmPasswordRecovery(
        userId: widget.userId,
        secret: widget.secret,
        newPassword: _newPasswordController.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password has been successfully reset! Please log in.'),
            backgroundColor: Colors.green,
          ),
        );
        authProvider.logout(); // Log out current user (if any) before navigating to login
        Navigator.of(context).pushNamedAndRemoveUntil(LoginScreen.routeName, (route) => false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst("Exception: ", "");
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password reset error: $_error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // ================== THAY ĐỔI NỀN ==================
      backgroundColor: Colors.transparent,
      // ==================================================
      appBar: AppBar(
        title: Text('Reset Password', style: theme.appBarTheme.titleTextStyle),
        // ================== THAY ĐỔI APPBAR ==================
        backgroundColor: Colors.transparent, // Or your app bar color
        elevation: 0,
        // ===================================================
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          // ========================================================
          // THAY ĐỔI: Dùng BlurredContainer thay cho ConstrainedBox
          // ========================================================
          child: BlurredContainer(
            borderRadius: BorderRadius.circular(16.0),
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create New Password',
                      textAlign: TextAlign.center,
                      // ================== THAY ĐỔI FONT ==================
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontFamily: 'Sixtyfour', // THAY ĐỔI
                          fontSize: 22
                      ),
                      // ===================================================
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _newPasswordController,
                      decoration: const InputDecoration(
                        labelText: 'New Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please enter a new password';
                        if (value.length < 8) return 'Password must be at least 8 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPasswordController,
                      decoration: const InputDecoration(
                        labelText: 'Confirm New Password',
                        prefixIcon: Icon(Icons.lock),
                      ),
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please confirm the password';
                        if (value != _newPasswordController.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                      ),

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
                        minimumSize: const Size(double.infinity, 48), // Giữ nguyên Size
                      ),
                      onPressed: _isLoading ? null : _submitResetPassword,
                      child: Ink(
                        decoration: BoxDecoration(
                          // ================== THAY ĐỔI GRADIENT ==================
                          gradient: kPastelGradient, // SỬ DỤNG GRADIENT HỒNG/XANH
                          // ===================================================
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48.0), // Khớp với minimumSize
                          alignment: Alignment.center,
                          child: _isLoading
                              ? const SizedBox(
                              width: 24,
                              height: 24,
                              // ================== THAY ĐỔI MÀU LOADING ==================
                              child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5)
                            // ======================================================
                          )
                              : const Text(
                            'Reset Password',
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
                  ],
                ),
              ),
            ),
          ),
          // ================== KẾT THÚC THAY ĐỔI ==================
        ),
      ),
    );
  }
}