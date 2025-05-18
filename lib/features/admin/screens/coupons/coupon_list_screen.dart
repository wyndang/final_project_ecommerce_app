// final_project/lib/features/admin/screens/coupons/coupon_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'create_edit_coupon_screen.dart';
import 'coupon_detail_screen.dart';
import 'dart:ui'; // For ImageFilter
import 'package:intl/intl.dart'; // <<<<<<<<<<<<<<<<<<<<<<<<<<<<<< ADD THIS IMPORT

// Assuming you have this constant defined, e.g., in a utils/constants.dart or define it here
const double kAdminContentMaxWidth = 900.0;
// const double kAdminPopupFormMaxWidthPercentage = 0.85; // Not strictly needed here, form has its own max width
// const double kAdminPopupFormMaxHeightPercentage = 0.9; // Not strictly needed here

class CouponListScreen extends StatefulWidget {
  const CouponListScreen({super.key});

  @override
  State<CouponListScreen> createState() => _CouponListScreenState();
}

class _CouponListScreenState extends State<CouponListScreen> {
  bool _isCreatingCoupon = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminCouponProvider>(context, listen: false).fetchCoupons(refresh: true);
    });
  }

  Future<void> _refreshCoupons() async {
    await Provider.of<AdminCouponProvider>(context, listen: false).fetchCoupons(refresh: true);
  }

  void _toggleCreateCouponFormVisibility() {
    setState(() {
      _isCreatingCoupon = !_isCreatingCoupon;
    });
  }

  void _onCouponCreatedSuccessfully() {
    _refreshCoupons();
    _toggleCreateCouponFormVisibility();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final couponProvider = Provider.of<AdminCouponProvider>(context);

    Widget errorLoadingWidget = Center( // Define the error UI once
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
            const SizedBox(height: 8),
            Text(
              couponProvider.errorLoadingCoupons ?? "Đã có lỗi xảy ra.",
              style: TextStyle(color: theme.colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _refreshCoupons, child: const Text("Thử lại"))
          ],
        ),
      ),
    );

    Widget mainContent = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Tổng số mã: ${couponProvider.coupons.length}", style: theme.textTheme.titleSmall),
            ],
          ),
        ),
        if (couponProvider.isLoadingCoupons && couponProvider.coupons.isEmpty)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (couponProvider.errorLoadingCoupons != null && couponProvider.coupons.isEmpty)
          Expanded(child: errorLoadingWidget) // <<<<<<<<<<<<<<<<<<<<<<<<<<<<<< FIXED: Use the defined widget
        else if (couponProvider.coupons.isEmpty)
            const Expanded(child: Center(child: Text("Chưa có mã giảm giá nào.")))
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 80), // Padding for FAB
                itemCount: couponProvider.coupons.length,
                itemBuilder: (context, index) {
                  final coupon = couponProvider.coupons[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      title: Text(coupon.code, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Giá trị: ${coupon.valueFormatted}', style: theme.textTheme.bodyMedium),
                          Text('Mô tả: ${coupon.description ?? "Không có mô tả"}', style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Đã dùng: ${coupon.timesUsed} / ${coupon.maxUses}', style: theme.textTheme.bodySmall),
                          Text('Ngày tạo: ${coupon.createdAtFormatted}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                          Text('Hiệu lực: ${coupon.isActive ? "Còn" : "Không"}', style: theme.textTheme.bodySmall?.copyWith(color: coupon.isActive ? Colors.green : Colors.red)),
                          if(coupon.expiryDate != null) Text('Hết hạn: ${DateFormat('dd/MM/yyyy').format(coupon.expiryDate!)}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                        ],
                      ),
                      trailing: Icon(
                        coupon.isStillValid ? Icons.check_circle_outline : Icons.cancel_outlined,
                        color: coupon.isStillValid ? Colors.green.shade600 : theme.colorScheme.error,
                        size: 22,
                      ),
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => CouponDetailScreen(couponId: coupon.id),
                        ));
                      },
                    ),
                  );
                },
              ),
            ),
      ],
    );

    return Scaffold(
      // Assuming AppBar is handled by AdminLayoutScreen or a parent navigator
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kAdminContentMaxWidth),
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: _refreshCoupons,
                child: mainContent,
              ),
              if (_isCreatingCoupon)
                GestureDetector(
                  onTap: _toggleCreateCouponFormVisibility,
                  child: Container(
                    color: Colors.black.withOpacity(0.6), // Dimmed background
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 20.0),
                          child: GestureDetector(
                            onTap: () {}, // Prevent closing when tapping inside form
                            child: CreateCouponForm(
                              onCouponCreated: _onCouponCreatedSuccessfully,
                              onCancel: _toggleCreateCouponFormVisibility,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _toggleCreateCouponFormVisibility,
        icon: const Icon(Icons.add),
        label: const Text('Tạo Mã Mới'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
    );
  }
}