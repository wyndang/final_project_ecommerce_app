// lib/features/blog/screens/blog_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
// ======================================================
// #### SỬA LỖI IMPORT TẠI ĐÂY ####
import 'package:final_project/models/blog_articles.dart';
// ======================================================
import 'package:final_project/features/blog/data/dummy_articles.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/blurred_container.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/tour_provider.dart'; // Cần cho Header
import 'package:flutter/foundation.dart' show kIsWeb; // Thêm import này

class BlogDetailScreen extends StatefulWidget {
  static const String routeName = '/blog-detail';
  final String articleId;

  const BlogDetailScreen({
    super.key,
    required this.articleId,
  });

  @override
  State<BlogDetailScreen> createState() => _BlogDetailScreenState();
}

class _BlogDetailScreenState extends State<BlogDetailScreen> {
  BlogArticle? _article;
  final double _maxContentWidth = 900.0;

  // Các hằng số cho Header (lấy từ landing_screen)
  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  @override
  void initState() {
    super.initState();
    _loadArticle();
  }

  void _loadArticle() {
    try {
      // Tìm bài viết trong danh sách gắn cứng
      _article = DUMMY_ARTICLES.firstWhere((a) => a.id == widget.articleId);
    } catch (e) {
      _article = null; // Không tìm thấy
    }
    setState(() {});
  }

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
    if (Navigator.canPop(context)) {
      Navigator.pop(context); // Quay lại màn hình Blog List
    } else {
      Navigator.pushReplacementNamed(context, LandingScreen.routeName);
    }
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

    PreferredSizeWidget appBar = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _navigateToHome, // Dùng lại hàm này
      onSearchSubmitted: _handleSearchSubmitted,
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      tourProvider: tourProvider, // Cung cấp tourProvider
    );

    return Scaffold(
      backgroundColor: Colors.transparent, // Để hợp với background chung
      appBar: appBar,
      body: _buildBody(context, theme),
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme) {
    if (_article == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 40, color: Colors.grey),
            SizedBox(height: 10),
            Text("Không tìm thấy bài viết."),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: BlurredContainer(
            padding: EdgeInsets.all(kIsMobile(context) ? 16 : 32),
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tiêu đề
                Text(
                  _article!.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontFamily: 'Sixtyfour', // Giống Product Detail
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 16),

                // Thông tin tác giả và ngày
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
                      child: Text(
                        _article!.authorName.isNotEmpty ? _article!.authorName[0] : 'G',
                        style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _article!.authorName,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(_article!.createdAt),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Tags
                if (_article!.tags.isNotEmpty)
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: _article!.tags.map((tag) => Chip(
                      label: Text('#$tag', style: theme.textTheme.labelSmall),
                      backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      visualDensity: VisualDensity.compact,
                    )).toList(),
                  ),
                const SizedBox(height: 24),

                // Ảnh bìa
                Hero( // Thêm Hero
                  tag: 'blog_image_${_article!.id}', // Thêm Tag
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8.0),
                    child: Image.network(
                      _article!.featuredImageUrl,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, stack) => Container(
                        height: 300,
                        color: Colors.grey[300],
                        child: const Icon(Icons.image_not_supported, color: Colors.grey, size: 50),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 40),

                // Nội dung Markdown
                MarkdownBody(
                  data: _article!.content,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                    p: theme.textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.6),
                    h1: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, height: 2),
                    h2: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, height: 1.8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool kIsMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 768.0;
  }
}