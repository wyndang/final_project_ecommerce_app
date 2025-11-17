// lib/features/admin/screens/dashboards/simple_dashboard_content.dart (MODIFIED FOR BOOKINGS/TOURS)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_dashboard_provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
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
        VoidCallback? onTap,
      }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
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
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Icon(icon, size: 28, color: iconColor ?? theme.colorScheme.primary),
                  ),
                ],
              ),
              Flexible(
                child: Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (note != null && note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    note,
                    style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        color: theme.colorScheme.onSurface.withOpacity(0.6)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              else
                const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // --- MODIFIED: _buildTopSellingToursChart (was _buildTopSellingProductsChart) ---
  Widget _buildTopSellingToursChart(List<TourSalesData> tours, ThemeData theme) {
    if (tours.isEmpty) {
      return const Center(child: Text("No top selling tour data available."));
    }

    final displayTours = tours.take(5).toList();
    double chartAspectRatio = 1.6;

    // We chart based on bookingsCount
    double maxBookings = displayTours.isNotEmpty ? displayTours.map((p) => p.bookingsCount).reduce(math.max).toDouble() : 10;

    return AspectRatio(
      aspectRatio: chartAspectRatio,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxBookings * 1.25,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) {
                return theme.colorScheme.primary.withOpacity(0.9);
              },
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= displayTours.length) {
                  return null;
                }
                final tour = displayTours[groupIndex];
                return BarTooltipItem(
                  '${tour.tourName}\n',
                  TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold, fontSize: 11),
                  children: <TextSpan>[
                    TextSpan(
                      text: NumberFormat.decimalPattern('en_US').format(tour.bookingsCount),
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const TextSpan(text: ' bookings', style: TextStyle(fontSize: 9)),
                    const TextSpan(text: '\n'),
                    TextSpan(
                      text: NumberFormat.decimalPattern('en_US').format(tour.peopleCount),
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary.withOpacity(0.8),
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const TextSpan(text: ' people', style: TextStyle(fontSize: 8)),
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
                  if (index >= 0 && index < displayTours.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        displayTours[index].tourName.length > 7
                            ? '${displayTours[index].tourName.substring(0, 5)}...'
                            : displayTours[index].tourName,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 32,
                interval: 1,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                interval: maxBookings > 0 ? (maxBookings / 4).ceilToDouble().clamp(1, double.infinity) : 2,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == meta.min && meta.appliedInterval > 0) return Container();
                  return Text(
                    NumberFormat.compact().format(value.toInt()),
                    style: TextStyle(fontSize: 8.5, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: displayTours.asMap().entries.map((entry) {
            final index = entry.key;
            final tour = entry.value;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: tour.bookingsCount.toDouble(),
                  color: theme.colorScheme.secondary.withOpacity(0.85),
                  width: 18,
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
            horizontalInterval: maxBookings > 0 ? (maxBookings / 4).ceilToDouble().clamp(1, double.infinity) : 2,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: theme.dividerColor.withOpacity(0.15),
                strokeWidth: 1,
              );
            },
          ),
        ),
      ),
    );
  }
  // --- END MODIFIED: _buildTopSellingToursChart ---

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
                    Text("Error loading data: ${provider.errorSimple}", textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text("Retry"),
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
        final totalBookings = (metrics['totalBookings'] as num?)?.toInt() ?? 0; // Modified variable name
        final totalRevenue = (metrics['totalRevenue'] as num?)?.toDouble() ?? 0.0;

        // --- MODIFIED KPI data titles and icons ---
        final List<Map<String, dynamic>> kpiData = [
          {
            'title': 'Total Users',
            'value': NumberFormat.compact(locale: 'en_US').format(totalUsers),
            'icon': Icons.people_outline,
            'color': Colors.blue.shade400
          },
          {
            'title': 'New Users (7 days)',
            'value': NumberFormat.compact(locale: 'en_US').format(newUsers),
            'icon': Icons.person_add_alt_1_outlined,
            'color': Colors.green.shade400
          },
          {
            'title': 'Total Bookings', // Modified title
            'value': NumberFormat.compact(locale: 'en_US').format(totalBookings),
            'icon': Icons.luggage_outlined, // Modified icon
            'color': Colors.orange.shade400
          },
          {
            'title': 'Total Revenue',
            'value': NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 0).format(totalRevenue),
            'icon': Icons.monetization_on_outlined,
            'color': Colors.purple.shade400
          },
        ];
        // --- END MODIFIED KPI data ---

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
                      'Travel Agency Performance Overview', // Modified title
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
                        childAspectRatio: (MediaQuery.of(context).size.width > 750 && _maxDashboardContentWidth > 750 ? 1.6 : 1.4),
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
                      'Top Selling Tours', // Modified title
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                        // --- MODIFIED: Use topSellingToursList and new chart function ---
                        child: (provider.topSellingToursList.isEmpty && !provider.isLoadingSimple)
                            ? SizedBox(height: 220, child: Center(child: Text("No top selling tour data yet.", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)))))
                            : _buildTopSellingToursChart(provider.topSellingToursList, theme),
                        // --- END MODIFIED ---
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