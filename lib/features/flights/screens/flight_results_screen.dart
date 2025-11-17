// lib/features/flights/screens/flight_results_screen.dart
import 'package:final_project/features/flights/models/flight_model.dart';
import 'package:final_project/features/flights/widgets/flight_card.dart';
import 'package:flutter/material.dart';

class FlightResultsScreen extends StatelessWidget {
  final List<FlightModel> flights;
  final Function(FlightModel flight, int quantity) onBookNow; // Hàm mới cho nút đặt vé

  const FlightResultsScreen({
    Key? key,
    required this.flights,
    required this.onBookNow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double horizontalPadding = MediaQuery.of(context).size.width > 600 ? 100.0 : 20.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kết quả tìm kiếm (${flights.length})',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),
          if (flights.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Column(
                  children: [
                    Icon(Icons.flight_outlined, size: 60, color: Colors.grey[400]),
                    SizedBox(height: 16),
                    Text(
                      'Không tìm thấy chuyến bay nào phù hợp.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: flights.length,
              itemBuilder: (context, index) {
                final flight = flights[index];
                return FlightCard(
                  flight: flight,
                  onBookNow: (quantity) => onBookNow(flight, quantity),
                );
              },
            ),
        ],
      ),
    );
  }
}