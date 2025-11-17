import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer; // THÊM IMPORT

// THÊM IMPORT MỚI
import 'package:final_project/providers/booking_provider.dart';
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/tour_provider.dart'; // Cho Header

// IMPORT CŨ
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';

// THÊM IMPORT CŨ (thiếu)
import 'package:final_project/widgets/current_order_status_tracker.dart';
// import 'package:final_project/widgets/blurred_container.dart'; // Tạm ẩn

class OrderDetailScreenUser extends StatefulWidget {
  static const String routeName = '/order-detail-user';

  // THAM SỐ CŨ
  final String? orderId;
  final AppwriteOrder? order; // Truyền từ danh sách để đỡ load lại

  // THAM SỐ MỚI
  final String? bookingId;

  const OrderDetailScreenUser({
    super.key,
    this.orderId,
    this.order,
    this.bookingId, // Thêm
  });

  @override
  State<OrderDetailScreenUser> createState() => _OrderDetailScreenUserState();
}

class _OrderDetailScreenUserState extends State<OrderDetailScreenUser> {
  final double _maxContentWidth = 800.0;
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

  // THÊM STATE MỚI
  bool _isBooking = false;
  // AppwriteBooking? _bookingDetail; // Không cần, dùng provider
  // bool _isLoadingBooking = false; // Không cần, dùng provider
  //---

