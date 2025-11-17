// lib/features/flights/screens/flight_search_screen.dart
import 'package:final_project/utils/dummy_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FlightSearchScreen extends StatefulWidget {
  final Function(String from, String to, DateTime date) onSearch;

  const FlightSearchScreen({Key? key, required this.onSearch}) : super(key: key);

  @override
  _FlightSearchScreenState createState() => _FlightSearchScreenState();
}

class _FlightSearchScreenState extends State<FlightSearchScreen> {
  String? _selectedFrom;
  String? _selectedTo;
  DateTime _departureDate = DateTime.now();
  final List<String> _locations = DummyDataService.vietnamProvinces;

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _departureDate,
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
    if (picked != null && picked != _departureDate) {
      setState(() {
        _departureDate = picked;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedFrom = _locations.contains('TP. Hồ Chí Minh') ? 'TP. Hồ Chí Minh' : _locations[0];
    _selectedTo = _locations.contains('Hà Nội') ? 'Hà Nội' : _locations[1];
  }

  @override
  Widget build(BuildContext context) {
    double horizontalPadding = MediaQuery.of(context).size.width > 600 ? 100.0 : 20.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tìm kiếm chuyến bay',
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
        flex: isSmallScreen ? 0 : 2,
        child: _buildLocationDropdown(context, 'Điểm đi', _selectedFrom, (val) {
          setState(() {
            _selectedFrom = val;
          });
        }),
      ),
      if (isSmallScreen)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Icon(Icons.swap_vert, color: Theme.of(context).primaryColor, size: 28),
        ),
      if (!isSmallScreen)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Icon(Icons.swap_horiz, color: Theme.of(context).primaryColor, size: 28),
        ),
      Expanded(
        flex: isSmallScreen ? 0 : 2,
        child: _buildLocationDropdown(context, 'Điểm đến', _selectedTo, (val) {
          setState(() {
            _selectedTo = val;
          });
        }),
      ),
      if (isSmallScreen) SizedBox(height: 16),
      if (!isSmallScreen) SizedBox(width: 16),
      Expanded(
        flex: isSmallScreen ? 0 : 2,
        child: _buildDatePicker(context, 'Ngày khởi hành', _departureDate),
      ),
      if (isSmallScreen) SizedBox(height: 20),
      if (!isSmallScreen) SizedBox(width: 24),
      SizedBox(
        height: 50,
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
            if (_selectedFrom != null && _selectedTo != null) {
              widget.onSearch(_selectedFrom!, _selectedTo!, _departureDate);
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

  Widget _buildLocationDropdown(
      BuildContext context, String label, String? value, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
        prefixIcon: Icon(label == 'Điểm đi' ? Icons.flight_takeoff_outlined : Icons.flight_land_outlined),
        contentPadding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
      ),
      value: value,
      isExpanded: true,
      items: _locations.map((String location) {
        return DropdownMenuItem<String>(
          value: location,
          child: Text(location, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildDatePicker(BuildContext context, String label, DateTime date) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700])),
        SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(context),
          child: Container(
            height: 58,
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