// lib/features/hotels/screens/hotel_detail_screen.dart
import 'package:final_project/features/hotels/models/hotel_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HotelDetailScreen extends StatefulWidget {
  final HotelModel hotel;
  final Function(HotelModel hotel, int quantity) onBookNow;

  const HotelDetailScreen({
    Key? key,
    required this.hotel,
    required this.onBookNow,
  }) : super(key: key);

  @override
  _HotelDetailScreenState createState() => _HotelDetailScreenState();
}

class _HotelDetailScreenState extends State<HotelDetailScreen> {
  int _quantity = 1; // Số đêm
  final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

  @override
  Widget build(BuildContext context) {
    double horizontalPadding = MediaQuery.of(context).size.width > 1200
        ? (MediaQuery.of(context).size.width - 1100) / 2
        : (MediaQuery.of(context).size.width > 800 ? 50.0 : 20.0);
    bool isSmallScreen = MediaQuery.of(context).size.width < 800;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            isSmallScreen
                ? _buildSmallLayout(context)
                : _buildLargeLayout(context),
            SizedBox(height: 40), // Tăng khoảng cách
            _buildRoomTypes(context),
            SizedBox(height: 40), // Tăng khoảng cách
            _buildAmenities(context),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeLayout(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: _buildHotelImage(),
        ),
        SizedBox(width: 30),
        Expanded(
          flex: 2,
          child: _buildHotelInfo(context),
        ),
      ],
    );
  }

  Widget _buildSmallLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHotelImage(),
        SizedBox(height: 20),
        _buildHotelInfo(context),
      ],
    );
  }

  Widget _buildHotelImage() {
    return Hero(
      tag: 'hotel_${widget.hotel.id}', // Thêm Hero tag
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0), // Tăng bo góc
        child: Image.network(
          widget.hotel.imageUrl,
          fit: BoxFit.cover,
          height: 450, // Tăng chiều cao ảnh
          width: double.infinity,
          errorBuilder: (context, error, stackTrace) =>
              Container(
                  height: 450,
                  color: Colors.grey[200],
                  child: Icon(Icons.broken_image_outlined, color: Colors.grey[400], size: 60)
              ),
        ),
      ),
    );
  }

  Widget _buildHotelInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.hotel.name,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.location_on_outlined, color: Theme.of(context).primaryColor, size: 20),
            SizedBox(width: 8),
            Expanded( // Thêm expanded để tránh overflow
              child: Text(
                  widget.hotel.location,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey[800])
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.star_outline_rounded, color: Colors.amber[700], size: 20),
            SizedBox(width: 8),
            Text(
                '${widget.hotel.rating} Sao',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey[800])
            ),
          ],
        ),
        SizedBox(height: 24),
        // Tiêu đề mục "Mô tả"
        Row(
          children: [
            Icon(Icons.description_outlined, color: Theme.of(context).primaryColor),
            SizedBox(width: 8),
            Text(
              'Mô tả',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        SizedBox(height: 10),
        Text(
          widget.hotel.description,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(height: 1.6, color: Colors.grey[700]),
        ),
        SizedBox(height: 24),
        Text(
          'Giá từ ${formatter.format(widget.hotel.pricePerNight)} / đêm',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 24),
        _buildBookingActions(context),
      ],
    );
  }

  Widget _buildBookingActions(BuildContext context) {
    return Card(
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Số đêm:', style: Theme.of(context).textTheme.titleLarge),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.remove_circle_outline),
                      color: Theme.of(context).primaryColor,
                      iconSize: 30, // Tăng kích thước
                      onPressed: () {
                        if (_quantity > 1) setState(() => _quantity--);
                      },
                    ),
                    SizedBox(width: 10),
                    Text(
                        '$_quantity',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)
                    ),
                    SizedBox(width: 10),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline),
                      color: Theme.of(context).primaryColor,
                      iconSize: 30, // Tăng kích thước
                      onPressed: () {
                        setState(() => _quantity++);
                      },
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding: EdgeInsets.symmetric(vertical: 16.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () => widget.onBookNow(widget.hotel, _quantity),
              icon: Icon(Icons.check_circle_outline),
              label: Text(
                  'Đặt ngay',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontWeight: FontWeight.bold
                  )
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmenities(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tiêu đề mục "Tiện nghi"
        Row(
          children: [
            Icon(Icons.local_offer_outlined, color: Theme.of(context).primaryColor),
            SizedBox(width: 8),
            Text(
              'Tiện nghi khách sạn',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        SizedBox(height: 15),
        Wrap(
          spacing: 12.0, // Tăng khoảng cách
          runSpacing: 12.0,
          children: widget.hotel.amenities.map((amenity) {
            return Chip(
              label: Text(amenity, style: Theme.of(context).textTheme.titleMedium),
              avatar: Icon(Icons.check_circle_outline, color: Colors.green[700], size: 20,),
              backgroundColor: Colors.green[50], // Màu nền nhẹ
              padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                  side: BorderSide(color: Colors.green.shade100)
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRoomTypes(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tiêu đề mục "Các loại phòng"
        Row(
          children: [
            Icon(Icons.bed_outlined, color: Theme.of(context).primaryColor),
            SizedBox(width: 8),
            Text(
              'Các loại phòng',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        SizedBox(height: 15),
        if (widget.hotel.roomTypes.isEmpty)
          Text(
              'Thông tin loại phòng đang được cập nhật.',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700])
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: widget.hotel.roomTypes.length,
            itemBuilder: (context, index) {
              final room = widget.hotel.roomTypes[index];
              return Card(
                margin: EdgeInsets.only(bottom: 12),
                elevation: 2.0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                  title: Text(room.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                        room.description,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700])
                    ),
                  ),
                  trailing: Text(
                    formatter.format(room.price),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}