// final_project/lib/features/home/screens/product_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:appwrite/appwrite.dart' as aw;

import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_review.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/widgets/common_app_header.dart';
import 'package:final_project/features/cart/screens/cart_screen.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/checkout/screens/checkout_screen.dart';
import 'package:final_project/features/admin/screens/products/add_edit_product_screen.dart';
import 'package:final_project/features/admin/providers/admin_product_provider.dart';
import 'dart:developer' as developer;


class ProductDetailScreen extends StatefulWidget {
  static const routeName = '/product-detail';
  final String appwriteProductId;
  final bool isAdminView;

  const ProductDetailScreen({
    super.key,
    required this.appwriteProductId,
    this.isAdminView = false,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final double _maxContentWidth = 900.0;

  late AppwriteService _appwriteService;
  AppwriteProduct? _product;
  List<AppwriteReview> _reviews = [];
  bool _isLoadingProduct = true;
  bool _isLoadingReviews = true;
  String? _selectedVariant;
  int _currentImageIndex = 0;
  final _commentController = TextEditingController();
  double _userRatingForNewReview = 0;

  List<AppwriteProduct> _relatedProductGroupVariants = [];
  bool _isLoadingRelatedVariants = false;

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appwriteService = Provider.of<AppwriteService>(context, listen: false);
      _loadAllProductData();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadAllProductData() async {
    await _loadProductDetails();
    if (!widget.isAdminView) {
      await _loadProductReviews();
    }
  }

  Future<void> _loadProductDetails() async {
    if (!mounted) return;
    setState(() {
      _isLoadingProduct = true;
      _relatedProductGroupVariants.clear();
      _isLoadingRelatedVariants = true;
    });
    try {
      _product = await _appwriteService.getProductByAppwriteId(widget.appwriteProductId);
      if (mounted && _product != null) {
        if (_product!.variants.isNotEmpty) {
          _selectedVariant = _product!.variants.first;
        }
        if (_product!.productGroupId != null && _product!.productGroupId!.isNotEmpty) {
          try {
            final relatedProducts = await _appwriteService.getProducts(
              queries: [
                aw.Query.equal('productGroupId', _product!.productGroupId!),
              ],
            );
            if (mounted) {
              setState(() {
                _relatedProductGroupVariants = relatedProducts.where((p) => p.id != _product!.id).toList();
              });
            }
          } catch (e) {
            developer.log("ProductDetailScreen: Lỗi tải các biến thể sản phẩm liên quan: $e", name: "ProductDetailScreen");
          }
        }
      }
    } catch (e) {
      developer.log("ProductDetailScreen: Lỗi tải chi tiết sản phẩm: $e", name: "ProductDetailScreen");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: Không thể tải sản phẩm. ${e.toString().substring(0, math.min(e.toString().length, 100))}")));
      }
    }
    if (mounted) {
      setState(() {
        _isLoadingProduct = false;
        _isLoadingRelatedVariants = false;
      });
    }
  }

  Future<void> _loadProductReviews() async {
    if (!mounted) return;
    setState(() { _isLoadingReviews = true; });
    try {
      _reviews = await _appwriteService.getReviewsForProduct(widget.appwriteProductId);
    } catch (e) {
      developer.log("ProductDetailScreen: Lỗi tải reviews: $e", name: "ProductDetailScreen");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: Không thể tải bình luận. ${e.toString().substring(0, math.min(e.toString().length,100))}")));
    }
    if (mounted) {
      setState(() { _isLoadingReviews = false; });
    }
  }

  Future<void> _submitReview(BuildContext dialogContext) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.isLoggedIn || authProvider.currentUser == null) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để bình luận.")));
      Navigator.of(dialogContext).pushNamed(LoginScreen.routeName);
      return;
    }
    if (_commentController.text.isEmpty) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng nhập bình luận.")));
      return;
    }
    if (_userRatingForNewReview == 0) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng chọn số sao đánh giá.")));
      return;
    }

    try {
      final newReview = await _appwriteService.addReview(
        appwriteProductId: widget.appwriteProductId,
        userId: authProvider.currentUser!.$id,
        userName: authProvider.currentUser!.name.isNotEmpty ? authProvider.currentUser!.name : "Người dùng ẩn danh",
        comment: _commentController.text,
        rating: _userRatingForNewReview,
      );
      if (mounted && newReview != null) {
        _commentController.clear();
        setState(() { _userRatingForNewReview = 0; });
        _loadProductReviews();
        FocusScope.of(dialogContext).unfocus();
        ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Bình luận của bạn đã được gửi.")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text("Lỗi gửi bình luận: ${e.toString().substring(0, math.min(e.toString().length,100))}")));
    }
  }

  void _navigateToHome() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, LandingScreen.routeName);
    }
  }

  void _handleSearchSubmitted(String query) {
    Navigator.pushNamedAndRemoveUntil(
      context, LandingScreen.routeName, (route) => false,
      arguments: {'initialSearchQuery': query},
    );
  }

  void _handleBuyNow(AppwriteProduct product, CartProvider cartP, AuthProvider authP) async {
    if (!authP.isLoggedIn || authP.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để mua hàng.")));
      Navigator.pushNamed(context, LoginScreen.routeName);
      return;
    }
    Navigator.pushNamed(
      context,
      CheckoutScreen.routeName,
      arguments: {
        'isBuyNow': true,
        'buyNowProduct': product,
        'buyNowSelectedVariant': _selectedVariant,
      },
    );
  }

  Widget _buildImageSlider(List<String> imageSources, ThemeData theme) { // imageSources có thể là File ID hoặc URL
    if (imageSources.isEmpty) {
      return Container(
        height: 300, width: double.infinity, color: Colors.grey[800],
        child: Center(child: Icon(Icons.image_not_supported, size: 100, color: Colors.grey[500])),
      );
    }
    return Column(
      children: [
        CarouselSlider(
          items: imageSources.map((source) {
            bool isFullUrl = source.startsWith('http://') || source.startsWith('https://');
            final imageUrl = isFullUrl ? source : _appwriteService.getProductImageViewUrl(source);
            return Container(
                margin: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 10.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 2))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.0),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (ctx, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                    errorBuilder: (ctx, error, stackTrace) {
                      developer.log('Lỗi tải ảnh slider: $imageUrl, Error: $error', name:"ProductDetailScreen.ImageError");
                      return Center(child: Icon(Icons.broken_image_outlined, size: 50, color: Colors.grey[600]));
                    },
                  ),
                )
            );
          }).toList(),
          options: CarouselOptions(
            height: 300, autoPlay: imageSources.length > 1, autoPlayInterval: const Duration(seconds: 5),
            aspectRatio: 16 / 10, viewportFraction: 0.9, enlargeCenterPage: true, enlargeFactor: 0.18,
            onPageChanged: (index, reason) => setState(() => _currentImageIndex = index),
          ),
        ),
        const SizedBox(height: 8),
        if (imageSources.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: imageSources.asMap().entries.map((entry) {
              return Container(
                width: _currentImageIndex == entry.key ? 10.0 : 8.0,
                height: _currentImageIndex == entry.key ? 10.0 : 8.0,
                margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (theme.colorScheme.onBackground).withOpacity(_currentImageIndex == entry.key ? 0.9 : 0.4),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildRelatedProductVariantsSection(TextTheme textTheme, ThemeData theme) {
    if (_isLoadingRelatedVariants) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16.0),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
      );
    }
    if (_product == null) return const SizedBox.shrink();

    final otherVariantsInGroup = _relatedProductGroupVariants.where((p) => p.id != _product!.id).toList();
    if (otherVariantsInGroup.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Các phiên bản khác trong dòng:", style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: otherVariantsInGroup.length,
              itemBuilder: (context, index) {
                final relatedProduct = otherVariantsInGroup[index];
                String avatarImageUrl = '';
                if(relatedProduct.imageUrl != null && relatedProduct.imageUrl!.isNotEmpty){
                  bool isFullUrl = relatedProduct.imageUrl!.startsWith('http://') || relatedProduct.imageUrl!.startsWith('https://');
                  avatarImageUrl = isFullUrl ? relatedProduct.imageUrl! : _appwriteService.getProductImageViewUrl(relatedProduct.imageUrl!);
                }

                return ActionChip(
                  avatar: avatarImageUrl.isNotEmpty
                      ? CircleAvatar( backgroundImage: NetworkImage(avatarImageUrl), radius: 12)
                      : null,
                  label: Text(
                    relatedProduct.name.length > 25 ? "${relatedProduct.name.substring(0,22)}..." : relatedProduct.name,
                    style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color),
                  ),
                  tooltip: relatedProduct.name,
                  backgroundColor: theme.chipTheme.backgroundColor?.withOpacity(0.8),
                  side: BorderSide(color: theme.dividerColor.withOpacity(0.5)),
                  onPressed: () {
                    Navigator.pushReplacementNamed( // Dùng pushReplacementNamed để không tạo thêm stack
                      context,
                      ProductDetailScreen.routeName,
                      arguments: {'appwriteProductId': relatedProduct.id, 'isAdminView': widget.isAdminView}, // Truyền isAdminView
                    );
                  },
                );
              },
              separatorBuilder: (context, index) => const SizedBox(width: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductDetailsSection(AppwriteProduct product, TextTheme textTheme, ThemeData theme, CartProvider cartP, AuthProvider authP) {
    double displayPrice = product.price;
    bool isOnSale = product.isPromotional && product.discountPercentage > 0;
    if (isOnSale) {
      displayPrice = product.price * (1 - product.discountPercentage / 100);
    }
    final AdminProductProvider adminProductProvider = Provider.of<AdminProductProvider>(context, listen:false);


    return Padding(
      padding: EdgeInsets.all(_headerPaddingHorizontal + 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.name, style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 22)),
          const SizedBox(height: 10),

          _buildRelatedProductVariantsSection(textTheme, theme),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(displayPrice),
                    style: textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.secondary),
                  ),
                  if (isOnSale && product.price > displayPrice) // Hiển thị giá gốc nếu có giảm giá
                    Text(
                      NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(product.price),
                      style: textTheme.bodyMedium?.copyWith(decoration: TextDecoration.lineThrough, color: Colors.grey[500], fontSize: 13),
                    ),
                ],
              ),
              if (product.isPromotional && product.discountTag != null && product.discountTag!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color.fromRGBO(255,0,0,1), borderRadius: BorderRadius.circular(4)),
                  child: Text(product.discountTag!, style: textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                )
            ],
          ),
          const SizedBox(height: 10),
          if (!widget.isAdminView)
            Row(
              children: [
                if (product.brand != null && product.brand!.isNotEmpty)
                  Expanded(child: Text("Thương hiệu: ${product.brand}", style: textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
              ],
            ),
          if(widget.isAdminView) ...[
            Text("Mã SP (App): ${product.appProductId}", style: textTheme.bodyMedium?.copyWith(fontSize: 12, color: Colors.grey[400])),
            Text("Mã Document: ${product.id}", style: textTheme.bodyMedium?.copyWith(fontSize: 12, color: Colors.grey[400])),
            Text("Tồn kho: ${product.inventory}", style: textTheme.bodyMedium?.copyWith(fontSize: 13)),
            Text("Danh mục ID (custom): ${product.categoryId}", style: textTheme.bodyMedium?.copyWith(fontSize: 13)),
            if (product.isPromotional)
              Text("Khuyến mãi: ${product.discountPercentage.toStringAsFixed(0)}% - Tag: ${product.discountTag ?? 'N/A'}", style: textTheme.bodyMedium?.copyWith(color: Colors.amber.shade700, fontSize: 13)),
            Text("Sản phẩm mới: ${product.isNew ? 'Có' : 'Không'}", style: textTheme.bodyMedium?.copyWith(fontSize: 13)),
            Text("Bán chạy: ${product.isBestSeller ? 'Có' : 'Không'}", style: textTheme.bodyMedium?.copyWith(fontSize: 13)),

          ],
          const SizedBox(height: 16),

          if (product.variants.isNotEmpty) ...[
            Text("Tùy chọn cho ${product.name}:", style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8.0, runSpacing: 8.0,
              children: product.variants.map((variantName) {
                bool isSelected = _selectedVariant == variantName;
                return ChoiceChip(
                  label: Text(variantName),
                  selected: isSelected,
                  onSelected: (selected) => setState(() => _selectedVariant = selected ? variantName : _selectedVariant),
                  selectedColor: theme.colorScheme.primary.withOpacity(0.25),
                  backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
                  labelStyle: TextStyle(color: isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(color: isSelected ? theme.colorScheme.primary : theme.dividerColor)
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          if (product.shortDescription != null && product.shortDescription!.isNotEmpty) ...[
            Text("Tổng quan:", style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              product.shortDescription!,
              style: textTheme.bodyLarge?.copyWith(height: 1.5, color: theme.colorScheme.onSurface.withOpacity(0.85)),
            ),
            const SizedBox(height: 16),
          ],

          Text("Mô tả chi tiết:", style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            product.detailedDescription,
            style: textTheme.bodyLarge?.copyWith(height: 1.5, color: theme.colorScheme.onSurface.withOpacity(0.85)),
          ),
          const SizedBox(height: 24),

          if (!widget.isAdminView)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleBuyNow(product, cartP, authP),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      foregroundColor: theme.colorScheme.onSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('MUA NGAY'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_shopping_cart_outlined, size: 18),
                    label: const Text('THÊM VÀO GIỎ'),
                    onPressed: () async {
                      if (!authP.isLoggedIn || authP.currentUser == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để thêm vào giỏ.")));
                        Navigator.pushNamed(context, LoginScreen.routeName);
                        return;
                      }
                      try {
                        await cartP.addItem(
                          userId: authP.currentUser!.$id,
                          appwriteProductId: product.id,
                          selectedVariant: _selectedVariant,
                          quantity: 1,
                        );
                        if(mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} ${ _selectedVariant != null ? "($_selectedVariant)" : "" } đã được thêm vào giỏ!'),
                              duration: const Duration(seconds: 2),
                              backgroundColor: theme.colorScheme.primary.withOpacity(0.9),
                            ),
                          );
                        }
                      } catch (e) {
                        if(mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Lỗi thêm vào giỏ: ${e.toString().substring(0, math.min(e.toString().length,100))}")),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection(TextTheme textTheme, ThemeData theme) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return Padding(
      padding: EdgeInsets.all(_headerPaddingHorizontal + 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Bình luận & Đánh giá (${_reviews.length})", style: textTheme.titleMedium),
          const SizedBox(height: 12),
          if (_isLoadingReviews) const Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
          if (!_isLoadingReviews && _reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Center(child: Text("Chưa có bình luận nào cho sản phẩm này.")),
            ),
          if (!_isLoadingReviews && _reviews.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _reviews.length,
              itemBuilder: (context, index) {
                final review = _reviews[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(child: const Icon(Icons.person_outline, size: 18), radius: 16, backgroundColor: theme.colorScheme.surfaceVariant),
                          const SizedBox(width: 8),
                          Text(review.userName, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                          const Spacer(),
                          Text(DateFormat('dd/MM/yyyy').format(review.createdAt), style: textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7))),
                        ],
                      ),
                      if (review.rating != null && review.rating! > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Row(
                            children: List.generate(5, (starIndex) => Icon(
                              starIndex < review.rating! ? Icons.star : Icons.star_border,
                              color: Colors.amber, size: 16,
                            )),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(review.comment, style: textTheme.bodyMedium),
                    ],
                  ),
                );
              },
              separatorBuilder: (context, index) => Divider(thickness: 0.5, color: theme.dividerColor.withOpacity(0.5)),
            ),
          const SizedBox(height: 20),
          if (authProvider.isLoggedIn) ...[
            Text("Viết đánh giá của bạn:", style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _userRatingForNewReview ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                  ),
                  onPressed: () => setState(() => _userRatingForNewReview = index + 1.0),
                );
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              decoration: InputDecoration(
                  hintText: "Nhận xét của bạn...",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  suffixIcon: IconButton(
                      icon: Icon(Icons.send_outlined, size: 20, color: theme.colorScheme.primary),
                      onPressed: () => _submitReview(context)
                  )
              ),
              maxLines: 3,
              textInputAction: TextInputAction.newline,
            ),
          ] else ... [
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pushNamed(LoginScreen.routeName),
                child: const Text("Đăng nhập để viết bình luận"),
              ),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildRatingsSection(TextTheme textTheme, ThemeData theme) {
    double averageProductRating = 0;
    if (_reviews.isNotEmpty) {
      double sum = _reviews.where((r) => r.rating != null).fold(0, (prev, review) => prev + review.rating!);
      int count = _reviews.where((r) => r.rating != null).length;
      if (count > 0) averageProductRating = sum / count;
    }

    return Padding(
      padding: EdgeInsets.all(_headerPaddingHorizontal + 6).copyWith(top:0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(averageProductRating.toStringAsFixed(1), style: textTheme.headlineSmall?.copyWith(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.amber)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < averageProductRating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                        color: Colors.amber, size: 22,
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text("Dựa trên ${_reviews.length} đánh giá", style: textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CartProvider cartP = Provider.of<CartProvider>(context, listen: false);
    final AuthProvider authP = Provider.of<AuthProvider>(context);

    PreferredSizeWidget appBar = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _navigateToHome,
      onCartPressed: () => Navigator.of(context).pushNamed(CartScreen.routeName),
      onSearchSubmitted: _handleSearchSubmitted,
    );

    if (_isLoadingProduct) {
      return Scaffold(
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_product == null) {
      return Scaffold(
        appBar: appBar,
        body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Không tìm thấy sản phẩm hoặc đã có lỗi xảy ra."),
                const SizedBox(height: 10),
                ElevatedButton(
                    onPressed: _navigateToHome,
                    child: const Text("Quay lại trang chủ"))
              ],
            )),
      );
    }

    List<String> imageSources = []; // Có thể là File ID hoặc URL
    if (_product!.imageUrl != null && _product!.imageUrl!.isNotEmpty) {
      imageSources.add(_product!.imageUrl!);
    }
    imageSources.addAll(_product!.moreImageUrls);
    // Không cần thêm placeholder vào list này, _buildImageSlider sẽ tự xử lý nếu list rỗng

    return Scaffold(
      appBar: appBar,
      floatingActionButton: widget.isAdminView
          ? FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed(
            AddEditProductScreen.routeName,
            arguments: _product,
          ).then((result) {
            if (result == true) {
              _loadProductDetails();
              Provider.of<AdminProductProvider>(context, listen: false).fetchProducts(refresh: true);
            }
          });
        },
        icon: const Icon(Icons.edit_note_outlined),
        label: const Text('Sửa Sản Phẩm'),
        backgroundColor: theme.colorScheme.secondary,
        foregroundColor: theme.colorScheme.onSecondary,
      )
          : null,
      body: RefreshIndicator(
        onRefresh: _loadAllProductData,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: _maxContentWidth),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildImageSlider(imageSources, theme),
                      _buildProductDetailsSection(_product!, theme.textTheme, theme, cartP, authP),
                      if (!widget.isAdminView) ...[
                        _buildCommentsSection(theme.textTheme, theme),
                        if (_reviews.isNotEmpty) _buildRatingsSection(theme.textTheme, theme),
                      ],
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}