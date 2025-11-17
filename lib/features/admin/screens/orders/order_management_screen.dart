// final_project/lib/features/admin/screens/orders/order_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:final_project/features/admin/providers/admin_order_provider.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/features/admin/screens/orders/admin_order_detail_screen.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;
  String? _selectedStatusFilter;
  final double _maxContentWidth = 900.0; // Content width limit

  final List<String> _orderStatuses = [
    'pending_confirmation', 'confirmed', 'processing',
    'shipped', 'delivered', 'cancelled', 'pending_payment'
  ];
  final Map<String, String> _orderStatusDisplay = {
    'pending_confirmation': 'Pending Confirmation',
    'confirmed': 'Confirmed',
    'processing': 'Processing',
    'shipped': 'Shipped',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
    'pending_payment': 'Pending Payment',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminOrderProvider>(context, listen: false).fetchOrders(refresh: true);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final provider = Provider.of<AdminOrderProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
        provider.hasMoreOrders &&
        !provider.isLoadingOrders) {
      provider.fetchOrders(
        startDate: _selectedStartDate,
        endDate: _selectedEndDate,
        statusFilter: _selectedStatusFilter,
      );
    }
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final now = DateTime.now();
    final initialDateRange = _selectedStartDate != null && _selectedEndDate != null
        ? DateTimeRange(start: _selectedStartDate!, end: _selectedEndDate!)
        : DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now);

    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: initialDateRange,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      locale: const Locale('en', 'US'), // English locale
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Theme.of(context).colorScheme.onPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedStartDate = picked.start;
        _selectedEndDate = picked.end;
      });
      _applyFilters();
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedStartDate = null;
      _selectedEndDate = null;
    });
    _applyFilters();
  }

  void _applyFilters() {
    Provider.of<AdminOrderProvider>(context, listen: false).fetchOrders(
      refresh: true,
      startDate: _selectedStartDate,
      endDate: _selectedEndDate,
      statusFilter: _selectedStatusFilter,
    );
  }

  String _getDisplayOrderStatus(String status) {
    return _orderStatusDisplay[status.toLowerCase()] ?? status;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orderProvider = Provider.of<AdminOrderProvider>(context);

    return Center( // Center the content
      child: Container(
        constraints: BoxConstraints(maxWidth: _maxContentWidth), // Apply width constraint
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Order Management", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          icon: const Icon(Icons.calendar_today_outlined, size: 18),
                          label: Text(
                            _selectedStartDate != null && _selectedEndDate != null
                                ? '${DateFormat('MM/dd/yy', 'en_US').format(_selectedStartDate!)} - ${DateFormat('MM/dd/yy', 'en_US').format(_selectedEndDate!)}'
                                : 'Select date range',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          onPressed: () => _selectDateRange(context),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurface,
                            side: BorderSide(color: theme.dividerColor),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                      if (_selectedStartDate != null || _selectedEndDate != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(Icons.clear, size: 20, color: theme.colorScheme.error.withOpacity(0.7)),
                          onPressed: _clearDateFilter,
                          tooltip: "Clear date filter",
                        )
                      ]
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _selectedStatusFilter,
                    decoration: InputDecoration(
                      labelText: 'Filter by status',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      suffixIcon: _selectedStatusFilter != null
                          ? IconButton(
                        icon: Icon(Icons.clear, size: 18, color: theme.iconTheme.color?.withOpacity(0.7)),
                        onPressed: () {
                          setState(() {
                            _selectedStatusFilter = null;
                          });
                          _applyFilters();
                        },
                      )
                          : null,
                    ),
                    hint: const Text('All Statuses'),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String>(value: null, child: Text('All Statuses', style: TextStyle(fontSize: 13))),
                      ..._orderStatuses.map((status) {
                        return DropdownMenuItem<String>(
                          value: status,
                          child: Text(_getDisplayOrderStatus(status), style: const TextStyle(fontSize: 13)),
                        );
                      }).toList()
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedStatusFilter = value;
                      });
                      _applyFilters();
                    },
                  ),
                ],
              ),
            ),
            if (orderProvider.isLoadingOrders && orderProvider.orders.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (orderProvider.errorLoadingOrders != null && orderProvider.orders.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                        const SizedBox(height: 8),
                        Text(orderProvider.errorLoadingOrders!, style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                        const SizedBox(height: 10),
                        ElevatedButton(onPressed: _applyFilters, child: const Text("Retry"))
                      ],
                    ),
                  ),
                ),
              )
            else if (orderProvider.orders.isEmpty)
                const Expanded(child: Center(child: Text("No orders match the criteria.")))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Text("Showing ${orderProvider.orders.length} of ${orderProvider.ordersTotal} orders", style: theme.textTheme.bodySmall),
                ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                itemCount: orderProvider.orders.length + (orderProvider.hasMoreOrders ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == orderProvider.orders.length) {
                    return orderProvider.isLoadingOrders
                        ? const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                        : (orderProvider.orders.isNotEmpty && !orderProvider.hasMoreOrders
                        ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Center(child: Text("All orders have been displayed.", style: theme.textTheme.bodySmall)),
                    )
                        : const SizedBox.shrink());
                  }
                  final order = orderProvider.orders[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => AdminOrderDetailScreen(orderId: order.id)
                        ));
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Order ID: #${order.id.substring(0, 8).toUpperCase()}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: 13)),
                                Text(DateFormat('MM/dd/yy HH:mm').format(order.createdAt), style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Customer: ${order.recipientName} (${order.customerEmail})', style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5)),
                            const SizedBox(height: 4),
                            Text('Total Amount: ${NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(order.finalTotalAmount)}', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 13)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text('Status: ', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(order.orderStatus, theme).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _getDisplayOrderStatus(order.orderStatus),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 9.5,
                                      color: _getStatusColor(order.orderStatus, theme),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (order.returnRequestStatus == 'pending')
                              Padding(
                                padding: const EdgeInsets.only(top: 6.0),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.warning_amber_rounded, color: Colors.red.shade600, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                        "RETURN REQUESTED",
                                        style: theme.textTheme.labelMedium?.copyWith(color: Colors.red.shade600, fontWeight: FontWeight.bold)
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Icon(Icons.arrow_forward_ios, size: 14, color: theme.iconTheme.color?.withOpacity(0.6)),
                            )
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}