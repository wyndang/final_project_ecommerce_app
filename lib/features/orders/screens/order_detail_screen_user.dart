// final_project/lib/features/orders/screens/order_detail_screen_user.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:final_project/providers/auth_provider.dart'; // Vẫn cần AuthProvider
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';

class OrderDetailScreenUser extends StatefulWidget {
  static const String routeName = '/order-detail-user';
  final String? orderId;
  final AppwriteOrder? order;

  const OrderDetailScreenUser({super.key, this.orderId, this.order});

  @override
  State<OrderDetailScreenUser> createState() => _OrderDetailScreenUserState();
}

class _OrderDetailScreenUserState extends State<OrderDetailScreenUser> {
  final double _maxContentWidth = 800.0;

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      orderProvider.clearOrderDetail();

      if (widget.order != null) {
        if (widget.order!.id.isNotEmpty) {
          orderProvider.fetchOrderDetail(widget.order!.id);
        } else if (widget.orderId != null) {
          orderProvider.fetchOrderDetail(widget.orderId!);
        }
      } else if (widget.orderId != null) {
        orderProvider.fetchOrderDetail(widget.orderId!);
      }
    });
  }

  String _getDisplayOrderStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation': return 'Chờ xác nhận';
      case 'confirmed': return 'Đã xác nhận';
      case 'processing': return 'Đang xử lý';
      case 'shipped': return 'Đang vận chuyển';
      case 'delivered': return 'Đã giao hàng';
      case 'cancelled': return 'Đã hủy';
      case 'pending_payment': return 'Chờ thanh toán';
      default: return status;
    }
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation': case 'pending_payment': return Colors.orange.shade700;
      case 'confirmed': case 'processing': return Colors.blue.shade600;
      case 'shipped': return Colors.teal.shade600;
      case 'delivered': return Colors.green.shade600;
      case 'cancelled': return theme.colorScheme.error;
      default: return theme.textTheme.bodySmall?.color ?? Colors.grey;
    }
  }

  Widget _buildDetailRow(String label, String value, ThemeData theme, {bool isEmphasized = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.75))),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isEmphasized
                  ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)
                  : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, fontSize: 13.5),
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
        elevation: 0.8,
        color: theme.cardTheme.color?.withOpacity(0.8),
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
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
                    const SizedBox(height: 3),
                    if (item.selectedVariant != null && item.selectedVariant!.isNotEmpty)
                      Text("Phiên bản: ${item.selectedVariant}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5, color: Colors.grey[400])),
                    const SizedBox(height: 5),
                    Text(
                        'SL: ${item.quantity} x ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(item.priceAtPurchase)}',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5)
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                  NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(item.priceAtPurchase * item.quantity),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5)
              ),
            ],
          ),
        )
    );
  }

  Widget _buildStatusHistoryTile(AppwriteOrderStatusHistory historyEntry, ThemeData theme, bool isLast) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(Icons.circle, size: 10, color: _getStatusColor(historyEntry.status, theme)),
              if (!isLast) // Chỉ vẽ đường kẻ nếu không phải item cuối cùng
                Container(
                  width: 1,
                  height: 40,
                  color: theme.dividerColor.withOpacity(0.5),
                  margin: const EdgeInsets.symmetric(vertical: 2),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  historyEntry.displayStatus,
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(historyEntry.status, theme),
                      fontSize: 13
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(historyEntry.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5, color: Colors.grey[500]),
                ),
                if (historyEntry.description != null && historyEntry.description!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    historyEntry.description!,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: Colors.grey[400]),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final orderProvider = Provider.of<OrderProvider>(context);
    // final authProvider = Provider.of<AuthProvider>(context); // Lấy AuthProvider nếu cần
    final theme = Theme.of(context);

    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: (query) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          LandingScreen.routeName,
              (route) => false,
          arguments: {'initialSearchQuery': query},
        );
      },
    );

    // Sử dụng getter đã sửa lỗi trong OrderProvider
    if (orderProvider.isLoadingOrderDetail && orderProvider.currentOrderDetail == null) {
      return Scaffold(appBar: commonHeader, body: const Center(child: CircularProgressIndicator()));
    }

    if (orderProvider.error != null && orderProvider.currentOrderDetail == null) {
      return Scaffold(
        appBar: commonHeader,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: theme.colorScheme.error, size: 50),
                const SizedBox(height: 10),
                Text('Lỗi: ${orderProvider.error}', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (widget.orderId != null) {
                      orderProvider.fetchOrderDetail(widget.orderId!);
                    } else if (widget.order?.id != null) {
                      orderProvider.fetchOrderDetail(widget.order!.id);
                    }
                  },
                  child: const Text('Thử lại'),
                )
              ],
            ),
          ),
        ),
      );
    }

    final AppwriteOrder? order = orderProvider.currentOrderDetail;
    final List<AppwriteOrderStatusHistory> statusHistory = orderProvider.currentOrderStatusHistory;


    if (order == null) {
      return Scaffold(
        appBar: commonHeader,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off_rounded, size: 60, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                const SizedBox(height: 16),
                const Text('Không tìm thấy thông tin đơn hàng.', textAlign: TextAlign.center),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: commonHeader,
      body: RefreshIndicator(
        onRefresh: () async {
          if (order.id.isNotEmpty) { // Đảm bảo order.id không rỗng
            await Provider.of<OrderProvider>(context, listen: false).fetchOrderDetail(order.id);
          }
        },
        child: SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: _maxContentWidth),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Chi tiết Đơn hàng #${order.id.substring(0, 8).toUpperCase()}', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20)),
                  const SizedBox(height: 16),

                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Ngày đặt:', DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt), theme),
                          _buildDetailRow('Trạng thái hiện tại:', _getDisplayOrderStatus(order.orderStatus), theme, isEmphasized: true),
                          _buildDetailRow('Phương thức thanh toán:', order.paymentMethod == 'cod' ? 'Khi nhận hàng (COD)' : order.paymentMethod, theme),
                          if (order.notes != null && order.notes!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Ghi chú của bạn:", style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.75))),
                                  const SizedBox(height: 3),
                                  Text(order.notes!, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 13), maxLines: 3, overflow: TextOverflow.ellipsis,),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text('Thông tin giao hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.recipientName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 14.5)),
                          const SizedBox(height: 4),
                          Text(order.phone, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 13)),
                          const SizedBox(height: 2),
                          Text(order.shippingAddressFull, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text('Sản phẩm đã đặt (${order.items.length})', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: order.items.length,
                    itemBuilder: (context, index) {
                      return _buildOrderItemTile(order.items[index], theme);
                    },
                  ),
                  const SizedBox(height: 20),

                  Text('Tóm tắt thanh toán', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildDetailRow('Tiền hàng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.itemsTotalAmount), theme),
                          _buildDetailRow('Phí vận chuyển:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.shippingFee), theme),
                          if (order.taxAmount > 0)
                            _buildDetailRow('Thuế (VAT):', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.taxAmount), theme),
                          if (order.discountAmount > 0)
                            _buildDetailRow('Giảm giá${order.discountCode != null && order.discountCode!.isNotEmpty ? " (${order.discountCode})" : ""}:', '- ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.discountAmount)}', theme, isEmphasized: true),
                          const Divider(height: 20, thickness: 0.5),
                          _buildDetailRow('Tổng cộng:', NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(order.finalTotalAmount), theme, isEmphasized: true),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text('Lịch sử trạng thái', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  // Sử dụng getter đã sửa lỗi trong OrderProvider
                  if (orderProvider.isLoadingOrderStatusHistory && statusHistory.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 16.0), child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (statusHistory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Text('Chưa có cập nhật trạng thái nào.', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[500])),
                    )
                  else
                    Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: statusHistory.length,
                          itemBuilder: (context, index) {
                            return _buildStatusHistoryTile(statusHistory[index], theme, index == statusHistory.length -1);
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}