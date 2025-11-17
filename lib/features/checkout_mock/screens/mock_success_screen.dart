// lib/features/checkout_mock/screens/mock_success_screen.dart
import 'package:flutter/material.dart';

class MockSuccessScreen extends StatelessWidget {
  final VoidCallback onBackToHome; // Hàm để quay về trang chủ (landing_screen)

  const MockSuccessScreen({Key? key, required this.onBackToHome}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double horizontalPadding = MediaQuery.of(context).size.width > 600 ? 100.0 : 20.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 50.0),
      alignment: Alignment.center,
      child: Card(
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 80,
              ),
              SizedBox(height: 20),
              Text(
                'Đặt vé thành công!',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                'Cảm ơn bạn đã sử dụng dịch vụ.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 40),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                ),
                onPressed: onBackToHome,
                child: Text('Quay về trang chủ', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}