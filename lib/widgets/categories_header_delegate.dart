import 'package:flutter/material.dart';
import 'dart:math' as math;

class CategoriesHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;
  final Gradient? gradient; // Thay Color bằng Gradient
  final Color? backgroundColor; // Giữ lại để fallback hoặc nếu không muốn gradient

  CategoriesHeaderDelegate({
    required this.height,
    required this.child,
    this.gradient,
    this.backgroundColor,
  }) : assert(gradient != null || backgroundColor != null, 'Either gradient or backgroundColor must be provided');


  @override
  double get minExtent => height;

  @override
  double get maxExtent => math.max(height, height);

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRect(
      child: Container(
        height: height,
        decoration: BoxDecoration( // Sử dụng BoxDecoration để có thể đặt gradient
          color: backgroundColor, // Sẽ được ghi đè bởi gradient nếu gradient không null
          gradient: gradient,
        ),
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(CategoriesHeaderDelegate oldDelegate) {
    return height != oldDelegate.height ||
        child != oldDelegate.child ||
        gradient != oldDelegate.gradient ||
        backgroundColor != oldDelegate.backgroundColor;
  }
}