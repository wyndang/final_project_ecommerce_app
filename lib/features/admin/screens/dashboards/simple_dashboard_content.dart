// lib/features/admin/screens/dashboards/simple_dashboard_content.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_dashboard_provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart'; // Assuming you might use charts
import 'dart:math' as math;

class SimpleDashboardContent extends StatefulWidget {
  const SimpleDashboardContent({super.key});

  @override
  State<SimpleDashboardContent> createState() => _SimpleDashboardContentState();
}

class _SimpleDashboardContentState extends State<SimpleDashboardContent> {
  final double _maxDashboardContentWidth = 950.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AdminDashboardProvider>(context, listen: false);
      // Fetch data if it hasn't been fetched or if simpleMetrics is null
      if (provider.simpleMetrics == null && !provider.isLoadingSimple) {
        provider.fetchSimpleDashboardMetricsClientSide();
      }
    });
  }

  Widget _buildKpiCard(
      BuildContext context, {
        required String title,
        required String value,
        required IconData icon,
        Color? iconColor,
        String? note,
        VoidCallback? onTap, // Optional: for navigation or action
      }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell( // Make card tappable if onTap is provided
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // Distribute space
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded( // Allow title to wrap if too long
                    child: Text(
                      title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.8),
                        fontSize: 11.5,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding( // Add padding to icon if it feels too close to edge
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Icon(icon, size: 28, color: iconColor ?? theme.colorScheme.primary),
                  ),
                ],
              ),
              // MODIFICATION START: Wrap 'value' Text with Flexible and add overflow handling
              Flexible( // Use Flexible to allow this Text to take available space and shrink if needed
                child: Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 22, // Slightly reduced for better fit
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 2, // Example: Allow up to 2 lines for value
                  overflow: TextOverflow.ellipsis, // Handle overflow for value
                ),
              ),
              // MODIFICATION END
              if (note != null && note.isNotEmpty)
                Padding( // Add padding to note
                  padding: const EdgeInsets.only(top: 4.0),
                  // MODIFICATION START: Add overflow handling for 'note'
                  child: Text(
                    note,
                    style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        color: theme.colorScheme.onSurface.withOpacity(0.6)),
                    maxLines: 2, // Example: Allow up to 2 lines for note
                    overflow: TextOverflow.ellipsis, // Handle overflow for note
                  ),
                  // MODIFICATION END
                )
              else
                const SizedBox(height: 12), // Placeholder if no note, to maintain similar card height
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopSellingProductsChart(List<ProductSalesData> products, ThemeData theme) {
    if (products.isEmpty) {
      return const Center(child: Text("Không có dữ liệu sản phẩm bán chạy."));
    }

    final displayProducts = products.take(5).toList();
    double chartAspectRatio = 1.6; // Adjusted for potentially better height

    return AspectRatio(
      aspectRatio: chartAspectRatio,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: displayProducts.isNotEmpty ? displayProducts.map((p) => p.quantity).reduce(math.max).toDouble() * 1.25 : 10, // Increased top padding
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) {
                return theme.colorScheme.primary.withOpacity(0.9);
              },
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= displayProducts.length) {
                  return null;
                }
                return BarTooltipItem(
                  '${displayProducts[groupIndex].productName}\n',
                  TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold, fontSize: 11),
                  children: <TextSpan>[
                    TextSpan(
                      text: NumberFormat.decimalPattern('vi_VN').format(displayProducts[groupIndex].quantity),
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const TextSpan(text: ' lượt bán', style: TextStyle(fontSize: 9)),
                  ],
                );
              },
            ),
            handleBuiltInTouches: true,
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < displayProducts.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        displayProducts[index].productName.length > 7
                            ? '${displayProducts[index].productName.substring(0, 5)}...'
                            : displayProducts[index].productName,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                          fontWeight: FontWeight.bold,
                          fontSize: 9, // Smaller font for X-axis
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 32, // Adjusted for potentially smaller font
                interval: 1,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35, // Adjusted for potentially smaller font
                interval: displayProducts.isNotEmpty ? (displayProducts.map((p) => p.quantity).reduce(math.max).toDouble() / 4).ceilToDouble().clamp(1, double.infinity) : 2,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == meta.min && meta.appliedInterval > 0) return Container(); // Avoid clutter at min/max
                  return Text(
                    NumberFormat.compact().format(value.toInt()),
                    style: TextStyle(fontSize: 8.5, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: displayProducts.asMap().entries.map((entry) {
            final index = entry.key;
            final product = entry.value;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: product.quantity.toDouble(),
                  color: theme.colorScheme.secondary.withOpacity(0.85),
                  width: 18, // Slightly wider bars if fewer items
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(5),
                    topRight: Radius.circular(5),
                  ),
                )
              ],
            );
          }).toList(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: displayProducts.isNotEmpty ? (displayProducts.map((p) => p.quantity).reduce(math.max).toDouble() / 4).ceilToDouble().clamp(1, double.infinity) : 2,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: theme.dividerColor.withOpacity(0.15), // Slightly more visible grid
                strokeWidth: 1,
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AdminDashboardProvider>(
      builder: (context, provider, child) {
        if (provider.isLoadingSimple && provider.simpleMetrics == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.errorSimple != null && provider.simpleMetrics == null) {
          return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                    const SizedBox(height: 8),
                    Text("Lỗi tải dữ liệu: ${provider.errorSimple}", textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text("Thử lại"),
                      onPressed: () => provider.fetchSimpleDashboardMetricsClientSide(),
                    )
                  ],
                ),
              )
          );
        }

        final metrics = provider.simpleMetrics ?? {};
        final totalUsers = (metrics['totalUsers'] as num?)?.toInt() ?? 0;
        final newUsers = (metrics['newUsersLast7Days'] as num?)?.toInt() ?? 0;
        final totalOrders = (metrics['totalOrders'] as num?)?.toInt() ?? 0;
        final totalRevenue = (metrics['totalRevenue'] as num?)?.toDouble() ?? 0.0;

        final List<Map<String, dynamic>> kpiData = [
          {
            'title': 'Tổng Người Dùng',
            'value': NumberFormat.compact(locale: 'vi_VN').format(totalUsers),
            'icon': Icons.people_outline,
            'color': Colors.blue.shade400
          },
          {
            'title': 'Người Dùng Mới (7 ngày)',
            'value': NumberFormat.compact(locale: 'vi_VN').format(newUsers),
            'icon': Icons.person_add_alt_1_outlined,
            'color': Colors.green.shade400
          },
          {
            'title': 'Tổng Đơn Hàng',
            'value': NumberFormat.compact(locale: 'vi_VN').format(totalOrders),
            'icon': Icons.shopping_cart_checkout_outlined,
            'color': Colors.orange.shade400
          },
          {
            'title': 'Tổng Doanh Thu',
            'value': NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(totalRevenue),
            'icon': Icons.monetization_on_outlined,
            'color': Colors.purple.shade400
          },
        ];

        return RefreshIndicator(
          onRefresh: () => provider.fetchSimpleDashboardMetricsClientSide(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: _maxDashboardContentWidth),
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tổng quan Hiệu suất Cửa hàng',
                      style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.of(context).size.width > 750 && _maxDashboardContentWidth > 750 ? 4 : 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        // IMPORTANT: Adjust this aspect ratio if cards still overflow
                        childAspectRatio: (MediaQuery.of(context).size.width > 750 && _maxDashboardContentWidth > 750 ? 1.6 : 1.4), // Example: Increased from 1.5 and 1.3
                      ),
                      itemCount: kpiData.length,
                      itemBuilder: (context, index) {
                        final data = kpiData[index];
                        return _buildKpiCard(
                          context,
                          title: data['title'],
                          value: data['value'],
                          icon: data['icon'],
                          iconColor: data['color'],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Sản phẩm Bán chạy Nhất',
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                        child: (provider.topSellingProductsList.isEmpty && !provider.isLoadingSimple)
                            ? SizedBox(height: 220, child: Center(child: Text("Chưa có dữ liệu sản phẩm bán chạy.", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)))))
                            : _buildTopSellingProductsChart(provider.topSellingProductsList, theme),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}