// lib/features/admin/widgets/paginator.dart

import 'package:flutter/material.dart';

class Paginator extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Function(int) onPageChanged;

  const Paginator({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Đảm bảo trang không bao giờ < 0
    final safeCurrentPage = (currentPage < 0) ? 0 : currentPage;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      color: theme.cardColor.withOpacity(0.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Trang ${safeCurrentPage + 1} / $totalPages',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: safeCurrentPage == 0
                ? null
                : () => onPageChanged(safeCurrentPage - 1),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: (safeCurrentPage + 1) >= totalPages
                ? null
                : () => onPageChanged(safeCurrentPage + 1),
          ),
        ],
      ),
    );
  }
}