// final_project/lib/features/checkout/screens/order_success_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
// *** ĐÃ XÓA: import 'package:final_project/models/appwrite_order.dart'; ***
// *** ĐÃ XÓA: import 'package:final_project/models/appwrite_order_item.dart'; ***
import 'package:intl/intl.dart';
import 'package:final_project/providers/auth_provider.dart';
// *** ĐÃ XÓA: import 'package:final_project/features/orders/screens/order_detail_screen_user.dart'; ***
import 'package:final_project/features/orders/screens/order_history_screen.dart';
// THÊM/GIỮ: IMPORT NÀY
import 'package:final_project/models/appwrite_booking.dart';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key});
  static const routeName = '/order-success';

  final double _maxContentWidth = 700.0;

  Widget _buildDetailRow(String label, String value, ThemeData theme, {bool isEmphasized = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              flex: 2,
              child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8))
              )
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isEmphasized
                  ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)
                  : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
              maxLines: maxLines,
              overflow: maxLines > 1 ? TextOverflow.ellipsis : TextOverflow.clip,
            ),
          ),
        ],
      ),
    );
  }

  // *** ĐÃ XÓA: Phương thức _buildOrderItemTile (không cần cho Booking) ***

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    // --- SỬA LOGIC: CHỈ LẤY THÔNG TIN BOOKING ---
    final bool isBooking = args?['isBooking'] as bool? ?? true; // Luôn mặc định là Booking
    final AppwriteBooking? newBooking = args?['newBooking'] as AppwriteBooking?;
    // *** ĐÃ XÓA: final AppwriteOrder? placedOrder = args?['placedOrder'] as AppwriteOrder?; ***
    // --- KẾT THÚC SỬA ---

    final bool isNewUserCreated = args?['isNewUserCreated'] ?? false;
    final String? customerEmail = args?['customerEmail'];
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final NumberFormat currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

    // SỬA: Cập nhật điều kiện lỗi chỉ dựa trên newBooking
    if (!isBooking || newBooking == null) {
      return Scaffold(
        // SỬA TIÊU ĐỀ
        appBar: AppBar(title: Text('Booking Error', style: theme.appBarTheme.titleTextStyle), automaticallyImplyLeading: false),
        body: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // SỬA: Thông báo lỗi chung
                const Text('Không thể hiển thị chi tiết. Dữ liệu đặt tour không hợp lệ.', textAlign: TextAlign.center,),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
                  child: const Text('Quay lại Trang chủ'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Status Display (Chỉ dùng Booking status)
    String bookingStatusDisplay = newBooking.status.toUpperCase();


    return Scaffold(
      appBar: AppBar(
        // SỬA: Đổi tiêu đề
        title: Text('Đặt tour Thành công!', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        // SỬA: Dùng Icon cho Booking
                        Icon(
                            Icons.explore_outlined,
                            color: Colors.green.shade400,
                            size: 70
                        ),
                        const SizedBox(height: 16),
                        Text(
                          // SỬA: Đổi Text
                          'Cảm ơn bạn đã đặt tour!',
                          style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        // SỬA: Hiển thị nội dung chỉ cho luồng Booking
                        Text(
                          'Một email xác nhận đã được gửi đến $customerEmail.\n'
                              'Mã đặt tour: ${newBooking.id.substring(0, 8).toUpperCase()}\n'
                              'Tổng số tiền: ${currencyFormatter.format(newBooking.totalAmount)}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // --- CHI TIẾT BOOKING (Thay thế Order Details, Shipping, Products, Summary) ---
                Text('Chi tiết Đặt tour', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow('Mã Booking:', newBooking.id.substring(0, 8).toUpperCase(), theme),
                        _buildDetailRow('Ngày Đặt:', DateFormat('dd/MM/yyyy HH:mm').format(newBooking.createdAt), theme),
                        _buildDetailRow('Tour:', newBooking.tourName, theme),
                        _buildDetailRow('Ngày Khởi hành:', newBooking.bookingDate, theme),
                        _buildDetailRow('Số lượng:', newBooking.numberOfPeople.toString(), theme),
                        _buildDetailRow('Trạng thái:', bookingStatusDisplay, theme),
                        const Divider(height: 20, thickness: 0.5),
                        _buildDetailRow('Tổng cộng:', currencyFormatter.format(newBooking.totalAmount), theme, isEmphasized: true),
                      ],
                    ),
                  ),
                ),
                // *** ĐÃ XÓA: Phần Shipping Information, Ordered Products, Payment Summary (Order) ***

                if (isNewUserCreated && customerEmail != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: theme.dividerColor.withOpacity(0.3))
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Icon(Icons.mark_email_read_outlined, size: 30, color: theme.colorScheme.primary),
                          const SizedBox(height: 8),
                          Text(
                            'An account has been created for you!',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            // SỬA TEXT
                            'Please check your email at $customerEmail to set up a password and manage your bookings in the future.',
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5, height: 1.4),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: const Text('Continue Shopping'),
                  onPressed: () {
                    Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
                  },
                  style: theme.elevatedButtonTheme.style?.copyWith(
                      minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48)),
                      padding: MaterialStateProperty.all(const EdgeInsets.symmetric(horizontal: 24, vertical: 12))
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  // SỬA: Đổi Icon và Label
                  icon: const Icon(Icons.explore_outlined, size: 18),
                  label: const Text('View Booking History'), // SỬA LABEL
                  onPressed: () {
                    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
                      // Điều hướng đến trang lịch sử chung (OrderHistoryScreen)
                      Navigator.of(context).pushNamed(
                        OrderHistoryScreen.routeName,
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Vui lòng đăng nhập để xem chi tiết.')),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    foregroundColor: theme.colorScheme.secondary,
                    side: BorderSide(color: theme.colorScheme.secondary.withOpacity(0.5)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}