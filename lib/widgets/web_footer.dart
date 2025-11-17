import 'package:flutter/material.dart';
import 'package:final_project/features/blog/screens/blog_list_screen.dart';
import 'package:final_project/features/partnership/screens/partnership_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  // ======================================================
  // ======================================================
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      color: Color(0xFFA7E0F3), // Bạn có thể đổi màu này cho phù hợp
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          // Dùng LayoutBuilder để lấy chiều rộng thực tế của container
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;

              // Tạo các widget nội dung (KHÔNG có SizedBox bọc ngoài)
              final brandSection =
              _buildBrandSectionContent(context, textTheme);
              final links1Section =
              _buildLinksSectionContent(context, textTheme, "Về Goloca", [
                _FooterLink(
                  title: "Giới thiệu Goloca",
                  onTap: () {
                    // TODO: Điều hướng trang Giới thiệu (ví dụ: /about)
                    // Navigator.pushNamed(context, '/about');
                  },
                ),
                _FooterLink(
                  title: "Blog Du lịch",
                  onTap: () {
                    // SỬA: Điều hướng đến BlogListScreen
                    Navigator.pushNamed(context, BlogListScreen.routeName);
                  },
                ),
                // ======================================================
                // #### THÊM MỤC "HỢP TÁC" VÀO FOOTER ####
                // ======================================================
                _FooterLink(
                  title: "Hợp tác",
                  onTap: () {
                    Navigator.pushNamed(context, PartnershipScreen.routeName);
                  },
                ),
                // ======================================================
                _FooterLink(
                  title: "Chính sách bảo mật",
                  onTap: () {
                    // TODO: Điều hướng trang Chính sách
                  },
                ),
              ]);
              final links2Section =
              _buildLinksSectionContent(context, textTheme, "Sản phẩm", [
                _FooterLink(
                  title: "Danh sách Tours",
                  onTap: () {
                    // SỬA: Điều hướng về LandingScreen với args
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      LandingScreen.routeName,
                          (route) => false,
                      arguments: {
                        'initialCategoryId': 'cat0', // 'cat0' = all tours
                        'initialCategoryName': 'Tất cả Tour',
                      },
                    );
                  },
                ),
                _FooterLink(
                  title: "Khách sạn",
                  onTap: () {
                    // TODO: Điều hướng đến trang Khách sạn.
                    // Cần logic phức tạp hơn (tương tự landing screen)
                    // Navigator.pushNamed(context, '/hotels');
                  },
                ),
                _FooterLink(
                  title: "Vé máy bay",
                  onTap: () {
                    // TODO: Điều hướng đến trang Vé máy bay.
                    // Cần logic phức tạp hơn (tương tự landing screen)
                    // Navigator.pushNamed(context, '/flights');
                  },
                ),
              ]);
              final partnersSection =
              _buildPartnersSectionContent(context, textTheme);

              // Định nghĩa các điểm gãy (breakpoints)
              const kDesktopBreakpoint = 900;
              const kTabletBreakpoint = 550;

              if (width >= kDesktopBreakpoint) {
                // 1. GIAO DIỆN DESKTOP (>= 900px)
                // Dùng Wrap và bọc các mục trong SizedBox để chúng có chiều rộng cơ sở
                return Wrap(
                  spacing: 32.0, // Khoảng cách ngang
                  runSpacing: 32.0, // Khoảng cách dọc khi ngắt dòng
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  children: [
                    SizedBox(width: 250, child: brandSection),
                    SizedBox(width: 200, child: links1Section),
                    SizedBox(width: 200, child: links2Section),
                    SizedBox(width: 250, child: partnersSection),
                  ],
                );
              } else if (width >= kTabletBreakpoint) {
                // 2. GIAO DIỆN TABLET (550px - 900px) - Yêu cầu của bạn
                // Dùng grid 2x2
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: brandSection),
                        const SizedBox(width: 32),
                        Expanded(child: links1Section),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: links2Section),
                        const SizedBox(width: 32),
                        Expanded(child: partnersSection),
                      ],
                    ),
                  ],
                );
              } else {
                // 3. GIAO DIỆN MOBILE (< 550px)
                // Dùng 1 cột
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    brandSection,
                    const SizedBox(height: 32),
                    links1Section,
                    const SizedBox(height: 32),
                    links2Section,
                    const SizedBox(height: 32),
                    partnersSection,
                  ],
                );
              }
            },
          ),
        ),
      ),
    );
  }

  // ======================================================
  // #### BƯỚC 2: SỬA CÁC HÀM BUILD PHỤ ####
  // Đổi tên và XÓA SizedBox bọc ngoài
  // ======================================================

  // Hàm _buildFooterContent cũ đã bị xóa

  Widget _buildBrandSectionContent(BuildContext context, TextTheme textTheme) {
    // KHÔNG CÒN SizedBox(width: 250) bọc ngoài
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/images/logo_app.png',
          height: 80,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 12),
        Text(
          "Goloca",
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          "Khám phá thế giới, trải nghiệm tuyệt vời cùng Goloca.",
          style: textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
        ),
      ],
    );
  }

  Widget _buildLinksSectionContent(
      BuildContext context,
      TextTheme textTheme,
      String title,
      List<_FooterLink> links,
      ) {
    // KHÔNG CÒN SizedBox(width: 200) bọc ngoài
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...links,
      ],
    );
  }

  Widget _buildPartnersSectionContent(
      BuildContext context, TextTheme textTheme) {
    // KHÔNG CÒN SizedBox(width: 250) bọc ngoài
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Nền tảng TMĐT",
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _LogoItem(
              label: "Shopee",
              imagePath: 'assets/images/logo/shopee.png',
            ),
            _LogoItem(
              label: "Lazada",
              imagePath: 'assets/images/logo/lazada.png',
            ),
            _LogoItem(
              label: "Tiki",
              imagePath: 'assets/images/logo/tiki.png',
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          "Đối tác thanh toán",
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _LogoItem(
              label: "Visa",
              imagePath: 'assets/images/logo/visa.png',
            ),
            _LogoItem(
              label: "MasterCard",
              imagePath: 'assets/images/logo/mastercard.png',
            ),
            _LogoItem(
              label: "MoMo",
              imagePath: 'assets/images/logo/momo.png',
            ),
          ],
        ),
      ],
    );
  }
}

// ======================================================
// #### BƯỚC 3: GIỮ NGUYÊN CÁC WIDGET PHỤ TRỢ ####
// ======================================================

// Widget phụ trợ cho các đường link (Giữ nguyên)
class _FooterLink extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _FooterLink({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: onTap,
        hoverColor: Colors.transparent,
        child: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: Colors.grey[800]),
        ),
      ),
    );
  }
}

// Widget phụ trợ cho logo đối tác (Giữ nguyên)
class _LogoItem extends StatelessWidget {
  final String label;
  final String? imagePath;
  final IconData? icon;

  const _LogoItem({
    required this.label,
    this.imagePath,
    this.icon,
  }) : assert(imagePath != null || icon != null,
  'Cần cung cấp imagePath hoặc icon');

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: imagePath != null
            ? Image.asset(
          imagePath!,
          semanticLabel: label,
        )
            : Icon(
          icon,
          color: Colors.grey[600],
          semanticLabel: label,
        ),
      ),
    );
  }
}