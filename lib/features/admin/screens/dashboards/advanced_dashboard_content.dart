// lib/features/admin/screens/dashboards/advanced_dashboard_content.dart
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
  // Giới hạn chiều rộng tối đa cho nội dung chính của dashboard này
  final double _maxDashboardContentWidth = 900.0; // Bạn có thể điều chỉnh

  @override
  void initState() {
    super.initState();
    // Provider tự fetch khi khởi tạo hoặc khi period thay đổi
  }

  Future<void> _showCustomDateRangePicker(BuildContext context) async {
    final provider = Provider.of<AdminDashboardProvider>(context, listen: false);
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)), // Cho phép chọn đến hết ngày hôm nay
      initialDateRange: provider.customDateRangeAdv ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)), // Mặc định 7 ngày trước
            end: DateTime.now(),
          ),
      locale: const Locale('vi', 'VN'),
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
      // Khi người dùng chọn xong, set dateRange và filterType
      provider.setAdvancedFilterDetails(dateRange: picked);
    }
  }

  Widget _buildPeriodSelector(BuildContext context, AdminDashboardProvider provider, ThemeData theme) {
    final currentYear = DateTime.now().year;
    final years = List<int>.generate(currentYear - 2020 + 1, (i) => 2020 + i).reversed.toList();
    final months = List<int>.generate(12, (i) => i + 1);
    final quarters = List<int>.generate(4, (i) => i + 1);
    final weeksInMonth = List<int>.generate(4, (i) => i + 1); // Tuần 1-4 trong tháng

    String getFilterTypeDisplay(AdvancedFilterType type) {
      switch (type) {
        case AdvancedFilterType.weekMonthYear: return 'Tuần - Tháng - Năm';
        case AdvancedFilterType.monthYear: return 'Tháng - Năm';
        case AdvancedFilterType.quarterYear: return 'Quý - Năm';
        case AdvancedFilterType.yearOnly: return 'Theo Năm';
        case AdvancedFilterType.dateRange: return 'Khoảng Ngày Tùy Chọn';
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
            Text("Chọn Khoảng Thời Gian Phân Tích:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            // Dropdown chọn kiểu lọc chính
            DropdownButtonFormField<AdvancedFilterType>(
              value: provider.selectedFilterType,
              decoration: InputDecoration(
                labelText: 'Kiểu Lọc',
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

            // Các ô chọn phụ, hiển thị theo hàng ngang
            if (provider.selectedFilterType != AdvancedFilterType.dateRange)
              Wrap( // Sử dụng Wrap để các Dropdown tự xuống hàng nếu không đủ chỗ
                spacing: 10.0, // Khoảng cách ngang giữa các Dropdown
                runSpacing: 10.0, // Khoảng cách dọc nếu xuống hàng
                children: [
                  // Ô chọn Năm (luôn hiển thị trừ khi là dateRange)
                  SizedBox(
                    width: 120, // Độ rộng cố định cho dễ sắp xếp
                    child: DropdownButtonFormField<int>(
                      value: provider.selectedYearAdv,
                      decoration: InputDecoration(labelText: 'Năm', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: years.map((year) => DropdownMenuItem(value: year, child: Text(year.toString()))).toList(),
                      onChanged: (value) {
                        if (value != null) provider.setAdvancedFilterDetails(year: value);
                      },
                    ),
                  ),

                  // Ô chọn Quý (khi filterType là quarterYear)
                  if (provider.selectedFilterType == AdvancedFilterType.quarterYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedQuarterAdv,
                        decoration: InputDecoration(labelText: 'Quý', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: quarters.map((q) => DropdownMenuItem(value: q, child: Text('Quý $q'))).toList(),
                        onChanged: (value) {
                          if (value != null) provider.setAdvancedFilterDetails(quarter: value);
                        },
                      ),
                    ),

                  // Ô chọn Tháng (khi filterType là monthYear hoặc weekMonthYear)
                  if (provider.selectedFilterType == AdvancedFilterType.monthYear ||
                      provider.selectedFilterType == AdvancedFilterType.weekMonthYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedMonthAdv,
                        decoration: InputDecoration(labelText: 'Tháng', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: months.map((m) => DropdownMenuItem(value: m, child: Text('Tháng $m'))).toList(),
                        onChanged: (value) {
                          if (value != null) provider.setAdvancedFilterDetails(month: value);
                        },
                      ),
                    ),

                  // Hiển thị Quý (read-only) khi chọn Tuần-Tháng-Năm và đã chọn tháng
                  if (provider.selectedFilterType == AdvancedFilterType.weekMonthYear && provider.selectedMonthAdv != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 18.0, left: 5), // Căn chỉnh với Dropdown
                      child: Text(
                        '(Quý ${((provider.selectedMonthAdv! - 1) / 3).floor() + 1})',
                        style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                      ),
                    ),

                  // Ô chọn Tuần trong tháng (khi filterType là weekMonthYear)
                  if (provider.selectedFilterType == AdvancedFilterType.weekMonthYear)
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<int>(
                        value: provider.selectedWeekInMonthAdv,
                        decoration: InputDecoration(labelText: 'Tuần', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                        items: weeksInMonth.map((w) => DropdownMenuItem(value: w, child: Text('Tuần $w'))).toList(),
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
                        ? '${DateFormat('dd/MM/yy', 'vi_VN').format(provider.customDateRangeAdv!.start)} - ${DateFormat('dd/MM/yy', 'vi_VN').format(provider.customDateRangeAdv!.end)}'
                        : 'Chọn Khoảng Ngày',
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

  // --- Các hàm _buildStatCard, _buildCategoryPieChart, _buildChartCard GIỮ NGUYÊN ---
  // --- Chỉ thay đổi _buildLineChart thành _buildBarChart ---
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
      return SizedBox(height: 200, child: Center(child: Text("Không có dữ liệu cho $titleSuffix.")));
    }

    double maxY = 0;
    if (data.isNotEmpty) {
      maxY = data.map((d) => d.value).reduce(math.max);
    }
    if (maxY == 0) maxY = 10; // Để biểu đồ không bị phẳng nếu tất cả giá trị là 0


    return AspectRatio(
      aspectRatio: 2.2, // Làm cho biểu đồ "ngắn lại" về chiều ngang hơn so với LineChart
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.2, // Thêm chút padding ở trên
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) => theme.colorScheme.primary.withOpacity(0.85),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= data.length) return null;
                final item = data[groupIndex];
                final valueStr = showCurrency
                    ? NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(item.value)
                    : NumberFormat('#,##0').format(item.value);
                return BarTooltipItem(
                  '${DateFormat('dd/MM/yy', 'vi_VN').format(item.time)}\n',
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
                    if (currentFilterType == AdvancedFilterType.yearOnly) label = DateFormat('MMM', 'vi_VN').format(time); // Tháng
                    else if (currentFilterType == AdvancedFilterType.quarterYear) label = 'T${time.month}'; // Tháng trong quý
                    else if (currentFilterType == AdvancedFilterType.monthYear) label = DateFormat('d', 'vi_VN').format(time); // Ngày trong tháng
                    else if (currentFilterType == AdvancedFilterType.weekMonthYear) label = DateFormat.E('vi_VN').format(time); // Thứ trong tuần
                    else label = DateFormat('dd/MM', 'vi_VN').format(time);

                    return Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(label, style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurface.withOpacity(0.7))),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 28,
                interval: math.max(1, (data.length / (MediaQuery.of(context).size.width > 600 ? 10 : 5) ).floorToDouble()), // Giảm số lượng nhãn hiển thị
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
                        ? NumberFormat.compactCurrency(locale: 'vi_VN', symbol: '', decimalDigits: 0).format(value.round())
                        : NumberFormat.compact().format(value.round()),
                    style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  );
                },
                interval: (maxY * 1.2 / 5).ceilToDouble().clamp(1, double.infinity), // Khoảng 5 dòng kẻ ngang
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
                  width: 12, // Giảm độ rộng cột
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

  Widget _buildCategoryPieChart(ThemeData theme, List<CategorySalesData> data) {
    // Giữ nguyên như trước
    if (data.isEmpty) return const SizedBox(height: 250, child: Center(child: Text("Không có dữ liệu doanh thu theo loại.")));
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
          color: color, value: item.revenue, title: '${percentage.toStringAsFixed(0)}%', radius: 70, // Giảm radius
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
      legendWidgets.add(_buildLegendItem(theme, "Loại khác", Colors.grey.shade400, otherRevenue, totalRevenueAllCategories));
    }
    if (sections.isEmpty) return const SizedBox(height: 250, child: Center(child: Text("Không có doanh thu theo loại sản phẩm.")));
    return Column(
      children: [
        SizedBox( // Giới hạn chiều cao của PieChart
          height: 200,
          child: PieChart(PieChartData(
            sectionsSpace: 2, centerSpaceRadius: 40, sections: sections, // Giảm centerSpaceRadius
            pieTouchData: PieTouchData(touchCallback: (event, response) {}),
          )),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12.0, runSpacing: 6.0, alignment: WrapAlignment.center, children: legendWidgets),
      ],
    );
  }

  Widget _buildLegendItem(ThemeData theme, String name, Color color, double revenue, double totalRevenue) {
    // Giữ nguyên như trước
    final percentage = totalRevenue > 0 ? (revenue / totalRevenue) * 100 : 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text('$name (${percentage.toStringAsFixed(1)}%)', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
    ]);
  }

  Widget _buildChartCard(ThemeData theme, String title, Widget chartWidget, AdminDashboardProvider provider) {
    // Giữ nguyên như trước
    bool isLoadingChartData = false;
    if (title.contains("Doanh Thu")) isLoadingChartData = provider.revenueOverTime.isEmpty;
    else if (title.contains("Đơn Hàng")) isLoadingChartData = provider.ordersOverTime.isEmpty;
    else if (title.contains("Sản Phẩm Bán Ra")) isLoadingChartData = provider.productsSoldOverTime.isEmpty;
    else if (title.contains("Loại Sản Phẩm")) isLoadingChartData = provider.categorySalesBreakdown.isEmpty;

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
            child: Center( // Center toàn bộ nội dung
              child: Container(
                constraints: BoxConstraints(maxWidth: _maxDashboardContentWidth), // Giới hạn chiều rộng
                padding: const EdgeInsets.all(16.0), // Padding chung
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phân tích Nâng cao',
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
                              Text("Lỗi tải dữ liệu nâng cao: ${provider.errorAdvanced}", textAlign: TextAlign.center),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () => provider.fetchAdvancedDashboardDataClientSide(),
                                child: const Text("Thử lại"),
                              )
                            ],
                          ),
                        ),
                      )
                    else if (provider.advancedSummary != null)
                        LayoutBuilder( // Sử dụng LayoutBuilder để quyết định số cột
                            builder: (context, constraints) {
                              int crossAxisCount = 1;
                              if (constraints.maxWidth > 800) crossAxisCount = 3;
                              else if (constraints.maxWidth > 550) crossAxisCount = 2;
                              double childAspectRatio = (constraints.maxWidth / crossAxisCount) / (100); // Điều chỉnh chiều cao card

                              return GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: crossAxisCount,
                                childAspectRatio: childAspectRatio.clamp(2.2, 3.5), // Giới hạn tỷ lệ
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                children: [
                                  _buildStatCard(theme, 'Tổng Doanh Thu',
                                      NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits:0).format(provider.advancedSummary!['totalRevenue'] ?? 0.0),
                                      Icons.trending_up_rounded, Colors.green.shade400),
                                  _buildStatCard(theme, 'Số Đơn Hàng',
                                      NumberFormat.decimalPattern('vi_VN').format(provider.advancedSummary!['totalOrders'] ?? 0),
                                      Icons.shopping_bag_outlined, Colors.orange.shade400),
                                  _buildStatCard(theme, 'Sản phẩm đã bán',
                                      NumberFormat.decimalPattern('vi_VN').format(provider.advancedSummary!['totalProductsSold'] ?? 0),
                                      Icons.inventory_2_outlined, Colors.teal.shade400),
                                ],
                              );
                            }
                        ),
                    const SizedBox(height: 24),

                    _buildChartCard(theme, "Biểu đồ Doanh Thu", _buildBarChart(theme, provider.revenueOverTime, "Doanh Thu", Colors.green.shade300), provider),
                    _buildChartCard(theme, "Biểu đồ Số Lượng Đơn Hàng", _buildBarChart(theme, provider.ordersOverTime, "Số đơn", Colors.orange.shade300, showCurrency: false), provider),
                    _buildChartCard(theme, "Biểu đồ Số Sản Phẩm Bán Ra", _buildBarChart(theme, provider.productsSoldOverTime, "Số sản phẩm", Colors.teal.shade300, showCurrency: false), provider),
                    _buildChartCard(theme, "Doanh Thu Theo Loại Sản Phẩm", _buildCategoryPieChart(theme, provider.categorySalesBreakdown), provider),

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
