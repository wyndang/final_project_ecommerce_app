// final_project/lib/features/admin/screens/coupons/coupon_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/features/admin/screens/orders/admin_order_detail_screen.dart'; // To navigate to order detail
import 'package:intl/intl.dart';

const double kAdminContentMaxWidth = 900.0;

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
      padding: const EdgeInsets.symmetric(vertical: 7.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              flex: 2,
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.75),
                    fontSize: 13
                ),
              )),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: valueColor,
                  fontSize: 14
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
            coupon != null ? 'Details: ${coupon.code}' : 'Coupon Details',
            style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kAdminContentMaxWidth),
          child: couponProvider.isLoadingCouponDetails
              ? const Center(child: CircularProgressIndicator())
              : couponProvider.errorLoadingCouponDetails != null
              ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Error: ${couponProvider.errorLoadingCouponDetails}',
                  style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center,),
              ))
              : coupon == null
              ? const Center(child: Text('Coupon details not found.'))
              : RefreshIndicator(
            onRefresh: () => Provider.of<AdminCouponProvider>(context, listen: false)
                .fetchCouponDetails(widget.couponId),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Basic Information", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Code:', coupon.code, theme),
                          if (coupon.description != null && coupon.description!.isNotEmpty)
                            _buildDetailRow('Description:', coupon.description!, theme, maxLines: 3),
                          _buildDetailRow(
                              'Type:',
                              coupon.type == 'fixed_amount'
                                  ? 'Fixed Amount'
                                  : (coupon.type == 'percentage' ? 'Percentage' : coupon.type),
                              theme),
                          _buildDetailRow('Value:', coupon.valueFormatted, theme),
                          if (coupon.minOrderValue != null && coupon.minOrderValue! > 0)
                            _buildDetailRow(
                                'Minimum Order:',
                                NumberFormat.currency(
                                    locale: 'en_US', symbol: '\$', decimalDigits: 2)
                                    .format(coupon.minOrderValue),
                                theme),
                          if (coupon.type == 'percentage' &&
                              coupon.maxDiscountValue != null &&
                              coupon.maxDiscountValue! > 0)
                            _buildDetailRow(
                                'Maximum Discount:',
                                NumberFormat.currency(
                                    locale: 'en_US', symbol: '\$', decimalDigits: 2)
                                    .format(coupon.maxDiscountValue),
                                theme),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text("Status & Usage", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildDetailRow('Created On:', coupon.createdAtFormatted, theme),
                          if (coupon.startDate != null)
                            _buildDetailRow('Valid From:',
                                DateFormat('MM/dd/yyyy').format(coupon.startDate!), theme),
                          if (coupon.expiryDate != null)
                            _buildDetailRow('Expires On:',
                                DateFormat('MM/dd/yyyy').format(coupon.expiryDate!), theme),
                          _buildDetailRow(
                              'Usage Count:', '${coupon.timesUsed} / ${coupon.maxUses}', theme),
                          if (coupon.usageLimitPerUser != null && coupon.usageLimitPerUser! > 0)
                            _buildDetailRow(
                                'Limit Per User:', '${coupon.usageLimitPerUser} time(s)', theme),
                          _buildDetailRow(
                              'Status:', coupon.isActive ? 'Active' : 'Inactive', theme,
                              valueColor:
                              coupon.isActive ? Colors.green.shade700 : Colors.red.shade700),
                          _buildDetailRow(
                              'Is Valid (Logic):', coupon.isStillValid ? 'Yes' : 'No', theme,
                              valueColor: coupon.isStillValid
                                  ? Colors.green.shade700
                                  : Colors.red.shade700),
                          _buildDetailRow('Document ID:', coupon.id, theme),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Applied to Orders (${orders.length}):',
                      style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18)),
                  const SizedBox(height: 10),
                  if (couponProvider.isLoadingCouponDetails && orders.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(16.0),child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (orders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Center(
                          child: Text('No orders have used this coupon yet.',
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
                                'Order #${order.id.substring(0, 8).toUpperCase()}',
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(color: theme.colorScheme.secondary)),
                            subtitle: Text(
                              'Customer: ${order.recipientName}\nDate: ${DateFormat('MM/dd/yy HH:mm').format(order.createdAt)}',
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