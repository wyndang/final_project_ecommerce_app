// lib/features/hotels/screens/hotel_results_screen.dart
import 'package:final_project/features/hotels/models/hotel_model.dart';
import 'package:final_project/features/hotels/widgets/hotel_card.dart';
import 'package:flutter/material.dart';

class HotelResultsScreen extends StatelessWidget {
  final List<HotelModel> hotels;
  final Function(HotelModel hotel) onHotelSelected;
  final Function(HotelModel hotel, int quantity) onBookNow; // Hàm mới cho nút đặt vé

  const HotelResultsScreen({
    Key? key,
    required this.hotels,
    required this.onHotelSelected,
    required this.onBookNow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Lấy padding tương tự như các màn hình khác
    double horizontalPadding = MediaQuery.of(context).size.width > 600 ? 100.0 : 20.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kết quả tìm kiếm (${hotels.length})',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),
          if (hotels.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 60, color: Colors.grey[400]),
                    SizedBox(height: 16),
                    Text(
                      'Không tìm thấy khách sạn nào phù hợp.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true, // Quan trọng khi lồng ListView trong Column
              physics: NeverScrollableScrollPhysics(), // Tắt cuộn của ListView
              itemCount: hotels.length,
              itemBuilder: (context, index) {
                final hotel = hotels[index];
                return HotelCard(
                  hotel: hotel,
                  onTap: () => onHotelSelected(hotel),
                  onBookNow: (quantity) => onBookNow(hotel, quantity),
                );
              },
            ),
        ],
      ),
    );
  }
}