import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/features/home/screens/product_detail_screen.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:intl/intl.dart'; // Import để format tiền tệ
import 'dart:developer' as developer;

class TourCard extends StatelessWidget {
  final AppwriteTour tour;
  final bool isAdminView;

  const TourCard({
    Key? key,
    required this.tour,
    this.isAdminView = false,
  }) : super(key: key);

  // Hàm build hình ảnh (tách ra từ landing_screen)
  Widget _buildTourCardImage(BuildContext context, AppwriteTour tour) {
    if (tour.images.isEmpty) {
      return Center(child: Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.grey[600]));
    }
    String imageUrl = tour.images.first;
    bool isFullUrl = imageUrl.startsWith('http://') || imageUrl.startsWith('https://');
    String displayImageUrl = isFullUrl ? imageUrl : Provider.of<AppwriteService>(context, listen: false).getProductImageViewUrl(imageUrl);

    return Image.network(
        displayImageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          developer.log("Error loading image for tour ${tour.id} from URL $displayImageUrl: $error", name: "TourCard.ImageError");
          return Center(child: Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey[600]));
        }
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData currentTheme = Theme.of(context);
    final TextTheme textTheme = currentTheme.textTheme;
    final CardThemeData cardTheme = currentTheme.cardTheme;
    final Color onCardColor = currentTheme.colorScheme.onSurface;

    double displayPrice = tour.price;
    // (Bạn có thể thêm logic giảm giá ở đây nếu Collection `Tours` có)

    return Card(
      elevation: cardTheme.elevation ?? 2.0,
      shape: cardTheme.shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
      clipBehavior: Clip.antiAlias,
      color: cardTheme.color,
      child: InkWell(
        onTap: () {
          // Sửa lỗi ở main.dart bằng cách truyền `appwriteTour`
          Navigator.pushNamed(
            context,
            ProductDetailScreen.routeName,
            arguments: {
              'appwriteTour': tour, // Truyền tour
              'appwriteProductId': tour.id, // Vẫn truyền ID
              'isAdminView': isAdminView
            },
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 700 / 500, // Tỷ lệ W/H
              child: Stack(
                alignment: Alignment.topLeft,
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.grey[850],
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(10.0)),
                      child: _buildTourCardImage(context, tour),
                    ),
                  ),

                  // === THÊM MỚI: Huy hiệu "Vetted" ===
                  if (tour.isVetted)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Chip(
                        avatar: Icon(
                          Icons.verified_user,
                          size: 14,
                          color: currentTheme.brightness == Brightness.dark ? Colors.black : Colors.white,
                        ),
                        label: Text('GoLoca Vetted'),
                        labelStyle: TextStyle(
                          color: currentTheme.brightness == Brightness.dark ? Colors.black : Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: currentTheme.colorScheme.secondary.withOpacity(0.9),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  // === KẾT THÚC THÊM MỚI ===
                ],
              ),
            ),
            // Giao diện thông tin Tour
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, // Căn đều
                  children: [
                    Text(
                      tour.name,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 12, color: onCardColor),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 14, color: onCardColor.withOpacity(0.7)),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                tour.location,
                                style: textTheme.labelSmall?.copyWith(color: onCardColor.withOpacity(0.9)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 14, color: onCardColor.withOpacity(0.7)),
                            SizedBox(width: 4),
                            Text(
                              tour.duration,
                              style: textTheme.labelSmall?.copyWith(color: onCardColor.withOpacity(0.9)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(displayPrice),
                      style: textTheme.bodyLarge?.copyWith(color: currentTheme.colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}