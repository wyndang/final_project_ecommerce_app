// lib/features/admin/screens/bookings/admin_booking_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/features/admin/providers/admin_booking_provider.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer; // Thêm import để log

class AdminBookingDetailScreen extends StatefulWidget {
  // SỬA: Dùng tên route nhất quán từ file
  static const String routeName = '/admin-booking-detail';
  final String? bookingId;

  const AdminBookingDetailScreen({super.key, this.bookingId});

  @override
  State<AdminBookingDetailScreen> createState() => _AdminBookingDetailScreenState();
}

class _AdminBookingDetailScreenState extends State<AdminBookingDetailScreen> {
  String? _selectedStatus;

  // === SỬA LỖI LOGIC TẠI ĐÂY ===
  // Thêm 'paid' và 'completed'
  final List<String> _validStatuses = [
    'pending',
    'confirmed',
    'paid',         // <-- ĐÃ THÊM
    'completed',    // <-- ĐÃ THÊM
    'cancelled'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.bookingId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<AdminBookingProvider>(context, listen: false)
            .adminGetBookingDetail(widget.bookingId!);
      });
    }
  }

  Future<void> _updateStatus(AdminBookingProvider provider, String bookingId) async {
    if (_selectedStatus == null || !_validStatuses.contains(_selectedStatus)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Vui lòng chọn trạng thái hợp lệ.'), backgroundColor: Colors.orange));
      return;
    }

    // Log trạng thái admin chọn
    developer.log("Attempting to update status to: $_selectedStatus", name: "AdminBookingDetail");

    // Chỉ gọi hàm update, Cloud Function sẽ lo phần còn lại
    bool success = await provider.adminUpdateBookingStatus(
      bookingId: bookingId,
      newStatus: _selectedStatus!,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Cập nhật trạng thái thành công! Cloud Function sẽ xử lý.' : 'Lỗi: ${provider.error ?? "Không rõ"}'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  // === SỬA: Thêm hiển thị cho trạng thái mới ===
  String _getDisplayStatus(String status) {
    switch (status) {
      case 'pending': return 'Chờ xác nhận';
      case 'confirmed': return 'Đã xác nhận';
      case 'paid': return 'Đã thanh toán (Đã trừ vé)'; // <-- ĐÃ THÊM
      case 'completed': return 'Đã hoàn thành (Cho phép review)'; // <-- ĐÃ THÊM
      case 'cancelled': return 'Đã hủy';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminBookingProvider>(context);

    final AppwriteBooking? booking = provider.currentBookingDetail;
    final isLoading = provider.isLoadingDetail;
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

    if (isLoading) {
      return Scaffold(appBar: AppBar(title: const Text('Loading Booking...')), body: const Center(child: CircularProgressIndicator()));
    }

    if (booking == null) {
      return Scaffold(appBar: AppBar(title: const Text('Error')), body: Center(child: Text(provider.error ?? 'Không tìm thấy Lượt đặt.')));
    }

    // Khởi tạo _selectedStatus nếu nó null (chỉ 1 lần)
    _selectedStatus ??= booking.status;

    return Scaffold(
      appBar: AppBar(title: Text('Chi tiết Đặt chỗ ${booking.id.substring(0, 8)}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Thông tin Tour', style: theme.textTheme.titleLarge),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildDetailRow(theme, 'Tên Tour:', booking.tourName),
                    // SỬA: Thêm try-catch cho ngày tháng
                    _buildDetailRow(theme, 'Ngày đi:',
                        DateFormat('dd/MM/yyyy').format(DateTime.tryParse(booking.bookingDate) ?? DateTime.now().add(Duration(days: 99)))
                    ),
                    _buildDetailRow(theme, 'Số lượng:', '${booking.numberOfPeople} người'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Thông tin Thanh toán', style: theme.textTheme.titleLarge),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildDetailRow(theme, 'Giá vé/người:', formatter.format(booking.price)),
                    _buildDetailRow(theme, 'Tổng tiền:', formatter.format(booking.totalAmount), isTotal: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Thông tin Người đặt', style: theme.textTheme.titleLarge),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildDetailRow(theme, 'User ID:', booking.userId),
                    // SỬA: Hiển thị trạng thái gốc
                    _buildDetailRow(theme, 'Trạng thái DB:', _getDisplayStatus(booking.status)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Cập nhật Trạng thái', style: theme.textTheme.titleLarge),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        // Value là _selectedStatus (state của widget)
                        value: _selectedStatus,
                        items: _validStatuses.map((status) {
                          return DropdownMenuItem(value: status, child: Text(_getDisplayStatus(status)));
                        }).toList(),
                        onChanged: (value) {
                          setState(() { _selectedStatus = value; });
                        },
                        decoration: const InputDecoration(
                            labelText: 'Chọn trạng thái mới',
                            border: OutlineInputBorder()
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () => _updateStatus(provider, booking.id),
                      child: const Text('Cập nhật'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15)
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(ThemeData theme, String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: isTotal
                  ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)
                  : theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}