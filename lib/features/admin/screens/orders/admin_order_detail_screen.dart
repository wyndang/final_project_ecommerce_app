// final_project/lib/features/admin/screens/orders/admin_order_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:final_project/features/admin/providers/admin_order_provider.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/providers/auth_provider.dart'; // To get adminId

class AdminOrderDetailScreen extends StatefulWidget {
  final String orderId;
  const AdminOrderDetailScreen({super.key, required this.orderId});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  final TextEditingController _adminNotesController = TextEditingController();
  String? _selectedNewStatus;
  final double _maxContentWidth = 800.0; // Content width limit

  // =======================================================================
  // === START: FIX - Full list of statuses ===============================
  // =======================================================================
  final Map<String, String> _orderStatusOptions = {
    'pending_confirmation': 'Pending Confirmation',
    'confirmed': 'Confirmed',
    'processing': 'Processing',
    'shipped': 'Shipped',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
    'pending_payment': 'Pending Payment',
    'return_pending': 'Return Pending',
    'return_approved': 'Return Approved',
    'return_rejected': 'Return Rejected',
    'return_completed': 'Return Completed',
    'returned': 'Returned',
  };
  // =======================================================================
  // === END: FIX - Full list of statuses =================================
  // =======================================================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminOrderProvider>(context, listen: false)
          .fetchOrderDetail(widget.orderId)
          .then((_) {
        // Update the initial dropdown value after fetch
        final order = Provider.of<AdminOrderProvider>(context, listen: false).currentOrderDetail;
        if (order != null) {
          setState(() {
            _selectedNewStatus = order.orderStatus;
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _adminNotesController.dispose();
    super.dispose();
  }

  String _getDisplayOrderStatus(String status) {
    return _orderStatusOptions[status.toLowerCase()] ?? status;
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toLowerCase()) {
      case 'pending_confirmation': case 'pending_payment': case 'return_pending': return Colors.orange.shade700;
      case 'confirmed': case 'processing': case 'return_approved': return Colors.blue.shade600;
      case 'shipped': return Colors.teal.shade600;
      case 'delivered': case 'returned': case 'return_completed': return Colors.green.shade600;
      case 'cancelled': case 'return_rejected': return theme.colorScheme.error;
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
                      Text("Variant: ${item.selectedVariant}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5, color: Colors.grey[400])),
                    const SizedBox(height: 5),
                    Text(
                        'Qty: ${item.quantity} x ${NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(item.priceAtPurchase)}',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5)
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                  NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(item.priceAtPurchase * item.quantity),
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
                  _getDisplayOrderStatus(historyEntry.status), // FIX: Use the local getDisplay method
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(historyEntry.status, theme),
                      fontSize: 13
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('MM/dd/yyyy HH:mm').format(historyEntry.timestamp),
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

  void _submitUpdateStatus(AdminOrderProvider provider, String currentAdminId) async {
    if (_selectedNewStatus == null || _selectedNewStatus!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a new status.")));
      return;
    }
    if (provider.currentOrderDetail == null) return;

    final success = await provider.updateOrderStatus(
      provider.currentOrderDetail!.id,
      _selectedNewStatus!,
      currentAdminId,
      adminNotes: _adminNotesController.text.trim(),
      context: context,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? "Status updated successfully!" : "Error: ${provider.errorLoadingDetail ?? "Unknown"}"),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        _adminNotesController.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final String currentAdminId = authProvider.currentUser?.email ?? "unknown_admin";

    return Scaffold(
      appBar: AppBar(
        title: Text('Order Details (Admin)', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Center( // Center the content
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth), // Apply width constraint
          child: Consumer<AdminOrderProvider>(
            builder: (context, provider, child) {
              if (provider.isLoadingOrderDetail && provider.currentOrderDetail == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (provider.errorLoadingDetail != null && provider.currentOrderDetail == null) {
                return Center(child: Text("Error: ${provider.errorLoadingDetail}"));
              }
              final AppwriteOrder? order = provider.currentOrderDetail;
              if (order == null) {
                return const Center(child: Text("Order not found."));
              }

              // =======================================================================
              // === START: FIX - DropdownButton Logic ================================
              // =======================================================================

              // Create dropdown items
              final dropdownItems = _orderStatusOptions.entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(entry.value, style: const TextStyle(fontSize: 14)),
                );
              }).toList();

              // Safety check: If the order's current status is not in the list,
              // add it to avoid an error.
              if (!_orderStatusOptions.containsKey(order.orderStatus)) {
                dropdownItems.insert(0, DropdownMenuItem<String>(
                  value: order.orderStatus,
                  child: Text("Current: ${_getDisplayOrderStatus(order.orderStatus)}"),
                )
                );
              }

              // Always ensure the dropdown's value is correctly updated
              _selectedNewStatus = order.orderStatus;

              // =======================================================================
              // === END: FIX - DropdownButton Logic ==================================
              // =======================================================================

              return RefreshIndicator(
                onRefresh: () => provider.fetchOrderDetail(widget.orderId),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order #${order.id.substring(0, 8).toUpperCase()}', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20)),
                      const SizedBox(height: 16),

                      Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDetailRow('User ID:', order.userId ?? 'Guest', theme),
                              _buildDetailRow('Customer Email:', order.customerEmail, theme),
                              _buildDetailRow('Order Date:', DateFormat('MM/dd/yyyy HH:mm').format(order.createdAt), theme),
                              _buildDetailRow('Current Status:', _getDisplayOrderStatus(order.orderStatus), theme, isEmphasized: true),
                              _buildDetailRow('Payment Method:', order.paymentMethod == 'cod' ? 'Cash on Delivery (COD)' : order.paymentMethod, theme),
                              _buildDetailRow('Payment Status:', order.paymentStatus == 'pending_payment' ? 'Pending Payment' : (order.paymentStatus == 'paid' ? 'Paid' : order.paymentStatus) , theme),

                              if (order.notes != null && order.notes!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Customer's Note:", style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.75))),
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

                      Text('Shipping Information', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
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

                      Text('Ordered Products (${order.items.length})', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: order.items.length,
                        itemBuilder: (context, index) => _buildOrderItemTile(order.items[index], theme),
                      ),
                      const SizedBox(height: 20),

                      Text('Payment Summary', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              _buildDetailRow('Subtotal:', NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.itemsTotalAmount), theme),
                              _buildDetailRow('Shipping Fee:', NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.shippingFee), theme),
                              if (order.taxAmount > 0)
                                _buildDetailRow('Tax (VAT):', NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.taxAmount), theme),
                              if (order.discountAmount > 0)
                                _buildDetailRow('Discount ${(order.discountCode != null && order.discountCode!.isNotEmpty ? " (${order.discountCode})" : "")} ${ (order.loyaltyPointsUsed > 0 ? "+ Points" : "") }:',
                                    '- ${NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.discountAmount)}',
                                    theme, isEmphasized: true),
                              const Divider(height: 20, thickness: 0.5),
                              _buildDetailRow('Total:', NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.finalTotalAmount), theme, isEmphasized: true),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text('Update Order Status', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  value: _selectedNewStatus,
                                  decoration: InputDecoration(
                                      labelText: 'Select new status',
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14)
                                  ),
                                  items: dropdownItems, // Use the safety-checked list
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedNewStatus = value;
                                    });
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _adminNotesController,
                                  decoration: const InputDecoration(
                                    labelText: 'Admin Notes (optional)',
                                    hintText: 'e.g., Contacted the customer...',
                                    alignLabelWithHint: true,
                                  ),
                                  maxLines: 2,
                                  textInputAction: TextInputAction.newline,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: provider.isUpdatingStatus || _selectedNewStatus == order.orderStatus ? null : () => _submitUpdateStatus(provider, currentAdminId),
                                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                                  child: provider.isUpdatingStatus
                                      ? const SizedBox(height:20, width:20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : const Text('Update Status'),
                                ),
                              ],
                            ),
                          )
                      ),
                      const SizedBox(height: 24),

                      Text('Status History', style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      if (provider.isLoadingOrderDetail && provider.currentOrderStatusHistory.isEmpty)
                        const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 16.0), child: CircularProgressIndicator(strokeWidth: 2)))
                      else if (provider.currentOrderStatusHistory.isEmpty)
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
                              itemCount: provider.currentOrderStatusHistory.length,
                              itemBuilder: (context, index) {
                                return _buildStatusHistoryTile(provider.currentOrderStatusHistory[index], theme, index == provider.currentOrderStatusHistory.length -1);
                              },
                            ),
                          ),
                        ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}