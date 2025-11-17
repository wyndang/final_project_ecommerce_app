// final_project/lib/widgets/blurred_container.dart
import 'dart:ui';
import 'package:flutter/material.dart';

class BlurredContainer extends StatelessWidget {
  final Widget child;
  final double blurSigma;
  final BorderRadius borderRadius;
  final EdgeInsets padding;
  final Color? backgroundColor; // Cho phép ghi đè màu nếu cần

  const BlurredContainer({
    super.key,
    required this.child,
    this.blurSigma = 5.0, // Giữ nguyên độ mờ
    this.borderRadius = BorderRadius.zero,
    this.padding = EdgeInsets.zero,
    this.backgroundColor, // Thêm tham số này
  });

  @override
  Widget build(BuildContext context) {
    // ================== THAY ĐỔI CHÍNH ==================
    // Lấy theme hiện tại
    final ThemeData theme = Theme.of(context);

    // Sử dụng màu nền từ cardTheme (đã định nghĩa trong main.dart)
    // Hoặc sử dụng màu được cung cấp (backgroundColor),
    // Hoặc quay về màu mặc định (trắng mờ) nếu cả hai đều null.
    final Color effectiveBackgroundColor =
        backgroundColor ??
            theme.cardTheme.color ??
            (theme.brightness == Brightness.light
                ? Colors.white.withOpacity(0.7)
                : Colors.black.withOpacity(0.7));
    // ===================================================

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            // ================== SỬ DỤNG MÀU NỀN ĐÃ XỬ LÝ ==================
            color: effectiveBackgroundColor,
            // ========================================================
            borderRadius: borderRadius,
            border: Border.all(
              // ================== THAY ĐỔI VIỀN ==================
              // Sử dụng dividerColor của theme (mờ nhạt, phù hợp với nền)
              color: theme.dividerColor.withOpacity(0.2),
              width: 1.0,
              // =================================================
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}