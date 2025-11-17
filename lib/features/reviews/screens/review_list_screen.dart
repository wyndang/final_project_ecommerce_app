// lib/features/reviews/screens/review_list_screen.dart
import 'package:flutter/material.dart';
import 'package:final_project/models/appwrite_review.dart'; // Import model

// #### DỮ LIỆU CODE CỨNG (Tương tự landing_screen) ####
// (Trong tương lai, bạn sẽ fetch dữ liệu này từ Appwrite)
final List<AppwriteReview> _dummyAllReviews = [
  AppwriteReview(
    id: 'review1',
    productId: 'tour123',
    userId: 'user1',
    userName: 'Trần Văn An',
    comment: 'Trải nghiệm tuyệt vời, cảnh đẹp và hướng dẫn viên rất am hiểu văn hóa địa phương. Rất đáng tiền! Chắc chắn sẽ giới thiệu cho bạn bè và gia đình. Mong GoLoca sẽ có thêm nhiều tour như thế này nữa.',
    rating: 5.0,
    images: [
      'images/reviews/danhgia_01.jpg',
      'images/reviews/danhgia_02.jpg'
    ],
    createdAt: DateTime.now().subtract(Duration(days: 3)),
  ),
  AppwriteReview(
    id: 'review2',
    productId: 'tour456',
    userId: 'user2',
    userName: 'Lê Thị Bình',
    comment: 'Dịch vụ tốt, đồ ăn ngon. Tuy nhiên thời gian tham quan hơi ngắn. Sẽ quay lại nếu có dịp.',
    rating: 4.0,
    images: [], // Đánh giá không có ảnh
    createdAt: DateTime.now().subtract(Duration(days: 5)),
  ),
  AppwriteReview(
    id: 'review3',
    productId: 'tour789',
    userId: 'user3',
    userName: 'Nguyễn Hữu Cảnh',
    comment: 'Tôi rất thích cách GoLoca tổ chức tour, rất chuyên nghiệp. Khách sạn ở vị trí trung tâm, tiện lợi. Đây là một đoạn text dài để kiểm tra khả năng cuộn của dialog. Hy vọng mọi thứ hiển thị tốt mà không bị lỗi. Cần phải kiểm tra kỹ trên cả mobile và web.',
    rating: 4.5,
    images: [
      'images/reviews/danhgia_03.jpg',
      'images/reviews/danhgia_04.jpg',
      'images/reviews/danhgia_05.jpg'
    ],
    createdAt: DateTime.now().subtract(Duration(days: 10)),
  ),
  AppwriteReview(
    id: 'review4',
    productId: 'tour123',
    userId: 'user4',
    userName: 'Phạm Thu Hà',
    comment: 'Một chuyến đi đáng nhớ! Cảm ơn GoLoca đã mang đến trải nghiệm chân thực và ý nghĩa.',
    rating: 5.0,
    images: [],
    createdAt: DateTime.now().subtract(Duration(days: 1)),
  ),
  AppwriteReview(
    id: 'review5',
    productId: 'tour456',
    userId: 'user5',
    userName: 'Võ Minh Tuấn',
    comment: 'Tour rất vui, mình đã kết bạn được với nhiều người. Đồ ăn địa phương rất ngon, khác hẳn nhà hàng.',
    rating: 4.5,
    images: [
      'images/reviews/danhgia_06.jpg'
    ],
    createdAt: DateTime.now().subtract(Duration(days: 7)),
  ),
  // Thêm vài review nữa cho danh sách dài hơn
  AppwriteReview(
    id: 'review6',
    productId: 'tour101',
    userId: 'user6',
    userName: 'Hoàng Thị Dung',
    comment: 'Cảnh đẹp, không khí trong lành. Rất phù hợp để nghỉ dưỡng cuối tuần.',
    rating: 4.0,
    images: [],
    createdAt: DateTime.now().subtract(Duration(days: 12)),
  ),
];
// #### KẾT THÚC DỮ LIỆU CODE CỨNG ####


class ReviewListScreen extends StatelessWidget {
  static const String routeName = '/reviews';

  const ReviewListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text("Tất Cả Đánh Giá"),
        elevation: 1,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(8.0), // Thêm padding cho ListView
        itemCount: _dummyAllReviews.length,
        itemBuilder: (context, index) {
          final review = _dummyAllReviews[index];
          // Tái sử dụng widget Card (được định nghĩa bên dưới)
          return _ReviewListCard(review: review, theme: theme);
        },
      ),
    );
  }
}

// Widget Card cho item trong danh sách (Thiết kế dọc)
class _ReviewListCard extends StatelessWidget {
  final AppwriteReview review;
  final ThemeData theme;

  const _ReviewListCard({required this.review, required this.theme});

  // Helper để vẽ sao (copy từ landing_screen)
  Widget _buildRatingStars(double? rating) {
    if (rating == null || rating == 0) return const SizedBox.shrink();
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;

    List<Widget> stars = List.generate(fullStars, (index) {
      return Icon(Icons.star_rounded, size: 16, color: Colors.amber[700]);
    });

    if (hasHalfStar) {
      stars.add(Icon(Icons.star_half_rounded, size: 16, color: Colors.amber[700]));
    }

    int remainingStars = 5 - stars.length;
    if (remainingStars > 0) {
      stars.addAll(List.generate(remainingStars, (index) {
        return Icon(Icons.star_border_rounded, size: 16, color: Colors.amber[700]);
      }));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: stars);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hàng 1: Tên + Sao
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  review.userName,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                _buildRatingStars(review.rating),
              ],
            ),
            const SizedBox(height: 8),
            // Hàng 2: Bình luận
            Text(review.comment),
            // Hàng 3: Lưới ảnh (nếu có)
            if (review.images.isNotEmpty) ...[
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, // Lưới 3 cột
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: review.images.length,
                itemBuilder: (context, index) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      review.images[index],
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        color: Colors.grey[200],
                        child: Icon(Icons.broken_image, color: Colors.grey[600]),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}