// final_project/lib/features/admin/screens/coupons/coupon_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'create_edit_coupon_screen.dart';
import 'coupon_detail_screen.dart';
import 'dart:ui'; // For ImageFilter
import 'package:intl/intl.dart';

const double kAdminContentMaxWidth = 900.0;

class CouponListScreen extends StatefulWidget {
  const CouponListScreen({super.key});
  static const String routeName = '/admin-coupon-list';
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
              couponProvider.errorLoadingCoupons ?? "An error occurred.",
              style: TextStyle(color: theme.colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _refreshCoupons, child: const Text("Retry"))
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
              Text("Total coupons: ${couponProvider.coupons.length}", style: theme.textTheme.titleSmall),
            ],
          ),
        ),
        if (couponProvider.isLoadingCoupons && couponProvider.coupons.isEmpty)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (couponProvider.errorLoadingCoupons != null && couponProvider.coupons.isEmpty)
          Expanded(child: errorLoadingWidget)
        else if (couponProvider.coupons.isEmpty)
            const Expanded(child: Center(child: Text("No coupons available yet.")))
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
                          Text('Value: ${coupon.valueFormatted}', style: theme.textTheme.bodyMedium),
                          Text('Description: ${coupon.description ?? "No description"}', style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Used: ${coupon.timesUsed} / ${coupon.maxUses}', style: theme.textTheme.bodySmall),
                          Text('Created: ${coupon.createdAtFormatted}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                          Text('Active: ${coupon.isActive ? "Yes" : "No"}', style: theme.textTheme.bodySmall?.copyWith(color: coupon.isActive ? Colors.green : Colors.red)),
                          if(coupon.expiryDate != null) Text('Expires: ${DateFormat('MM/dd/yyyy').format(coupon.expiryDate!)}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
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
        label: const Text('Create Coupon'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
    );
  }
}