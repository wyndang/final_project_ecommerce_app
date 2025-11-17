// lib/features/blog/screens/blog_list_screen.dart
import 'package:flutter/material.dart';
// ======================================================
// #### SỬA LỖI IMPORT TẠI ĐÂY ####
import 'package:final_project/models/blog_articles.dart';
// ======================================================
import 'package:final_project/features/blog/data/dummy_articles.dart';
import 'package:intl/intl.dart';
import 'package:final_project/features/blog/screens/blog_detail_screen.dart';

// Imports cho layout
import 'package:provider/provider.dart';
import 'package:final_project/providers/tour_provider.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/blurred_container.dart';


class BlogListScreen extends StatefulWidget {
  static const String routeName = '/blog';

  const BlogListScreen({super.key});

  @override
  State<BlogListScreen> createState() => _BlogListScreenState();
}

class _BlogListScreenState extends State<BlogListScreen> {
  final List<BlogArticle> _articles = DUMMY_ARTICLES; // Lấy dữ liệu gắn cứng
  final double _maxContentWidth = 1200.0; // Giới hạn chiều rộng

  // Các hằng số cho Header (lấy từ landing_screen)
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  // --- Các hàm điều hướng cho Header (để khớp layout) ---
  void _navigateToCategory(BuildContext context, String categoryId, String categoryName) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      LandingScreen.routeName,
          (route) => false,
      arguments: {
        'initialCategoryId': categoryId,
        'initialCategoryName': categoryName,
      },
    );
  }

  void _navigateToHome() {
    Navigator.of(context).pushNamedAndRemoveUntil(LandingScreen.routeName, (route) => false);
  }

  void _handleSearchSubmitted(String query) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      LandingScreen.routeName,
          (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }
  // --- Kết thúc các hàm điều hướng ---

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tourProvider = Provider.of<TourProvider>(context, listen: false);

    // Sử dụng Header chuẩn
    PreferredSizeWidget appBar = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _navigateToHome,
      onSearchSubmitted: _handleSearchSubmitted,
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      tourProvider: tourProvider,
    );

    return Scaffold(
      backgroundColor: Colors.transparent, // Hợp với theme
      appBar: appBar,
      body: Center( // Căn giữa nội dung
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth), // Giới hạn chiều rộng
          padding: const EdgeInsets.symmetric(horizontal: 16.0), // Padding trái/phải
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Quyết định số cột dựa trên chiều rộng
              final bool isMobile = constraints.maxWidth < 768.0;
              final int crossAxisCount = isMobile ? 1 : 2; // 1 cột (List) cho mobile, 2 cột cho web
              final double childAspectRatio = isMobile ? 1.3 : 1.4; // Điều chỉnh tỷ lệ card

              return GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 20.0,
                  mainAxisSpacing: 20.0,
                  childAspectRatio: childAspectRatio,
                ),
                itemCount: _articles.length,
                itemBuilder: (context, index) {
                  final article = _articles[index];
                  // Dùng BlurredContainer cho card
                  return BlurredContainer(
                    borderRadius: BorderRadius.circular(10),
                    padding: EdgeInsets.zero, // Padding sẽ được xử lý bên trong
                    child: _buildArticleCard(context, theme, article),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildArticleCard(BuildContext context, ThemeData theme, BlogArticle article) {
    // Đã bọc trong BlurredContainer, không cần Card
    return InkWell(
      onTap: () {
        Navigator.pushNamed(
          context,
          BlogDetailScreen.routeName,
          arguments: article.id,
        );
      },
      borderRadius: BorderRadius.circular(10), // Hợp với BlurredContainer
      child: ClipRRect( // Cắt góc cho ảnh
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh bìa
            Image.network(
              article.featuredImageUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (ctx, err, stack) => Container(
                height: 180,
                color: Colors.grey[300],
                child: const Icon(Icons.image_not_supported, color: Colors.grey),
              ),
            ),
            // Nội dung text
            Expanded( // Lấp đầy không gian còn lại
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, // Đẩy thông tin author xuống
                  children: [
                    // Cụm trên (Title, Excerpt)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tags
                        if (article.tags.isNotEmpty)
                          Text(
                            article.tags.map((t) => '#$t').join(' '),
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 8),

                        // Tiêu đề
                        Text(
                          article.title,
                          style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),

                        // Tóm tắt
                        Text(
                          article.excerpt,
                          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
                          maxLines: 2, // Giảm maxlines
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),

                    // Cụm dưới (Tác giả và Ngày đăng)
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
                          child: Text(
                            article.authorName.isNotEmpty ? article.authorName[0] : 'G',
                            style: TextStyle(fontSize: 12, color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          article.authorName,
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Text(
                          DateFormat('dd/MM/yyyy').format(article.createdAt),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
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