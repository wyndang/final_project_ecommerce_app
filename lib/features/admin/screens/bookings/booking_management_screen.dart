// lib/features/admin/screens/bookings/booking_management_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/models/appwrite_booking.dart';
import 'package:final_project/features/admin/providers/admin_booking_provider.dart';
import 'package:final_project/features/admin/screens/bookings/admin_booking_detail_screen.dart';
import 'package:intl/intl.dart';
import 'dart:math'; // Cần cho hàm min()
import 'package:final_project/features/admin/widgets/paginator.dart';

class BookingManagementScreen extends StatefulWidget {
  static const String routeName = '/admin-booking-management';
  const BookingManagementScreen({super.key});

  @override
  State<BookingManagementScreen> createState() => _BookingManagementScreenState();
}

class _BookingManagementScreenState extends State<BookingManagementScreen> {
  // Bộ lọc sẽ được cập nhật bởi UI (ví dụ: Dropdowns)
  String? statusFilter;
  String? startDate;
  String? endDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Yêu cầu Provider tải trang 0 khi màn hình được build
      Provider.of<AdminBookingProvider>(context, listen: false).fetchBookings(page: 0);
    });
  }

  // Helper an toàn để lấy ngày
  DateTime _getBookingDate(AppwriteBooking booking) {
    return DateTime.tryParse(booking.bookingDate) ?? booking.createdAt;
  }

  String _getTourName(AppwriteBooking booking) {
    return booking.tourName;
  }

  // SỬA: Cập nhật hàm này để hiển thị tất cả trạng thái
  String _getDisplayStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return 'Chờ xác nhận';
      case 'confirmed': return 'Đã xác nhận';
      case 'paid': return 'Đã thanh toán';
      case 'completed': return 'Đã hoàn thành';
      case 'cancelled': return 'Đã hủy';
      default: return status.capitalize(); // Hiển thị status lạ nếu có
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return Colors.orange;
      case 'confirmed': return Colors.blue;
      case 'paid': return Colors.green[700]!;
      case 'completed': return Colors.purple;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }


  @override
  Widget build(BuildContext context) {
    final bookingProvider = Provider.of<AdminBookingProvider>(context);
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

    final List<AppwriteBooking> bookings = bookingProvider.bookings;

    final int totalPages = (bookingProvider.totalBookings == 0)
        ? 1
        : (bookingProvider.totalBookings / bookingProvider.bookingsPerPage).ceil();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quản lý Đặt chỗ', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 20),
          // (Bạn có thể thêm thanh tìm kiếm và bộ lọc ở đây)

          Expanded(
            child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              clipBehavior: Clip.antiAlias,
              child: bookingProvider.isInitialLoading
                  ? const Center(child: CircularProgressIndicator())
              // Bọc trong Column để chứa Paginator
                  : Column(
                children: [
                  Expanded( // Làm cho DataTable co giãn
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        dataRowMinHeight: 60,
                        dataRowMaxHeight: 80,
                        columns: const [
                          DataColumn(label: Text('ID')),
                          DataColumn(label: Text('Tên Tour')),
                          DataColumn(label: Text('Ngày đi')),
                          DataColumn(label: Text('Người đặt (ID)')),
                          DataColumn(label: Text('Tổng tiền')),
                          DataColumn(label: Text('Trạng thái')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: bookings.map((booking) {
                          return DataRow(
                            cells: [
                              DataCell(Text(
                                // Cắt ID cho ngắn
                                booking.id.substring(0, min(booking.id.length, 6)) + "...",
                              )),
                              DataCell(SizedBox(width: 150, child: Text(_getTourName(booking), overflow: TextOverflow.ellipsis, maxLines: 2,))),
                              DataCell(Text(DateFormat('dd/MM/yyyy').format(_getBookingDate(booking)))),
                              DataCell(Text(
                                booking.userId.substring(0, min(booking.userId.length, 6)) + "...",
                              )),
                              DataCell(Text(formatter.format(booking.totalAmount))),
                              DataCell(
                                // Badge trạng thái
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                        color: _getStatusColor(booking.status).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: _getStatusColor(booking.status), width: 0.5)
                                    ),
                                    child: Text(
                                        _getDisplayStatus(booking.status),
                                        style: TextStyle(color: _getStatusColor(booking.status), fontWeight: FontWeight.bold)
                                    ),
                                  )
                              ),
                              DataCell(IconButton(
                                icon: const Icon(Icons.edit_note, size: 20, color: Colors.blue),
                                onPressed: () {
                                  // === SỬA LỖI ĐIỀU HƯỚNG ===
                                  // Đẩy route bằng TÊN và truyền ID (String) làm arguments
                                  Navigator.of(context).pushNamed(
                                    AdminBookingDetailScreen.routeName,
                                    arguments: booking.id, // <-- Chỉ truyền ID
                                  ).then((_) {
                                    // Tải lại dữ liệu khi quay lại từ màn hình chi tiết
                                    bookingProvider.fetchBookings(
                                      page: bookingProvider.currentPage,
                                      statusFilter: statusFilter,
                                      startDate: startDate,
                                      endDate: endDate,
                                    );
                                  });
                                },
                              )),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // Paginator ở dưới cùng
                  if (!bookingProvider.isInitialLoading)
                    Paginator(
                      currentPage: bookingProvider.currentPage,
                      totalPages: totalPages,
                      onPageChanged: (page) {
                        // Gọi provider để tải trang mới
                        bookingProvider.fetchBookings(
                          page: page,
                          statusFilter: statusFilter,
                          startDate: startDate,
                          endDate: endDate,
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Extension đơn giản để viết hoa chữ cái đầu
extension StringExtension on String {
  String capitalize() {
    if (this.isEmpty) {
      return "";
    }
    return "${this[0].toUpperCase()}${this.substring(1).toLowerCase()}";
  }
}