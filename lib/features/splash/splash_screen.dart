// lib/features/splash/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:final_project/features/home/screens/landing_screen.dart'; // For navigation
import 'dart:async'; // For Timer
import 'dart:developer' as developer; // For logging, if needed


// Đảm bảo class tên là SplashScreen và có constructor đúng
class SplashScreen extends StatefulWidget {
  static const String routeName = '/splash'; // Định nghĩa routeName ở đây
  const SplashScreen({super.key}); // Constructor cho SplashScreen

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    developer.log("SplashScreen initState called", name: "SplashScreen");
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        developer.log("Navigating from SplashScreen to LandingScreen", name: "SplashScreen");
        Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    developer.log("SplashScreen build called", name: "SplashScreen");
    // UI của bạn sẽ được giữ nguyên ở đây
    // Ví dụ UI cơ bản:
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // Ví dụ: Logo của bạn
            Image.asset(
              'assets/images/logo_app.png', // Đảm bảo đường dẫn này đúng và có trong pubspec.yaml
              width: 150,
              errorBuilder: (context, error, stackTrace) {
                developer.log("Error loading logo in SplashScreen: $error", name: "SplashScreen.Error");
                // Fallback widget if image fails to load
                return const Icon(Icons.storefront, size: 100, color: Colors.grey);
              },
            ),
            const SizedBox(height: 20),
            // Ví dụ: Tên ứng dụng
            Text(
              "Chits Tech Store",
              style: TextStyle(
                fontFamily: 'Yellowtail', // Đảm bảo font này có trong pubspec.yaml
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 30),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.secondary),
            ),
          ],
        ),
      ),
    );
  }
}