  // THÊM STATE CŨ (từ file gốc)
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;
  //---

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // KIỂM TRA LUỒNG
      if (widget.bookingId != null) {
        setState(() { _isBooking = true; });
        _fetchBookingDetails();
      } else {
        setState(() { _isBooking = false; });
        _fetchOrderDetails();
      }
    });
  }

  // HÀM MỚI: TẢI CHI TIẾT BOOKING
  Future<void> _fetchBookingDetails() async {
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    // Xóa chi tiết cũ (nếu có)
    bookingProvider.clearBookingDetail();
    await bookingProvider.fetchBookingDetail(widget.bookingId!);
  }

  // HÀM CŨ: TẢI CHI TIẾT ORDER
  Future<void> _fetchOrderDetails() async {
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
  }

  // (Các hàm navigation và helper giữ nguyên từ file gốc)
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

  void _onSearchSubmitted(BuildContext context, String query) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      LandingScreen.routeName,
          (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }

  String _getDisplayOrderStatus(String status, bool isBooking) {
    if (isBooking) {
      switch (status.toLowerCase()) {
        case 'pending': return 'Chờ xác nhận';
        case 'confirmed': return 'Đã xác nhận';
        case 'cancelled': return 'Đã hủy';
        default: return status;
      }
    } else {
      switch (status.toLowerCase()) {
        case 'pending_confirmation': return 'Chờ xác nhận';
        case 'confirmed': return 'Đã xác nhận';
        case 'processing': return 'Đang xử lý';
        case 'shipped': return 'Đang giao';
        case 'delivered': return 'Đã hoàn thành';
        case 'cancelled': return 'Đã hủy';
        case 'pending_payment': return 'Chờ thanh toán';
        default: return status;
      }
    }
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation':
      case 'pending_payment':
      case 'pending':
        return Colors.orange.shade700;
      case 'confirmed':
      case 'processing':
        return Colors.blue.shade600;
      case 'shipped':
        return Colors.teal.shade600;
      case 'delivered':
        return Colors.green.shade600;
      case 'cancelled':
        return theme.colorScheme.error;
      default:
        return theme.textTheme.bodySmall?.color ?? Colors.grey;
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
              style: (isEmphasized
                  ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)
                  : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, fontSize: 13.5))?.copyWith(fontSize: 13),
              maxLines: maxLines,
              overflow: maxLines > 1 ? TextOverflow.ellipsis : TextOverflow.clip,
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _showReasonDialog({required BuildContext context, required String title, required List<String> commonReasons}) async {
    // (Giữ nguyên hàm này từ file gốc)
    final theme = Theme.of(context);
    String? selectedReason;
    final otherReasonController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...commonReasons.map((reason) => RadioListTile<String>(
                  title: Text(reason, style: theme.textTheme.bodyMedium),
                  value: reason,
                  groupValue: selectedReason,
                  onChanged: (value) => setDialogState(() => selectedReason = value),
                  contentPadding: EdgeInsets.zero,
                )),
                RadioListTile<String>(
                  title: const Text("Other...", style: TextStyle(fontStyle: FontStyle.italic)),
                  value: "Other",
                  groupValue: selectedReason,
                  onChanged: (value) => setDialogState(() => selectedReason = value),
                  contentPadding: EdgeInsets.zero,
                ),
                if (selectedReason == "Other")
                  Padding(
                    padding: const EdgeInsets.only(left: 16.0, top: 4.0),
                    child: TextField(
                      controller: otherReasonController,
                      decoration: const InputDecoration(hintText: "Enter your other reasons"),
                      autofocus: true,
                    ),
                  )
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if (selectedReason == null) return;
                String finalReason = selectedReason == "Other"
                    ? otherReasonController.text.trim()
                    : selectedReason!;
                if (finalReason.isEmpty) return;
                Navigator.of(ctx).pop(finalReason);
              },
              child: const Text("Submit"),
            )
          ],
        ),
      ),
    );
  }

  String _getReturnStatusDisplay(String status) {
    // (Giữ nguyên hàm này từ file gốc)
    switch (status.toLowerCase()) {
      case 'pending': return 'Pending';
      case 'approved': return 'Approved';
      case 'rejected': return 'Rejected';
      default: return 'Unknown';
    }
  }

  Widget _buildActionButtons(AppwriteOrder order, OrderProvider provider, ThemeData theme) {
    // (Giữ nguyên hàm này từ file gốc)
    final bool canCancel = ['pending_confirmation', 'confirmed'].contains(order.orderStatus);

    DateTime? deliveredDate;
    if (provider.currentOrderStatusHistory.any((h) => h.status == 'delivered')) {
      deliveredDate = provider.currentOrderStatusHistory.firstWhere((h) => h.status == 'delivered').timestamp;
    }
    final bool canReturn = order.orderStatus == 'delivered' &&
        (order.returnRequestStatus == null || order.returnRequestStatus == 'none') &&
        deliveredDate != null &&
        DateTime.now().difference(deliveredDate).inDays <= 10;

    if (!canCancel && !canReturn) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (canCancel)
            OutlinedButton(
              onPressed: () async {
                final reason = await _showReasonDialog(
                    context: context,
                    title: "Reason for Order Cancellation",
                    commonReasons: ["Changed my mind", "Found a cheaper alternative elsewhere", "Change of address/phone number", "Ordered wrong product"]
                );
                if (reason != null && reason.isNotEmpty) {
                  await provider.cancelOrder(order.id, reason);
                }
              },
              style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
              child: const Text("Cancel the order"),
            ),
          if (canCancel && canReturn) const SizedBox(width: 12),
          if (canReturn)
            ElevatedButton(
              onPressed: () async {
                final reason = await _showReasonDialog(
                    context: context,
                    title: "Reason for return",
                    commonReasons: ["Product is defective", "Product not as described", "Wrong product delivered", "No longer needed"]
                );
                if (reason != null && reason.isNotEmpty) {
                  await provider.requestReturn(order.id, reason);
                }
              },
              child: const Text("Request a Refund"),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderItemTile(AppwriteOrderItem item, String orderStatus, ThemeData theme, String orderId) { // SỬA: Thêm orderId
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: imageWidth,
                      height: imageHeight,
                      // SỬA LỖI: Dùng productImageUrl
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
                          Text("Variant: ${item.selectedVariant}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5, color: Colors.grey[400])),
                        const SizedBox(height: 5),
                        Text(
                            'Amount: ${item.quantity} x ${_currencyFormatter.format(item.priceAtPurchase)}',
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5)
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                      _currencyFormatter.format(item.priceAtPurchase * item.quantity),
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5)
                  ),
                ],
              ),
              // SỬA: Logic review (lấy từ file gốc)
              if (orderStatus == 'delivered')
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: (item.isReviewed) // Thêm check
                        ? Chip(
                      label: const Text('Reviewed'),
                      avatar: Icon(Icons.check_circle, size: 12, color: Colors.green[700]),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(fontSize: 10, color: Colors.green[800]),
                      backgroundColor: Colors.green.withOpacity(0.15),
                    )
                        : TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(
                          ProductDetailScreen.routeName,
                          arguments: {
                            'appwriteProductId': item.productId,
                            'allowReview': true,
                            'orderId': orderId, // SỬA: Thêm orderId
                            'orderItemId': item.id, // SỬA: Thêm orderItemId
                          },
                        );
                      },
                      child: const Text("Review"),
                    ),
                  ),
                ),
            ],
          ),
        )
    );
  }

  Widget _buildStatusHistoryTile(AppwriteOrderStatusHistory historyEntry, ThemeData theme, bool isLast) {
    // (Giữ nguyên hàm này từ file gốc)
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(Icons.circle, size: 10, color: _getStatusColor(historyEntry.status, theme)),
              if (!isLast)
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
    final theme = Theme.of(context);

    // SỬA: Thêm provider Tour
    final commonHeader = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: () => Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false),
      onSearchSubmitted: (query) => _onSearchSubmitted(context, query),
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      // SỬA LỖI: Truy cập an toàn hơn vào productId/tourId để tránh lỗi getter/null.
      selectedCategoryId: _isBooking
          ? Provider.of<BookingProvider>(context, listen: false).currentBookingDetail?.tourId
          : Provider.of<OrderProvider>(context, listen: false).currentOrderDetail?.items.isNotEmpty == true
          ? Provider.of<OrderProvider>(context, listen: false).currentOrderDetail!.items.first.productId
          : null,
      tourProvider: Provider.of<TourProvider>(context, listen: false), // Thêm
    );

    // Rẽ nhánh provider
    if (_isBooking) {
      // LUỒNG MỚI: HIỂN THỊ BOOKING
      final bookingProvider = Provider.of<BookingProvider>(context);

      // FIX LỖI: Đổi tên biến cục bộ và ép kiểu cho tham số hàm
      final isLoading = bookingProvider.isLoadingBookingDetail;

      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: commonHeader, // Dùng header chung
        // FIX: Ép kiểu AppwriteOrder? thành AppwriteBooking? để phù hợp với chữ ký của _buildBookingBody
        body: _buildBookingBody(context, theme, isLoading, bookingProvider.currentBookingDetail as AppwriteBooking?),
      );

    } else {
      // LUỒNG CŨ: HIỂN THỊ ORDER
      final orderProvider = Provider.of<OrderProvider>(context);
      final order = orderProvider.currentOrderDetail;
      final isLoading = orderProvider.isLoadingOrderDetail;
      final statusHistory = orderProvider.currentOrderStatusHistory;
      final isLoadingHistory = orderProvider.isLoadingOrderStatusHistory;

      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: commonHeader, // Dùng header chung
        body: _buildOrderBody(context, theme, isLoading, isLoadingHistory, order, statusHistory),
      );
    }
  }

  // --- WIDGET MỚI: HIỂN THỊ CHI TIẾT BOOKING ---
  Widget _buildBookingBody(BuildContext context, ThemeData theme, bool isLoading, AppwriteBooking? booking) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (booking == null) {
      return const Center(child: Text("Không tìm thấy thông tin đặt tour."));
    }

    return Center(
      child: Container(
        constraints: BoxConstraints(maxWidth: _maxContentWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card( // Dùng Card
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đặt Tour #${booking.id.substring(0, 8).toUpperCase()}',
                        style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow("Trạng thái:", _getDisplayOrderStatus(booking.status, true), theme,
                          isEmphasized: true),
                      _buildDetailRow('Ngày đặt:', DateFormat('dd/MM/yyyy HH:mm', 'vi_VN').format(booking.createdAt), theme),
                      _buildDetailRow('Ngày đi:', DateFormat('dd/MM/yyyy', 'vi_VN').format(DateTime.parse(booking.bookingDate)), theme),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text('Chi tiết Tour', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card( // Dùng Card
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildTourItemTile(context, theme, booking),
                ),
              ),
              const SizedBox(height: 16),

              Text('Thanh toán', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card( // Dùng Card
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow('Giá vé:', '${booking.numberOfPeople} người x ${_currencyFormatter.format(booking.price)}', theme),
                      const Divider(height: 20, thickness: 0.5),
                      _buildDetailRow('Tổng cộng:', _currencyFormatter.format(booking.totalAmount), theme, isEmphasized: true),
                    ],
                  ),
                ),
              ),

              // Nút Hủy (nếu cần)
              if (booking.status == 'confirmed' || booking.status == 'pending')
                Padding(
                  padding: const EdgeInsets.only(top: 24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () async {
                          final reason = await _showReasonDialog(
                              context: context,
                              title: "Lý do Hủy Tour",
                              commonReasons: ["Thay đổi kế hoạch", "Tìm được lựa chọn khác", "Lý do cá nhân"]
                          );
                          if (reason != null && reason.isNotEmpty) {
                            await Provider.of<BookingProvider>(context, listen: false).cancelBooking(booking.id, reason);
                          }
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                        child: const Text("Hủy đặt tour này"),
                      ),
                    ],
                  ),
                ),

            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET CŨ: HIỂN THỊ CHI TIẾT ORDER ---
  Widget _buildOrderBody(BuildContext context, ThemeData theme, bool isLoading, bool isLoadingHistory, AppwriteOrder? order, List<AppwriteOrderStatusHistory> statusHistory) {
    if (isLoading || (isLoadingHistory && statusHistory.isEmpty)) { // Sửa: Chỉ loading nếu history cũng rỗng
      return const Center(child: CircularProgressIndicator());
    }
    if (order == null) {
      return const Center(child: Text("Không tìm thấy đơn hàng."));
    }

    return Center(
      child: Container(
        constraints: BoxConstraints(maxWidth: _maxContentWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${order.id.substring(0, 8).toUpperCase()}',
                        style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow('Order Date:', DateFormat('dd/MM/yyyy HH:mm', 'vi_VN').format(order.createdAt), theme),
                      _buildDetailRow('Current Status:', _getDisplayOrderStatus(order.orderStatus, false), theme,
                          isEmphasized: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (statusHistory.isNotEmpty)
                CurrentOrderStatusTracker(),
              const SizedBox(height: 16),
              Text('Sản phẩm đã đặt (${order.items.length})', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: order.items.length,
                itemBuilder: (context, index) {
                  return _buildOrderItemTile(order.items[index], order.orderStatus, theme, order.id); // Sửa: Thêm order.id
                },
              ),
              const SizedBox(height: 20),

              Text('Thông tin Giao hàng', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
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

              Text('Tổng kết Thanh toán', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      _buildDetailRow('Subtotal:', _currencyFormatter.format(order.itemsTotalAmount), theme),
                      _buildDetailRow('Shipping Fee:', _currencyFormatter.format(order.shippingFee), theme),
                      if (order.taxAmount > 0)
                        _buildDetailRow('Tax (VAT):', _currencyFormatter.format(order.taxAmount), theme),
                      if (order.discountAmount > 0)
                        _buildDetailRow('Discount${order.discountCode != null && order.discountCode!.isNotEmpty ? " (${order.discountCode})" : ""}:', '- ${_currencyFormatter.format(order.discountAmount)}', theme, isEmphasized: true),
                      const Divider(height: 20, thickness: 0.5),
                      _buildDetailRow('Total:', _currencyFormatter.format(order.finalTotalAmount), theme, isEmphasized: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text('Status History', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (isLoadingHistory && statusHistory.isEmpty)
                const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 16.0), child: CircularProgressIndicator(strokeWidth: 2)))
              else if (statusHistory.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text('No status updates yet.', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[500])),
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
              if (order.returnRequestStatus != null && order.returnRequestStatus != 'none')
                Card(
                  elevation: 1,
                  color: order.returnRequestStatus == 'rejected' ? Colors.red.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Return Request Status: ${_getReturnStatusDisplay(order.returnRequestStatus!)}",
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: order.returnRequestStatus == 'rejected' ? Colors.red.shade700 : Colors.blue.shade700
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text("Your Reason: ${order.returnRequestReason ?? 'None'}", style: theme.textTheme.bodyMedium),
                        if (order.returnRequestDecisionNotes != null && order.returnRequestDecisionNotes!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text("Feedback from the store: ${order.returnRequestDecisionNotes}", style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                          ),
                      ],
                    ),
                  ),
                ),
              _buildActionButtons(order, Provider.of<OrderProvider>(context, listen: false), theme),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPER CHUNG ---

  // WIDGET MỚI: Hiển thị 1 tour (cho chi tiết booking)
  Widget _buildTourItemTile(BuildContext context, ThemeData theme, AppwriteBooking booking) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8)
        ),
        child: Icon(Icons.explore_outlined, color: Colors.grey[600]), // Icon mặc định cho Tour
      ),
      title: Text(booking.tourName, style: theme.textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
          'Ngày: ${DateFormat('dd/MM/yyyy', 'vi_VN').format(DateTime.parse(booking.bookingDate))} - ${booking.numberOfPeople} người',
          style: theme.textTheme.bodySmall
      ),
    );
  }

  // WIDGET CŨ: Hiển thị 1 sản phẩm
  Widget _buildProductItemTile(BuildContext context, ThemeData theme, AppwriteOrderItem item, AppwriteOrder order) { // SỬA: Thêm 'order'
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    // SỬA LỖI: dùng 'productImageUrl'
    final imageUrl = (item.productImageUrl != null && item.productImageUrl!.isNotEmpty)
        ? appwriteService.getProductImageViewUrl(item.productImageUrl!)
        : null;

    final bool canReview = order.orderStatus == 'delivered' && !item.isReviewed;

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: (imageUrl != null)
          ? Image.network(
        imageUrl,
        width: 50, height: 50, fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => Icon(Icons.broken_image),
      )
          : Container(
          width: 50, height: 50,
          color: theme.colorScheme.surface,
          child: Icon(Icons.image_not_supported)
      ),
      title: Text(item.productName, style: theme.textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
          'SL: ${item.quantity} x ${_currencyFormatter.format(item.priceAtPurchase)}',
          style: theme.textTheme.bodySmall
      ),
      trailing: canReview
          ? TextButton(
        child: const Text('Đánh giá', style: TextStyle(fontSize: 11)),
        onPressed: () {
          Navigator.of(context).pushNamed(
            ProductDetailScreen.routeName,
            arguments: {
              'appwriteProductId': item.productId,
              'allowReview': true,
              'orderId': order.id,
              'orderItemId': item.id,
            },
          );
        },
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.5)),
        ),
      )
          : (item.isReviewed
          ? Chip(
        label: const Text('Đã ĐG'),
        avatar: Icon(Icons.check_circle, size: 12, color: Colors.green[700]),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
        visualDensity: VisualDensity.compact,
        labelStyle: TextStyle(fontSize: 10, color: Colors.green[800]),
        backgroundColor: Colors.green.withOpacity(0.15),
      )
          : null
      ),
    );
  }
}