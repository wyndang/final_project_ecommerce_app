// lib/features/checkout_mock/screens/mock_checkout_screen.dart
import 'package:final_project/providers/mock_booking_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class MockCheckoutScreen extends StatelessWidget {
  final VoidCallback onCheckoutSuccess;
  final VoidCallback onBack;

  const MockCheckoutScreen({
    Key? key,
    required this.onCheckoutSuccess,
    required this.onBack,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double horizontalPadding = MediaQuery.of(context).size.width > 1200
        ? (MediaQuery.of(context).size.width - 1100) / 2
        : (MediaQuery.of(context).size.width > 800 ? 50.0 : 20.0);
    bool isSmallScreen = MediaQuery.of(context).size.width < 800;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nút quay lại (giả lập)
            GestureDetector(
              onTap: onBack,
              child: Row(
                children: [
                  Icon(Icons.arrow_back_ios, size: 16),
                  Text('Quay lại', style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Xác nhận đặt vé',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 30),
            isSmallScreen
                ? Column(
              children: [
                _buildBookingDetails(context),
                SizedBox(height: 30),
                _buildPaymentSummary(context),
              ],
            )
                : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildBookingDetails(context),
                ),
                SizedBox(width: 30),
                Expanded(
                  flex: 2,
                  child: _buildPaymentSummary(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingDetails(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thông tin hành khách',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SizedBox(height: 16),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextFormField(
                  initialValue: 'Nguyen Van A', // Giả lập
                  decoration: InputDecoration(
                    labelText: 'Họ và tên',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 16),
                TextFormField(
                  initialValue: '0901234567', // Giả lập
                  decoration: InputDecoration(
                    labelText: 'Số điện thoại',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 16),
                TextFormField(
                  initialValue: 'nguyenvana@email.com', // Giả lập
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentSummary(BuildContext context) {
    final bookingProvider = Provider.of<MockBookingProvider>(context, listen: false);
    final item = bookingProvider.bookingItem;
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    if (item == null) {
      return Center(child: Text('Không có gì để thanh toán.'));
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tóm tắt đặt vé',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 20),
            ListTile(
              title: Text(item.title, style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(item.subtitle),
              trailing: Text('x ${item.quantity}'),
            ),
            Divider(),
            SizedBox(height: 10),
            _buildPriceRow(
                context, 'Tạm tính', formatter.format(bookingProvider.subtotal)),
            _buildPriceRow(context, 'Giảm giá', formatter.format(0)),
            SizedBox(height: 10),
            Divider(),
            _buildPriceRow(
              context,
              'Tổng cộng',
              formatter.format(bookingProvider.total),
              isTotal: true,
            ),
            SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 20.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () {
                // Giả lập thành công
                bookingProvider.clearBooking();
                onCheckoutSuccess();
              },
              child: Text(
                'Thanh toán',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(BuildContext context, String title, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: isTotal
                ? Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)
                : Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            amount,
            style: isTotal
                ? Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            )
                : Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}