// lib/models/blog_article.dart
import 'package:flutter/foundation.dart';

class BlogArticle {
  final String id;
  final String title;
  final String content; // Sẽ dùng Markdown cho nội dung
  final String featuredImageUrl; // Dùng URL trực tiếp
  final String authorName;
  final DateTime createdAt;
  final String excerpt;
  final List<String> tags;

  BlogArticle({
    required this.id,
    required this.title,
    required this.content,
    required this.featuredImageUrl,
    required this.authorName,
    required this.createdAt,
    required this.excerpt,
    required this.tags,
  });
}