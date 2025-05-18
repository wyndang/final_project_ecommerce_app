// final_project/lib/features/admin/screens/coupons/coupon_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/features/admin/screens/orders/admin_order_detail_screen.dart'; // To navigate to order detail
import 'package:intl/intl.dart';

// Giả sử bạn có hằng số này, nếu không hãy định nghĩa nó
const double kAdminContentMaxWidth = 900.0; // Hoặc giá trị bạn muốn

class CouponDetailScreen extends StatefulWidget {
  final String couponId;
  const CouponDetailScreen({super.key, required this.couponId});

  @override
  State<CouponDetailScreen> createState() => _CouponDetailScreenState();
}

class _CouponDetailScreenState extends State<CouponDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminCouponProvider>(context, listen: false).fetchCouponDetails(widget.couponId);
    });
  }

  Widget _buildDetailRow(String label, String value, ThemeData theme, {Color? valueColor, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7.0), // Slightly increased padding
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              flex: 2,
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.75),
                    fontSize: 13 // Slightly larger label
                ),
              )),
          const SizedBox(width: 12), // Increased spacing
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: valueColor,
                  fontSize: 14 // Slightly larger value
              ),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couponProvider = Provider.of<AdminCouponProvider>(context);
    final coupon = couponProvider.selectedCouponDetails;
    final orders = couponProvider.ordersForSelectedCoupon;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            coupon != null ? 'Chi tiết Mã: ${coupon.code}' : 'Chi tiết Mã Giảm Giá',
            style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Center( // <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< WRAP WITH CENTER
        child: ConstrainedBox( // <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< AND ConstrainedBox
          constraints: const BoxConstraints(maxWidth: kAdminContentMaxWidth),
          child: couponProvider.isLoadingCouponDetails
              ? const Center(child: CircularProgressIndicator())
              : couponProvider.errorLoadingCouponDetails != null
              ? Center(
              child: Padding( // Added padding for error message
                padding: const EdgeInsets.all(16.0),
                child: Text('Lỗi: ${couponProvider.errorLoadingCouponDetails}',
                  style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center,),
              ))
              : coupon == null
              ? const Center(child: Text('Không tìm thấy thông tin mã giảm giá.'))
              : RefreshIndicator( // Added RefreshIndicator
            onRefresh: () => Provider.of<AdminCouponProvider>(context, listen: false)
                .fetchCouponDetails(widget.couponId),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Thông Tin Cơ Bản", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Mã Code:', coupon.code, theme),
                          if (coupon.description != null && coupon.description!.isNotEmpty)
                            _buildDetailRow('Mô tả:', coupon.description!, theme, maxLines: 3),
                          _buildDetailRow(
                              'Loại:',
                              coupon.type == 'fixed_amount'
                                  ? 'Số tiền cố định'
                                  : (coupon.type == 'percentage' ? 'Phần trăm' : coupon.type),
                              theme),
                          _buildDetailRow('Giá trị:', coupon.valueFormatted, theme),
                          if (coupon.minOrderValue != null && coupon.minOrderValue! > 0)
                            _buildDetailRow(
                                'Đơn tối thiểu:',
                                NumberFormat.currency(
                                    locale: 'vi_VN', symbol: '₫', decimalDigits: 0)
                                    .format(coupon.minOrderValue),
                                theme),
                          if (coupon.type == 'percentage' &&
                              coupon.maxDiscountValue != null &&
                              coupon.maxDiscountValue! > 0)
                            _buildDetailRow(
                                'Giảm tối đa:',
                                NumberFormat.currency(
                                    locale: 'vi_VN', symbol: '₫', decimalDigits: 0)
                                    .format(coupon.maxDiscountValue),
                                theme),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text("Trạng Thái & Sử Dụng", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildDetailRow('Ngày tạo:', coupon.createdAtFormatted, theme),
                          if (coupon.startDate != null)
                            _buildDetailRow('Hiệu lực từ:',
                                DateFormat('dd/MM/yyyy').format(coupon.startDate!), theme),
                          if (coupon.expiryDate != null)
                            _buildDetailRow('Hết hạn vào:',
                                DateFormat('dd/MM/yyyy').format(coupon.expiryDate!), theme),
                          _buildDetailRow(
                              'Số lần sử dụng:', '${coupon.timesUsed} / ${coupon.maxUses}', theme),
                          if (coupon.usageLimitPerUser != null && coupon.usageLimitPerUser! > 0)
                            _buildDetailRow(
                                'Lượt dùng/User:', '${coupon.usageLimitPerUser} lần', theme),
                          _buildDetailRow(
                              'Trạng thái:', coupon.isActive ? 'Kích hoạt' : 'Vô hiệu hóa', theme,
                              valueColor:
                              coupon.isActive ? Colors.green.shade700 : Colors.red.shade700),
                          _buildDetailRow(
                              'Còn hiệu lực (logic):', coupon.isStillValid ? 'Còn' : 'Không', theme,
                              valueColor: coupon.isStillValid
                                  ? Colors.green.shade700
                                  : Colors.red.shade700),
                          _buildDetailRow('ID Document:', coupon.id, theme),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Các đơn hàng đã áp dụng (${orders.length}):',
                      style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 10),
                  if (couponProvider.isLoadingCouponDetails && orders.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(16.0),child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (orders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Center(
                          child: Text('Chưa có đơn hàng nào áp dụng mã này.',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: Colors.grey[600]))),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: orders.length,
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 6.0),
                          elevation: 1.5,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            title: Text(
                                'Đơn hàng #${order.id.substring(0, 8).toUpperCase()}',
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(color: theme.colorScheme.secondary)),
                            subtitle: Text(
                              'Khách: ${order.recipientName}\nNgày: ${DateFormat('dd/MM/yy HH:mm').format(order.createdAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                            ),
                            trailing: const Icon(Icons.chevron_right, size: 20),
                            onTap: () {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => AdminOrderDetailScreen(orderId: order.id),
                              ));
                            },
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}