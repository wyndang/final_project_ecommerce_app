// lib/features/hotels/widgets/hotel_card.dart
import 'package:final_project/features/hotels/models/hotel_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HotelCard extends StatefulWidget {
  final HotelModel hotel;
  final VoidCallback onTap;
  final Function(int quantity) onBookNow;

  const HotelCard({
    Key? key,
    required this.hotel,
    required this.onTap,
    required this.onBookNow,
  }) : super(key: key);

  @override
  _HotelCardState createState() => _HotelCardState();
}

class _HotelCardState extends State<HotelCard> {
  int _quantity = 1; // Số đêm

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    bool isSmallScreen = MediaQuery.of(context).size.width < 700;

    return Card(
      margin: EdgeInsets.only(bottom: 20.0),
      elevation: 4.0, // Giảm elevation
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      clipBehavior: Clip.antiAlias, // Để bo góc hình ảnh
      child: InkWell(
        onTap: widget.onTap, // Cho phép ấn vào card để xem chi tiết
        child: isSmallScreen ? _buildSmallCard(formatter) : _buildLargeCard(formatter),
      ),
    );
  }

  Widget _buildSmallCard(NumberFormat formatter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildImage(),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildInfo(formatter, isSmallScreen: true),
        ),
        Container( // Tách phần actions ra nền khác
          color: Colors.grey[50],
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
          // SỬA LỖI: Truyền `formatter` vào
          child: _buildActions(context, formatter, isSmallScreen: true),
        ),
      ],
    );
  }

  Widget _buildLargeCard(NumberFormat formatter) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 250,
          height: 220, // Tăng chiều cao
          child: _buildImage(height: 220),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildInfo(formatter, isSmallScreen: false),
          ),
        ),
        Container( // Thêm đường kẻ dọc
          width: 1,
          height: 220,
          color: Colors.grey[200],
        ),
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            // SỬA LỖI: Truyền `formatter` vào
            child: _buildActions(context, formatter, isSmallScreen: false),
          ),
        ),
      ],
    );
  }

  Widget _buildImage({double height = 200}) {
    return Hero(
      tag: 'hotel_${widget.hotel.id}', // Thêm Hero tag
      child: Image.network(
        widget.hotel.imageUrl,
        fit: BoxFit.cover,
        height: height, // Chiều cao ảnh cho small card
        width: double.infinity, // Chiều rộng cho small card
        errorBuilder: (context, error, stackTrace) =>
            Container(
                height: height,
                color: Colors.grey[200],
                child: Icon(Icons.broken_image_outlined, color: Colors.grey[400], size: 40)
            ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: height,
            color: Colors.grey[200],
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2.0,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfo(NumberFormat formatter, {required bool isSmallScreen}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.hotel.name,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 8.0),
        Row(
          children: [
            Icon(Icons.location_on_outlined, size: 18.0, color: Theme.of(context).primaryColor),
            SizedBox(width: 4.0),
            Expanded(
              child: Text(
                widget.hotel.location,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        SizedBox(height: 4.0),
        Row(
          children: [
            Icon(Icons.star_outline_rounded, size: 18.0, color: Colors.amber[700]),
            SizedBox(width: 4.0),
            Text(
                '${widget.hotel.rating} Sao',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700])
            ),
          ],
        ),
        SizedBox(height: 12.0),
        Text(
          widget.hotel.description,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
          maxLines: isSmallScreen ? 2 : 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (isSmallScreen) SizedBox(height: 12.0), // Chỉ thêm khoảng cách ở màn hình nhỏ
        if (isSmallScreen)
          Text(
            'Từ ${formatter.format(widget.hotel.pricePerNight)} / đêm',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  // SỬA LỖI: Thêm tham số `NumberFormat formatter`
  Widget _buildActions(BuildContext context, NumberFormat formatter, {required bool isSmallScreen}) {
    return Column(
      crossAxisAlignment: isSmallScreen ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (!isSmallScreen)
          Text(
            'Từ',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
          ),
        if (!isSmallScreen)
          Text(
            // SỬA LỖI: Giờ `formatter` đã ở trong phạm vi
            formatter.format(widget.hotel.pricePerNight),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        if (!isSmallScreen)
          Text(
            '/ đêm',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
          ),
        if (!isSmallScreen) SizedBox(height: 16), // Tạo khoảng cách

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Số đêm:', style: Theme.of(context).textTheme.titleMedium),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline),
                  color: Theme.of(context).primaryColor,
                  onPressed: () {
                    if (_quantity > 1) setState(() => _quantity--);
                  },
                ),
                Text(
                    '$_quantity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                ),
                IconButton(
                  icon: Icon(Icons.add_circle_outline),
                  color: Theme.of(context).primaryColor,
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
            'Đặt ngay',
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