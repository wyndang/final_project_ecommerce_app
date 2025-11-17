// lib/features/admin/screens/dashboards/advanced_dashboard_content.dart (MODIFIED FOR BOOKINGS/TOURS)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:final_project/features/admin/providers/admin_dashboard_provider.dart';
import 'dart:math' as math;
import 'dart:developer' as developer;

class AdvancedDashboardContent extends StatefulWidget {
  const AdvancedDashboardContent({super.key});

  @override
  State<AdvancedDashboardContent> createState() => _AdvancedDashboardContentState();
}

class _AdvancedDashboardContentState extends State<AdvancedDashboardContent> {
  // Max width constraint for the main content of this dashboard
  final double _maxDashboardContentWidth = 900.0;

  @override
  void initState() {
    super.initState();
    // Provider handles fetching on init or when period changes
  }

  Future<void> _showCustomDateRangePicker(BuildContext context) async {
    final provider = Provider.of<AdminDashboardProvider>(context, listen: false);
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)), // Allow selecting up to today
      initialDateRange: provider.customDateRangeAdv ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)), // Default to last 7 days
            end: DateTime.now(),
          ),
      locale: const Locale('en', 'US'),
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
      // Once user selects, set the dateRange and filterType
      provider.setAdvancedFilterDetails(dateRange: picked);
    }
  }

  Widget _buildPeriodSelector(BuildContext context, AdminDashboardProvider provider, ThemeData theme) {
    final currentYear = DateTime.now().year;
    final years = List<int>.generate(currentYear - 2020 + 1, (i) => 2020 + i).reversed.toList();
    final months = List<int>.generate(12, (i) => i + 1);
    final quarters = List<int>.generate(4, (i) => i + 1);
    final weeksInMonth = List<int>.generate(4, (i) => i + 1); // Week 1-4 in a month

    String getFilterTypeDisplay(AdvancedFilterType type) {
      switch (type) {
        case AdvancedFilterType.weekMonthYear: return 'Week - Month - Year';
        case AdvancedFilterType.monthYear: return 'Month - Year';
        case AdvancedFilterType.quarterYear: return 'Quarter - Year';
        case AdvancedFilterType.yearOnly: return 'By Year';
        case AdvancedFilterType.dateRange: return 'Custom Date Range';
      }
    }

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Select Analysis Period:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            // Main filter type dropdown
            DropdownButtonFormField<AdvancedFilterType>(
              value: provider.selectedFilterType,
              decoration: InputDecoration(
                labelText: 'Filter Type',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                isDense: true,
              ),
              items: AdvancedFilterType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(getFilterTypeDisplay(type), style: const TextStyle(fontSize: 13)),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  provider.setAdvancedFilterType(value);
                }
              },
            ),
            const SizedBox(height: 12),

            // Secondary selection fields, displayed in a row
            if (provider.selectedFilterType != AdvancedFilterType.dateRange)
              Wrap( // Use Wrap to allow dropdowns to wrap to the next line if space is insufficient
                spacing: 10.0, // Horizontal space between dropdowns
                runSpacing: 10.0, // Vertical space if they wrap
                children: [
                  // Year selector (always shown unless dateRange)
                  SizedBox(
                    width: 120, // Fixed width for easier layout
                    child: DropdownButtonFormField<int>(
                      value: provider.selectedYearAdv,
                      decoration: InputDecoration(labelText: 'Year', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: years.map((year) => DropdownMenuItem(value: year, child: Text(year.toString()))).toList(),
                      onChanged: (value) {
                        if (value != null) provider.setAdvancedFilterDetails(year: value);
                      },
                    ),
                  ),

                  // Quarter selector (for quarterYear filterType)
                  if (provider.selectedFilterType == AdvancedFilterType.quarterYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedQuarterAdv,
                        decoration: InputDecoration(labelText: 'Quarter', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: quarters.map((q) => DropdownMenuItem(value: q, child: Text('Q$q'))).toList(),
                        onChanged: (value) {
                          if (value != null) provider.setAdvancedFilterDetails(quarter: value);
                        },
                      ),
                    ),

                  // Month selector (for monthYear or weekMonthYear filterType)
                  if (provider.selectedFilterType == AdvancedFilterType.monthYear ||
                      provider.selectedFilterType == AdvancedFilterType.weekMonthYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedMonthAdv,
                        decoration: InputDecoration(labelText: 'Month', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: months.map((m) => DropdownMenuItem(value: m, child: Text('Month $m'))).toList(),
                        onChanged: (value) {
                          if (value != null) provider.setAdvancedFilterDetails(month: value);
                        },
                      ),
                    ),

                  // Display Quarter (read-only) when weekMonthYear is selected and a month is chosen
                  if (provider.selectedFilterType == AdvancedFilterType.weekMonthYear && provider.selectedMonthAdv != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 18.0, left: 5), // Align with Dropdown
                      child: Text(
                        '(Q${((provider.selectedMonthAdv! - 1) / 3).floor() + 1})',
                        style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                      ),
                    ),

                  // Week in month selector (for weekMonthYear filterType)
                  if (provider.selectedFilterType == AdvancedFilterType.weekMonthYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedWeekInMonthAdv,
                        decoration: InputDecoration(labelText: 'Week', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: weeksInMonth.map((w) => DropdownMenuItem(value: w, child: Text('Week $w'))).toList(),
                        onChanged: (value) {
                          if (value != null) provider.setAdvancedFilterDetails(weekInMonth: value);
                        },
                      ),
                    ),
                ],
              ),

            if (provider.selectedFilterType == AdvancedFilterType.dateRange)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    provider.customDateRangeAdv != null
                        ? '${DateFormat('MM/dd/yy', 'en_US').format(provider.customDateRangeAdv!.start)} - ${DateFormat('MM/dd/yy', 'en_US').format(provider.customDateRangeAdv!.end)}'
                        : 'Select Date Range',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  onPressed: () => _showCustomDateRangePicker(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                    backgroundColor: theme.colorScheme.surfaceVariant,
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(ThemeData theme, String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal:16.0, vertical: 20.0),
        child: Row(
          children: [
            Icon(icon, size: 32, color: color.withOpacity(0.9)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7), fontSize:11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(ThemeData theme, List<TimeSeriesData> data, String titleSuffix, Color barColor, {bool showCurrency = true}) {
    if (data.isEmpty) {
      return SizedBox(height: 200, child: Center(child: Text("No data available for $titleSuffix.")));
    }

    double maxY = 0;
    if (data.isNotEmpty) {
      maxY = data.map((d) => d.value).reduce(math.max);
    }
    if (maxY == 0) maxY = 10; // To prevent a flat chart if all values are 0

    return AspectRatio(
      aspectRatio: 2.2,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) => theme.colorScheme.primary.withOpacity(0.85),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= data.length) return null;
                final item = data[groupIndex];
                final valueStr = showCurrency
                    ? NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 0).format(item.value)
                    : NumberFormat('#,##0').format(item.value);
                return BarTooltipItem(
                  '${DateFormat('MM/dd/yy', 'en_US').format(item.time)}\n',
                  TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.bold, fontSize: 11),
                  children: [TextSpan(text: valueStr, style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 10))],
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
                  if (index >= 0 && index < data.length) {
                    String label;
                    final currentFilterType = Provider.of<AdminDashboardProvider>(context, listen:false).selectedFilterType;
                    final time = data[index].time;
                    if (currentFilterType == AdvancedFilterType.yearOnly) label = DateFormat('MMM', 'en_US').format(time); // Month
                    else if (currentFilterType == AdvancedFilterType.quarterYear) label = 'M${time.month}'; // Month in quarter
                    else if (currentFilterType == AdvancedFilterType.monthYear) label = DateFormat('d').format(time); // Day in month
                    else if (currentFilterType == AdvancedFilterType.weekMonthYear) label = DateFormat.E('en_US').format(time); // Day of week
                    else label = DateFormat('MM/dd').format(time);

                    return Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(label, style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurface.withOpacity(0.7))),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 28,
                interval: math.max(1, (data.length / (MediaQuery.of(context).size.width > 600 ? 10 : 5) ).floorToDouble()), // Reduce the number of visible labels
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 45,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == meta.min && meta.appliedInterval > 0) return Container();
                  return Text(
                    showCurrency
                        ? NumberFormat.compactCurrency(locale: 'en_US', symbol: '', decimalDigits: 0).format(value.round())
                        : NumberFormat.compact().format(value.round()),
                    style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  );
                },
                interval: (maxY * 1.2 / 5).ceilToDouble().clamp(1, double.infinity), // About 5 horizontal grid lines
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: data.asMap().entries.map((entry) {
            return BarChartGroupData(
              x: entry.key,
              barRods: [
                BarChartRodData(
                  toY: entry.value.value,
                  color: barColor.withOpacity(0.8),
                  width: 12,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(3), topRight: Radius.circular(3)),
                )
              ],
            );
          }).toList(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: (maxY * 1.2 / 5).ceilToDouble().clamp(1, double.infinity),
            getDrawingHorizontalLine: (value) => FlLine(color: theme.dividerColor.withOpacity(0.1), strokeWidth: 1),
          ),
        ),
      ),
    );
  }

  // _buildCategoryPieChart logic remains functional for CategorySalesData
  Widget _buildCategoryPieChart(ThemeData theme, List<CategorySalesData> data) {
    if (data.isEmpty) return const SizedBox(height: 250, child: Center(child: Text("No category revenue data available.")));
    double totalRevenueAllCategories = data.fold(0, (sum, item) => sum + item.revenue);
    List<PieChartSectionData> sections = [];
    List<Widget> legendWidgets = [];
    final List<Color> pieColors = [
      Colors.blue.shade300, Colors.green.shade300, Colors.orange.shade300, Colors.purple.shade300,
      Colors.red.shade300, Colors.teal.shade300, Colors.pink.shade300, Colors.amber.shade300,
    ];
    double otherRevenue = 0; int maxDisplayCategories = 5;
    for (int i = 0; i < data.length; i++) {
      final item = data[i]; final color = pieColors[i % pieColors.length];
      if (i < maxDisplayCategories && item.revenue > 0) {
        final percentage = totalRevenueAllCategories > 0 ? (item.revenue / totalRevenueAllCategories) * 100 : 0;
        sections.add(PieChartSectionData(
          color: color, value: item.revenue, title: '${percentage.toStringAsFixed(0)}%', radius: 70,
          titleStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.9), shadows: [Shadow(color: Colors.black.withOpacity(0.5), blurRadius: 2)]),
          showTitle: percentage > 3,
        ));
        legendWidgets.add(_buildLegendItem(theme, item.categoryName, color, item.revenue, totalRevenueAllCategories));
      } else if (item.revenue > 0) otherRevenue += item.revenue;
    }
    if (otherRevenue > 0) {
      final percentage = totalRevenueAllCategories > 0 ? (otherRevenue / totalRevenueAllCategories) * 100 : 0;
      sections.add(PieChartSectionData(
        color: Colors.grey.shade400, value: otherRevenue, title: '${percentage.toStringAsFixed(0)}%', radius: 70,
        titleStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.7), shadows: [Shadow(color: Colors.white.withOpacity(0.3), blurRadius: 1)]),
        showTitle: percentage > 3,
      ));
      legendWidgets.add(_buildLegendItem(theme, "Others", Colors.grey.shade400, otherRevenue, totalRevenueAllCategories));
    }
    if (sections.isEmpty) return const SizedBox(height: 250, child: Center(child: Text("No revenue by product category.")));
    return Column(
      children: [
        SizedBox( // Constrain PieChart height
          height: 200,
          child: PieChart(PieChartData(
            sectionsSpace: 2, centerSpaceRadius: 40, sections: sections,
            pieTouchData: PieTouchData(touchCallback: (event, response) {}),
          )),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12.0, runSpacing: 6.0, alignment: WrapAlignment.center, children: legendWidgets),
      ],
    );
  }

  Widget _buildLegendItem(ThemeData theme, String name, Color color, double revenue, double totalRevenue) {
    final percentage = totalRevenue > 0 ? (revenue / totalRevenue) * 100 : 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text('$name (${percentage.toStringAsFixed(1)}%)', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
    ]);
  }

  Widget _buildChartCard(ThemeData theme, String title, Widget chartWidget, AdminDashboardProvider provider) {
    bool isLoadingChartData = false;
    // --- MODIFIED loading logic to match new state names ---
    if (title.contains("Revenue")) isLoadingChartData = provider.revenueOverTime.isEmpty;
    else if (title.contains("Booking")) isLoadingChartData = provider.bookingsOverTime.isEmpty;
    else if (title.contains("People Booked")) isLoadingChartData = provider.peopleBookedOverTime.isEmpty;
    else if (title.contains("Category")) isLoadingChartData = provider.categorySalesBreakdown.isEmpty;
    // --- END MODIFIED ---

    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 16.5)),
              const SizedBox(height: 16),
              if (provider.isLoadingAdvanced && isLoadingChartData)
                const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
              else
                chartWidget,
            ],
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
        return RefreshIndicator(
          onRefresh: () => provider.fetchAdvancedDashboardDataClientSide(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: _maxDashboardContentWidth),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Advanced Analytics (Bookings & Tours)', // Modified title
                      style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 16),
                    _buildPeriodSelector(context, provider, theme),
                    const SizedBox(height: 20),

                    if (provider.isLoadingAdvanced && provider.advancedSummary == null)
                      const Center(child: Padding(padding: EdgeInsets.all(32.0), child:CircularProgressIndicator()))
                    else if (provider.errorAdvanced != null && provider.advancedSummary == null)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Icon(Icons.error_outline, color: theme.colorScheme.error, size: 30),
                              const SizedBox(height: 8),
                              Text("Error loading advanced data: ${provider.errorAdvanced}", textAlign: TextAlign.center),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () => provider.fetchAdvancedDashboardDataClientSide(),
                                child: const Text("Retry"),
                              )
                            ],
                          ),
                        ),
                      )
                    else if (provider.advancedSummary != null)
                        LayoutBuilder(
                            builder: (context, constraints) {
                              int crossAxisCount = 1;
                              if (constraints.maxWidth > 800) crossAxisCount = 3;
                              else if (constraints.maxWidth > 550) crossAxisCount = 2;
                              double childAspectRatio = (constraints.maxWidth / crossAxisCount) / (100);

                              // --- MODIFIED Stat Cards ---
                              final summary = provider.advancedSummary!;
                              final totalRevenue = summary['totalRevenue'] ?? 0.0;
                              final totalBookings = summary['totalBookings'] ?? 0; // Modified key
                              final totalPeopleBooked = summary['totalPeopleBooked'] ?? 0; // Modified key

                              return GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: crossAxisCount,
                                childAspectRatio: childAspectRatio.clamp(2.2, 3.5),
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                children: [
                                  _buildStatCard(theme, 'Total Revenue',
                                      NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits:0).format(totalRevenue),
                                      Icons.trending_up_rounded, Colors.green.shade400),
                                  _buildStatCard(theme, 'Number of Bookings', // Modified title
                                      NumberFormat.decimalPattern('en_US').format(totalBookings),
                                      Icons.luggage_outlined, // Modified icon
                                      Colors.orange.shade400),
                                  _buildStatCard(theme, 'People Booked', // Modified title
                                      NumberFormat.decimalPattern('en_US').format(totalPeopleBooked),
                                      Icons.group_outlined, // Modified icon
                                      Colors.teal.shade400),
                                ],
                              );
                            }
                        ),
                    const SizedBox(height: 24),

                    // --- MODIFIED Chart Cards and data source ---
                    _buildChartCard(theme, "Revenue Chart", _buildBarChart(theme, provider.revenueOverTime, "Revenue", Colors.green.shade300), provider),
                    _buildChartCard(theme, "Booking Count Chart", _buildBarChart(theme, provider.bookingsOverTime, "Bookings", Colors.orange.shade300, showCurrency: false), provider), // Modified title and data source
                    _buildChartCard(theme, "People Booked Chart", _buildBarChart(theme, provider.peopleBookedOverTime, "People", Colors.teal.shade300, showCurrency: false), provider), // Modified title and data source
                    _buildChartCard(theme, "Revenue by Tour Category", _buildCategoryPieChart(theme, provider.categorySalesBreakdown), provider), // Modified title
                    // --- END MODIFIED Chart Cards ---

                    const SizedBox(height: 30),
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