// lib/features/flights/widgets/flight_card.dart
import 'package:final_project/features/flights/models/flight_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FlightCard extends StatefulWidget {
  final FlightModel flight;
  final Function(int quantity) onBookNow;

  const FlightCard({
    Key? key,
    required this.flight,
    required this.onBookNow,
  }) : super(key: key);

  @override
  _FlightCardState createState() => _FlightCardState();
}

class _FlightCardState extends State<FlightCard> {
  int _quantity = 1; // Số vé

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final timeFormat = DateFormat('HH:mm');
    bool isSmallScreen = MediaQuery.of(context).size.width < 800;

    return Card(
      margin: EdgeInsets.only(bottom: 20.0),
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      clipBehavior: Clip.antiAlias,
      child: isSmallScreen ? _buildSmallCard(formatter, timeFormat) : _buildLargeCard(formatter, timeFormat),
    );
  }

  Widget _buildSmallCard(NumberFormat formatter, DateFormat timeFormat) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildAirlineInfo(formatter, timeFormat, isSmallScreen: true),
              SizedBox(height: 20),
              _buildFlightRoute(timeFormat),
            ],
          ),
        ),
        Container(
          color: Colors.grey[50],
          padding: const EdgeInsets.all(16.0),
          child: _buildActions(context, isSmallScreen: true),
        ),
      ],
    );
  }

  Widget _buildLargeCard(NumberFormat formatter, DateFormat timeFormat) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _buildAirlineInfo(formatter, timeFormat, isSmallScreen: false),
          ),
          SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: _buildFlightRoute(timeFormat),
          ),
          SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: _buildActions(context, isSmallScreen: false),
          ),
        ],
      ),
    );
  }

  Widget _buildAirlineInfo(NumberFormat formatter, DateFormat timeFormat, {required bool isSmallScreen}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.network(
              widget.flight.airlineLogoUrl,
              height: 40, // Tăng kích thước logo
              width: 40,
              errorBuilder: (context, error, stackTrace) => Icon(Icons.flight_outlined, size: 40, color: Colors.grey[600]),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    widget.flight.airlineName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)
                ),
                Text(
                    widget.flight.flightNumber,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[600])
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: 16),
        Text(
          formatter.format(widget.flight.price),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Theme.of(context).primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '/ khách',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700]),
        ),
      ],
    );
  }

  Widget _buildFlightRoute(DateFormat timeFormat) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildTimeAndPlace(
            timeFormat.format(widget.flight.departureTime), widget.flight.departureAirport),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              children: [
                Text(
                    widget.flight.duration,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700])
                ),
                SizedBox(
                    width: double.infinity,
                    child: Icon(Icons.arrow_right_alt, color: Theme.of(context).primaryColor)),
                Text(
                    'Bay thẳng',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey[700])
                ),
              ],
            ),
          ),
        ),
        _buildTimeAndPlace(
            timeFormat.format(widget.flight.arrivalTime), widget.flight.arrivalAirport,
            crossAxisAlignment: CrossAxisAlignment.end // <-- Tham số được truyền đúng
        ),
      ],
    );
  }

  // SỬA LỖI: Thêm tên tham số `crossAxisAlignment` vào định nghĩa hàm
  Widget _buildTimeAndPlace(String time, String place, {CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start}) {
    return Column(
      crossAxisAlignment: crossAxisAlignment, // <-- Sử dụng tham số
      children: [
        Text(
            time,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)
        ),
        SizedBox(height: 4),
        Text(
          place,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, {required bool isSmallScreen}) {
    return Column(
      crossAxisAlignment: isSmallScreen ? CrossAxisAlignment.stretch : CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: isSmallScreen ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
          children: [
            Text('Số vé:', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(width: 10),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline),
                  color: Theme.of(context).primaryColor,
                  iconSize: 24, // Chuẩn hóa kích thước
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  onPressed: () {
                    if (_quantity > 1) setState(() => _quantity--);
                  },
                ),
                SizedBox(width: 8),
                Text(
                    '$_quantity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                ),
                SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.add_circle_outline),
                  color: Theme.of(context).primaryColor,
                  iconSize: 24,
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  onPressed: () {
                    setState(() => _quantity++);
                  },
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: 16.0),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            padding: EdgeInsets.symmetric(vertical: 12.0), // Giảm padding
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          onPressed: () => widget.onBookNow(_quantity),
          child: Text(
            'Chọn vé',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
                fontWeight: FontWeight.bold
            ),
          ),
        ),
      ],
    );
  }
}