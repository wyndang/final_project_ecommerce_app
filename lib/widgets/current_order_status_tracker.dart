// lib/widgets/current_order_status_tracker.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/order_provider.dart';
import 'package:final_project/features/orders/screens/order_history_screen.dart';

class CurrentOrderStatusTracker extends StatelessWidget {
  const CurrentOrderStatusTracker({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Widget này lắng nghe OrderProvider để lấy các số đếm
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, child) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 8.0, bottom: 12.0),
                child: Text(
                  'My Orders',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatusItem(
                    context: context,
                    icon: Icons.wallet_outlined,
                    label: 'Pending',
                    count: orderProvider.pendingConfirmationCount,
                    statusFilter: 'pending_confirmation',
                  ),
                  _buildStatusItem(
                    context: context,
                    icon: Icons.inventory_2_outlined,
                    label: 'Processing',
                    count: orderProvider.processingCount,
                    statusFilter: 'processing',
                  ),
                  _buildStatusItem(
                    context: context,
                    icon: Icons.local_shipping_outlined,
                    label: 'Shipped',
                    count: orderProvider.shippedCount,
                    statusFilter: 'shipped',
                  ),
                  _buildStatusItem(
                    context: context,
                    icon: Icons.star_border_rounded,
                    label: 'Rating',
                    count: orderProvider.awaitingReviewCount,
                    statusFilter: 'delivered', // Chuyển đến màn hình đã giao
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Widget con để hiển thị từng mục trạng thái
  Widget _buildStatusItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required int count,
    required String statusFilter,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: () {
          // Điều hướng đến màn hình lịch sử đơn hàng với bộ lọc tương ứng
          Navigator.pushNamed(
            context,
            OrderHistoryScreen.routeName,
            arguments: {'initialStatusFilter': statusFilter},
          );
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 28, color: theme.iconTheme.color?.withOpacity(0.8)),
                  if (count > 0)
                    Positioned(
                      top: -5,
                      right: -8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: theme.cardColor, width: 1.5),
                        ),
                        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}