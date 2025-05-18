// final_project/lib/features/checkout/screens/order_success_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Thêm Provider
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:intl/intl.dart';
import 'package:final_project/providers/auth_provider.dart'; // Thêm AuthProvider
import 'package:final_project/features/orders/screens/order_detail_screen_user.dart'; // Thêm OrderDetailScreenUser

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

  Widget _buildOrderItemTile(AppwriteOrderItem item, ThemeData theme) {
    const double imageWidth = 60.0;
    const double imageAspectRatio = 700 / 500;
    const double imageHeight = imageWidth / imageAspectRatio;

    return Card(
        elevation: 0.5,
        color: theme.cardTheme.color?.withOpacity(0.7),
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: imageWidth,
                  height: imageHeight,
                  child: item.productImageUrl != null && item.productImageUrl!.isNotEmpty
                      ? Image.network(item.productImageUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: Colors.grey[700], child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey)))
                      : Container(color: Colors.grey[700], child: const Icon(Icons.image_outlined, color: Colors.grey)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.productName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    if (item.selectedVariant != null && item.selectedVariant!.isNotEmpty)
                      Text("Phiên bản: ${item.selectedVariant}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey[400])),
                    const SizedBox(height: 4),
                    Text(
                        'SL: ${item.quantity} x ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(item.priceAtPurchase)}',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                  NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(item.priceAtPurchase * item.quantity),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 12)
              ),
            ],
          ),
        )
    );
  }


  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final AppwriteOrder? placedOrder = args?['placedOrder'] as AppwriteOrder?;
    final bool isNewUserCreated = args?['isNewUserCreated'] ?? false;
    final String? customerEmail = args?['customerEmail'];
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false); // Get AuthProvider

    if (placedOrder == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Lỗi Đơn Hàng', style: theme.appBarTheme.titleTextStyle), automaticallyImplyLeading: false),
        body: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Không thể hiển thị chi tiết đơn hàng. Dữ liệu không hợp lệ.', textAlign: TextAlign.center,),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
                  child: const Text('Về Trang Chủ'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    String orderStatusDisplay = placedOrder.orderStatus;
    switch(placedOrder.orderStatus.toLowerCase()){
      case 'pending_confirmation': orderStatusDisplay = 'Chờ xác nhận'; break;
      case 'confirmed': orderStatusDisplay = 'Đã xác nhận'; break;
      case 'processing': orderStatusDisplay = 'Đang xử lý'; break;
      case 'shipped': orderStatusDisplay = 'Đang vận chuyển'; break;
      case 'delivered': orderStatusDisplay = 'Đã giao'; break;
      case 'cancelled': orderStatusDisplay = 'Đã hủy'; break;
      case 'pending_payment': orderStatusDisplay = 'Chờ thanh toán'; break;
    }


    return Scaffold(
      appBar: AppBar(
        title: Text('Đặt Hàng Thành Công!', style: theme.appBarTheme.titleTextStyle),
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
                        Icon(Icons.check_circle_outline, color: Colors.green.shade400, size: 70),
                        const SizedBox(height: 16),
                        Text(
                          'Cảm ơn bạn đã đặt hàng!',
                          style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Đơn hàng của bạn (Mã: ${placedOrder.id.substring(0, 8).toUpperCase()}) đã được tiếp nhận và đang được xử lý.',
                          style: theme.textTheme.bodyLarge?.copyWith(fontSize: 13, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Text('Chi Tiết Đơn Hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow('Mã đơn hàng:', placedOrder.id.substring(0, 8).toUpperCase(), theme),
                        _buildDetailRow('Ngày đặt:', DateFormat('dd/MM/yyyy HH:mm').format(placedOrder.createdAt), theme),
                        _buildDetailRow('Trạng thái:', orderStatusDisplay, theme),
                        _buildDetailRow('Thanh toán:', placedOrder.paymentMethod == 'cod' ? 'Khi nhận hàng (COD)' : placedOrder.paymentMethod, theme),
                        if (placedOrder.notes != null && placedOrder.notes!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Ghi chú:", style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8))),
                                const SizedBox(height: 2),
                                Text(placedOrder.notes!, style: theme.textTheme.bodyLarge, maxLines: 3, overflow: TextOverflow.ellipsis,),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text('Thông Tin Giao Hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(placedOrder.recipientName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(placedOrder.phone, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 2),
                        Text(placedOrder.shippingAddressFull, style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text('Sản phẩm đã đặt (${placedOrder.items.length})', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: placedOrder.items.length,
                  itemBuilder: (context, index) {
                    return _buildOrderItemTile(placedOrder.items[index], theme);
                  },
                ),
                const SizedBox(height: 16),

                Text('Tóm Tắt Thanh Toán', style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        _buildDetailRow('Tiền hàng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(placedOrder.itemsTotalAmount), theme),
                        _buildDetailRow('Phí vận chuyển:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(placedOrder.shippingFee), theme),
                        if (placedOrder.taxAmount > 0)
                          _buildDetailRow('Thuế (VAT):', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(placedOrder.taxAmount), theme),
                        if (placedOrder.discountAmount > 0)
                          _buildDetailRow('Giảm giá${placedOrder.discountCode != null && placedOrder.discountCode!.isNotEmpty ? " (${placedOrder.discountCode})" : ""}:', '- ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(placedOrder.discountAmount)}', theme, isEmphasized: true),
                        const Divider(height: 20, thickness: 0.5),
                        _buildDetailRow('Tổng cộng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(placedOrder.finalTotalAmount), theme, isEmphasized: true),
                      ],
                    ),
                  ),
                ),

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
                            'Một tài khoản đã được tạo cho bạn!',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Vui lòng kiểm tra email tại $customerEmail để thiết lập mật khẩu và quản lý các đơn hàng của bạn trong tương lai.',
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
                  label: const Text('Tiếp tục mua sắm'),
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
                  icon: const Icon(Icons.local_shipping_outlined, size: 18),
                  label: const Text('Theo dõi trạng thái đơn hàng'),
                  onPressed: () {
                    // **MODIFICATION START**
                    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
                      Navigator.of(context).pushNamed(
                        OrderDetailScreenUser.routeName,
                        arguments: {
                          'orderId': placedOrder.id,
                          'order': placedOrder, // Truyền cả object order để không phải fetch lại nếu không cần
                        },
                      );
                    } else {
                      // Nếu là guest, hoặc vì lý do nào đó user không còn login
                      // Bạn có thể điều hướng về trang login hoặc hiển thị thông báo
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Vui lòng đăng nhập để xem chi tiết đơn hàng.')),
                      );
                      // Tùy chọn: Điều hướng đến trang đăng nhập
                      // Navigator.of(context).pushNamed(LoginScreen.routeName);
                    }
                    // **MODIFICATION END**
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