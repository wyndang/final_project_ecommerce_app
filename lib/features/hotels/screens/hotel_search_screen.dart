// lib/features/hotels/screens/hotel_search_screen.dart
import 'package:final_project/utils/dummy_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HotelSearchScreen extends StatefulWidget {
  final Function(String location, DateTime checkIn, DateTime checkOut) onSearch;

  const HotelSearchScreen({Key? key, required this.onSearch}) : super(key: key);

  @override
  _HotelSearchScreenState createState() => _HotelSearchScreenState();
}

class _HotelSearchScreenState extends State<HotelSearchScreen> {
  String? _selectedLocation;
  DateTime _checkInDate = DateTime.now();
  DateTime _checkOutDate = DateTime.now().add(Duration(days: 1));
  final List<String> _locations = ['Tất cả', ...DummyDataService.vietnamProvinces];

  Future<void> _selectDate(BuildContext context, bool isCheckIn) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isCheckIn ? _checkInDate : _checkOutDate,
      firstDate: DateTime.now().subtract(Duration(days: 1)),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor, // header background color
              onPrimary: Colors.white, // header text color
              onSurface: Colors.black, // body text color
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isCheckIn) {
          _checkInDate = picked;
          if (_checkOutDate.isBefore(_checkInDate.add(Duration(days: 1)))) {
            _checkOutDate = _checkInDate.add(Duration(days: 1));
          }
        } else {
          // Đảm bảo ngày trả phòng không sớm hơn ngày nhận phòng
          if (picked.isAfter(_checkInDate)) {
            _checkOutDate = picked;
          } else {
            // Hiển thị thông báo hoặc tự động điều chỉnh
            _checkOutDate = _checkInDate.add(Duration(days: 1));
          }
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedLocation = _locations[0];
  }

  @override
  Widget build(BuildContext context) {
    // Lấy padding tương tự như các màn hình khác
    double horizontalPadding = MediaQuery.of(context).size.width > 600 ? 100.0 : 20.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tìm kiếm khách sạn',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
          SizedBox(height: 20),
          _buildSearchForm(context),
        ],
      ),
    );
  }

  Widget _buildSearchForm(BuildContext context) {
    bool isSmallScreen = MediaQuery.of(context).size.width < 800;
    return Card(
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isSmallScreen
            ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _buildFormFields(context, isSmallScreen),
        )
            : Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: _buildFormFields(context, isSmallScreen),
        ),
      ),
    );
  }

  List<Widget> _buildFormFields(BuildContext context, bool isSmallScreen) {
    return [
      Expanded(
        flex: isSmallScreen ? 0 : 3,
        child: _buildLocationDropdown(context),
      ),
      if (isSmallScreen) SizedBox(height: 16),
      if (!isSmallScreen) SizedBox(width: 16),
      Expanded(
        flex: isSmallScreen ? 0 : 2,
        child: _buildDatePicker(context, 'Ngày nhận phòng', _checkInDate, true),
      ),
      if (isSmallScreen) SizedBox(height: 16),
      if (!isSmallScreen) SizedBox(width: 16),
      Expanded(
        flex: isSmallScreen ? 0 : 2,
        child: _buildDatePicker(context, 'Ngày trả phòng', _checkOutDate, false),
      ),
      if (isSmallScreen) SizedBox(height: 20),
      if (!isSmallScreen) SizedBox(width: 24),
      SizedBox(
        height: 50, // Căn chỉnh chiều cao nút
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
            padding: EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: () {
            if (_selectedLocation != null) {
              widget.onSearch(_selectedLocation!, _checkInDate, _checkOutDate);
            }
          },
          icon: Icon(Icons.search),
          label: Text(
            'Tìm kiếm',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
                fontWeight: FontWeight.bold
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildLocationDropdown(BuildContext context) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: 'Địa điểm',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
        prefixIcon: Icon(Icons.location_on_outlined),
        contentPadding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
      ),
      value: _selectedLocation,
      isExpanded: true,
      items: _locations.map((String location) {
        return DropdownMenuItem<String>(
          value: location,
          child: Text(location, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: (newValue) {
        setState(() {
          _selectedLocation = newValue;
        });
      },
    );
  }

  Widget _buildDatePicker(BuildContext context, String label, DateTime date, bool isCheckIn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700])),
        SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(context, isCheckIn),
          child: Container(
            height: 58, // Chiều cao gần bằng text field
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade600),
              borderRadius: BorderRadius.circular(8.0),
            ),
            padding: EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(Icons.calendar_today_outlined, color: Theme.of(context).primaryColor, size: 20,),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    DateFormat('dd/MM/yyyy').format(date),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: Colors.grey[700]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}