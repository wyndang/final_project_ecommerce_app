import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:appwrite/appwrite.dart' as aw;

// THÊM CÁC IMPORT NÀY
import 'package:image_picker/image_picker.dart';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/models/appwrite_tour_availability.dart';
import 'package:final_project/providers/tour_provider.dart';
import 'package:final_project/providers/booking_provider.dart';

import 'package:final_project/models/appwrite_review.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/providers/auth_provider.dart';

import 'package:final_project/widgets/common_app_header.dart';

import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/features/checkout/screens/checkout_screen.dart';

import 'dart:developer' as developer;

import 'package:final_project/widgets/blurred_container.dart';

// Widget ImageGalleryViewer (Giữ nguyên - không thay đổi)
class ImageGalleryViewer extends StatefulWidget {
  final List<String> imageUrls;
  const ImageGalleryViewer({Key? key, required this.imageUrls}) : super(key: key);

  @override
  _ImageGalleryViewerState createState() => _ImageGalleryViewerState();
}
class _ImageGalleryViewerState extends State<ImageGalleryViewer> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return Container(
          height: 250,
          color: Colors.grey[800],
          child: Center(child: Icon(Icons.image_not_supported, size: 50, color: Colors.grey[600])));
    }

    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final processedUrls = widget.imageUrls.map((url) =>
    url.startsWith('http') ? url : appwriteService.getProductImageViewUrl(url)
    ).toList();

    return Column(
      children: [
        Container(
          height: 250,
          child: PageView.builder(
            itemCount: processedUrls.length,
            onPageChanged: (index) {
              setState(() { _currentIndex = index; });
            },
            itemBuilder: (context, index) {
              return Image.network(
                processedUrls[index],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey[600])),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Center(child: CircularProgressIndicator(strokeWidth: 2.0));
                },
              );
            },
          ),
        ),
        if (processedUrls.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: processedUrls.map((url) {
              int index = processedUrls.indexOf(url);
              return Container(
                width: 8.0,
                height: 8.0,
                margin: EdgeInsets.symmetric(vertical: 10.0, horizontal: 2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentIndex == index
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.withOpacity(0.5),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
// KẾT THÚC ImageGalleryViewer


class ProductDetailScreen extends StatefulWidget {
  static const routeName = '/product-detail';
  final String appwriteProductId; // Giờ là Tour ID

  final AppwriteTour? appwriteTour;

  final bool isAdminView;
  final bool allowReview;

  // orderId là bookingId
  final String? orderId;

  // THÊM: ID của review đã có (nếu sửa)
  final String? relatedReviewId;

  // (orderItemId không còn dùng, nhưng để lại cho an toàn)
  final String? orderItemId;

  const ProductDetailScreen({
    super.key,
    required this.appwriteProductId,
    this.appwriteTour,
    this.isAdminView = false,
    this.allowReview = false,
    this.orderId,
    this.orderItemId,
    this.relatedReviewId, // <-- THÊM VÀO CONSTRUCTOR
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final double _maxContentWidth = 900.0;

  late AppwriteService _appwriteService;

  AppwriteTour? _tour;
  AppwriteTourAvailability? _selectedTourAvailability;

  List<AppwriteReview> _reviews = [];
  bool _isLoading = true;
  bool _isLoadingReviews = true;
  // Giữ lại cờ này để ẩn form review nếu đã gửi thành công (cho chế độ ADD)
  bool _hasSubmittedReview = false;
  int _currentImageIndex = 0;
  final _commentController = TextEditingController();
  double _userRatingForNewReview = 0;
  bool _canUserReview = false;
  String? _error;

  // THÊM: State cho việc sửa review
  AppwriteReview? _existingReview;
  bool _isLoadingExistingReview = false;

  late bool _isReviewAllowedInternal;

  // === SỬA: State cho ảnh (dùng Wrapper class) ===
  final List<_ReviewImageWrapper> _reviewImages = [];
  final ImagePicker _picker = ImagePicker();
  // === KẾT THÚC SỬA ===

  int _numberOfPeople = 1;

  final double _headerPaddingHorizontal = 10;
  final double _headerPaddingVerticalSmall = 2.5;
  final double _searchBarHeight = 31;
  final double _mainAppBarContentHeight = 90;

  @override
  void initState() {
    super.initState();

    _isReviewAllowedInternal = widget.allowReview ||
        (widget.relatedReviewId != null && widget.relatedReviewId!.isNotEmpty);

    // === SỬA LỖI 3: Dùng _tour từ widget.appwriteTour (nếu có) để hiển thị tạm thời ===
    // Điều này giúp màn hình không bị "trống" khi chờ _loadAllTourData
    if (widget.appwriteTour != null) {
      _tour = widget.appwriteTour;
      _isLoading = false; // Hiển thị ngay lập tức
    }
    // === KẾT THÚC SỬA ===

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appwriteService = Provider.of<AppwriteService>(context, listen: false);
      _loadAllTourData();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // ... (Các hàm điều hướng _navigateToCategory, _navigateToHome, _handleSearchSubmitted giữ nguyên) ...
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
      Navigator.pop(context);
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

  Future<void> _loadAllTourData() async {
    // === SỬA LỖI 3: Chỉ set _isLoading nếu chưa có tour (từ initState) ===
    if (_tour == null) {
      setState(() {
        _isLoading = true;
      });
    }
    // Vẫn set loading cho review
    setState(() {
      _isLoadingReviews = true;
      _error = null;
    });
    // === KẾT THÚC SỬA ===

    try {
      final appwriteService =
      Provider.of<AppwriteService>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      AppwriteTour? tour;
      List<AppwriteReview> reviews = [];
      AppwriteReview? existingReviewFromFetch;

      // 1. TẢI REVIEW CŨ (Giữ nguyên)
      if (_isReviewAllowedInternal &&
          widget.relatedReviewId != null &&
          widget.relatedReviewId!.isNotEmpty) {
        setState(() {
          _isLoadingExistingReview = true;
        });
        developer.log("Bắt đầu tải review cũ ID: ${widget.relatedReviewId}", name: "TourDetailScreen.Load");
        try {
          existingReviewFromFetch =
          await appwriteService.getReviewById(widget.relatedReviewId!);

          if (existingReviewFromFetch != null) {
            _commentController.text = existingReviewFromFetch.comment;
            _userRatingForNewReview = existingReviewFromFetch.rating ?? 0;
            _hasSubmittedReview = false;
            developer.log("Đã tải thành công review cũ ID: ${widget.relatedReviewId}", name: "TourDetailScreen.Load");

            // === SỬA: TẢI ẢNH CŨ VÀO STATE ===
            setState(() {
              _reviewImages.clear(); // Xóa ảnh (nếu có)
              // Lặp qua các ID ảnh đã lưu
              for (var imageId in existingReviewFromFetch!.images) {
                _reviewImages.add(_ReviewImageWrapper(
                  isNew: false, // Đánh dấu đây là ảnh cũ
                  existingFileId: imageId,
                  // Lấy URL từ service để hiển thị
                  existingFileUrl: appwriteService.getProductImageViewUrl(imageId),
                ));
              }
            });
            // === KẾT THÚC SỬA ===

          } else {
            developer.log("Review cũ ID ${widget.relatedReviewId} không tìm thấy (Appwrite trả về null)", name: "TourDetailScreen.Load");
          }
        } catch (e) {
          developer.log("LỖI CRITICAL: Không tải được review cũ ID ${widget.relatedReviewId} bằng AppwriteService.getReviewById: $e", name: "TourDetailScreen.Load.Critical");
        }
      }

      // 2. TẢI THÔNG TIN TOUR VÀ CÁC REVIEW KHÁC

      // === SỬA LỖI 3: Luôn fetch tour mới nhất từ API ===
      // Bỏ qua cache của provider ở đây để đảm bảo dữ liệu (như isVetted) là mới nhất.
      final tourProvider = Provider.of<TourProvider>(context, listen: false);

      try {
        tour = await appwriteService.getTourByAppwriteId(widget.appwriteProductId);
      } catch (e) {
        developer.log("Lỗi fetch tour mới, thử tìm trong cache: $e", name: "TourDetailScreen.Load");
        // Nếu fetch lỗi (ví dụ: mất mạng), thử dùng cache (nếu có)
        tour = tourProvider.findById(widget.appwriteProductId);
        // Nếu vẫn null, dùng tour từ widget (nếu có)
        tour ??= widget.appwriteTour;
      }

      if(tour != null) {
        // Cập nhật lại cache trong provider với dữ liệu mới nhất
        tourProvider.addTour(tour); // Giả định addTour đã được sửa để update
      }
      // === KẾT THÚC SỬA ===

      if (tour != null) {
        reviews = await appwriteService.getReviewsForProduct(tour.id);

        // ... (Logic chọn ngày gần nhất giữ nguyên) ...
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final validDates = tour.availableDates.where((avail) {
          try {
            final d = DateTime.parse(avail.date);
            return !d.isBefore(today) && avail.slotsRemaining > 0;
          } catch (_) {
            return false;
          }
        }).toList();
        validDates.sort((a, b) => a.date.compareTo(b.date));
        if (validDates.isNotEmpty) {
          _selectedTourAvailability = validDates.first;
        } else if (tour.availableDates.isNotEmpty) {
          // Nếu không có ngày valid, nhưng vẫn có ngày (để tránh lỗi)
          _selectedTourAvailability = tour.availableDates.first;
        } else {
          _selectedTourAvailability = null;
        }
      }

      // ... (Log và setState cuối cùng giữ nguyên) ...
      setState(() {
        _existingReview = existingReviewFromFetch;
        _reviews = reviews;
        _tour = tour; // Cập nhật tour state với dữ liệu mới nhất
        _canUserReview = _isReviewAllowedInternal && authProvider.isLoggedIn;
        _isLoading = false; // Dữ liệu đã được load
        _isLoadingReviews = false;
        _isLoadingExistingReview = false;
        // Chỉ reset số người nếu ngày được chọn thay đổi
        if (_selectedTourAvailability != null && _numberOfPeople > _selectedTourAvailability!.slotsRemaining) {
          _numberOfPeople = 1;
        } else if (_numberOfPeople == 0) {
          _numberOfPeople = 1;
        }
      });
    } catch (e) {
      developer.log("Error fetching details: $e", name: "TourDetailScreen");
      setState(() {
        _isLoading = false;
        _isLoadingReviews = false;
        _isLoadingExistingReview = false;
        _error = "Không thể tải chi tiết Tour: ${e.toString()}";
      });
    }
  }

  // === THÊM MỚI: Hàm chọn ảnh ===
  Future<void> _pickImages() async {
    final int currentImageCount = _reviewImages.length;
    final int remainingSlots = 5 - currentImageCount;

    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Bạn đã đạt giới hạn 5 ảnh."),
      ));
      return;
    }

    try {
      // Mở cửa sổ chọn file
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        imageQuality: 80, // Nén ảnh
      );

      if (pickedFiles.isNotEmpty) {
        setState(() {
          // Thêm các ảnh đã chọn vào list
          _reviewImages.addAll(
              pickedFiles.take(remainingSlots).map((file) => _ReviewImageWrapper(
                isNew: true, // Đánh dấu đây là ảnh mới
                newFile: file,
              ))
          );
        });
      }
    } catch (e) {
      developer.log("Lỗi khi chọn ảnh: $e", name: "ImagePicker");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Lỗi khi chọn ảnh: ${e.toString()}"),
      ));
    }
  }


  // === SỬA: Logic _submitReview (Xử lý upload) ===
  Future<void> _submitReview(BuildContext dialogContext) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    // ... (Các bước kiểm tra (login, comment, rating) giữ nguyên) ...
    if (!authProvider.isLoggedIn || authProvider.currentUser == null) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để đánh giá.")));
      Navigator.of(dialogContext).pushNamed(LoginScreen.routeName);
      return;
    }
    if (_commentController.text.isEmpty) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng nhập bình luận.")));
      return;
    }
    if (_userRatingForNewReview == 0) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Vui lòng chọn số sao.")));
      return;
    }
    if (_existingReview == null && widget.orderId == null) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Lỗi: Không tìm thấy thông tin booking để tạo đánh giá.")));
      return;
    }

    // Hiển thị loading chung
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_existingReview != null ? "Đang cập nhật đánh giá..." : "Đang gửi đánh giá...")));

    try {
      AppwriteReview? resultingReview;

      // === SỬA: XỬ LÝ UPLOAD ẢNH ===
      List<String> finalImageIds = [];

      // Đếm số ảnh mới cần upload
      final newImagesToUpload = _reviewImages.where((img) => img.isNew).toList();
      int uploadedCount = 0;

      for (var imageWrapper in _reviewImages) {
        if (imageWrapper.isNew) {
          // 1. Đây là ảnh MỚI, cần upload
          uploadedCount++;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đang tải ảnh lên... ($uploadedCount/${newImagesToUpload.length})")));

          try {
            // GIẢ SỬ: Dùng chung bucket với product
            // BẠN CẦN THAY ID BUCKET CỦA BẠN VÀO ĐÂY
            final file = await _appwriteService.uploadImageToBucket(
                imageWrapper.newFile!,
                "AVATARS_BUCKET_ID" // <-- GIỮ NGUYÊN ID BUCKET ẢNH CỦA BẠN
            );
            finalImageIds.add(file.$id);
          } catch (e) {
            developer.log("Lỗi upload 1 ảnh review: $e", name: "SubmitReview");
            // Có thể bỏ qua hoặc báo lỗi
          }
        } else {
          // 2. Đây là ảnh CŨ, chỉ cần giữ lại ID
          finalImageIds.add(imageWrapper.existingFileId!);
        }
      }
      // === KẾT THÚC XỬ LÝ ẢNH ===

      // Cập nhật lại SnackBar
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_existingReview != null ? "Đang cập nhật đánh giá..." : "Đang gửi đánh giá...")));

      if (_existingReview != null) {
        // === LOGIC SỬA (UPDATE) ===
        resultingReview = await _appwriteService.updateTourReview(
          reviewId: _existingReview!.id,
          userId: authProvider.currentUser!.$id,
          comment: _commentController.text,
          rating: _userRatingForNewReview,
          images: finalImageIds, // <-- Dùng list ID cuối cùng
        );
      } else {
        // === LOGIC TẠO MỚI (ADD) ===
        resultingReview = await _appwriteService.addTourReview(
          tourId: widget.appwriteProductId,
          bookingId: widget.orderId!,
          userId: authProvider.currentUser!.$id,
          userName: authProvider.currentUser!.name.isNotEmpty ? authProvider.currentUser!.name : "Khách ẩn danh",
          comment: _commentController.text,
          rating: _userRatingForNewReview,
          images: finalImageIds, // <-- Dùng list ID cuối cùng
        );
      }

      if (mounted && resultingReview != null) {
        Provider.of<BookingProvider>(context, listen: false).fetchUserBookings(refresh: true);

        _commentController.clear();
        setState(() {
          _userRatingForNewReview = 0;
          _hasSubmittedReview = true;
          _existingReview = null;
          _reviewImages.clear(); // <-- SỬA: Xóa list wrapper
        });

        FocusScope.of(dialogContext).unfocus();
        ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text("Cảm ơn bạn đã đánh giá/cập nhật!")));

        _loadAllTourData(); // Tải lại danh sách reviews
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text("Lỗi khi gửi đánh giá: ${e.toString()}")));
    }
  }

  // ... (Hàm _incrementPeople, _decrementPeople giữ nguyên) ...
  void _incrementPeople() {
    if (_tour == null) return;
    int maxSlots = _selectedTourAvailability?.slotsRemaining ?? 0;
    if (maxSlots == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng chọn ngày khởi hành còn trống chỗ.")),
      );
      return;
    }
    if (_numberOfPeople < maxSlots) {
      setState(() { _numberOfPeople++; });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Chỉ còn lại $maxSlots vé cho ngày này.")),
      );
    }
  }

  void _decrementPeople() {
    if (_numberOfPeople > 1) {
      setState(() { _numberOfPeople--; });
    }
  }

  // ========================================================
  // === SỬA LỖI GUEST CHECKOUT ===
  // ========================================================
  void _handleBookNow() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // [ĐÃ XÓA] Khối 'if (!authProvider.isLoggedIn)' đã bị xóa
    // Giờ đây, guest có thể đi tiếp

    // Giữ nguyên tất cả các bước xác thực (validation)
    if (_tour == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không tìm thấy thông tin tour.")),
      );
      return;
    }
    if (_selectedTourAvailability == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng chọn ngày khởi hành.")),
      );
      return;
    }
    final now = DateTime.now();
    final todayNormalized = DateTime(now.year, now.month, now.day);
    final selectedDate = DateTime.parse(_selectedTourAvailability!.date);
    if (selectedDate.isBefore(todayNormalized)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ngày đã chọn không hợp lệ (trong quá khứ).")),
      );
      return;
    }
    if (_numberOfPeople > _selectedTourAvailability!.slotsRemaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Không đủ vé. Chỉ còn ${_selectedTourAvailability!.slotsRemaining} chỗ.")),
      );
      return;
    }

    // Điều hướng đến CheckoutScreen
    // Tệp checkout_screen.dart của bạn đã tự động xử lý guest
    // bằng cách kiểm tra authProvider.isLoggedIn
    Navigator.pushNamed(
        context,
        CheckoutScreen.routeName,
        arguments: {
          'isBookingFlow': true,
          'tour': _tour,
          'selectedDate': selectedDate,
          'numberOfPeople': _numberOfPeople,
          // (Thêm 'isGuest' là không bắt buộc vì checkout_screen.dart
          // tự kiểm tra, nhưng nó làm code rõ ràng hơn)
          'isGuest': !authProvider.isLoggedIn,
        }
    );
  }
  // ========================================================
  // === KẾT THÚC SỬA LỖI ===
  // ========================================================


  Widget _buildImageSlider(List<String> imageSources, ThemeData theme) {
    if (imageSources.isEmpty) {
      return Container(
        height: 300,
        width: double.infinity,
        color: Colors.black.withOpacity(0.5),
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
                    developer.log('Error loading slider image: $imageUrl, Error: $error', name: "ProductDetailScreen.ImageError");
                    return Center(child: Icon(Icons.broken_image_outlined, size: 50, color: Colors.grey[600]));
                  },
                ),
              ),
            );
          }).toList(),
          options: CarouselOptions(
            height: 300,
            autoPlay: imageSources.length > 1,
            autoPlayInterval: const Duration(seconds: 5),
            aspectRatio: 16 / 10,
            viewportFraction: 0.9,
            enlargeCenterPage: true,
            enlargeFactor: 0.18,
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

  // <<< PHẦN QUAN TRỌNG 1: _buildCommentsSection >>>
  Widget _buildCommentsSection(TextTheme textTheme, ThemeData theme) {
    Widget reviewInputSection;

    if (widget.isAdminView) {
      reviewInputSection = const SizedBox.shrink();
    }
    // (Logic if-else cho _isReviewAllowedInternal giữ nguyên)
    else if (_isReviewAllowedInternal && !_hasSubmittedReview) {
      reviewInputSection = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              _existingReview != null ? "Sửa đánh giá của bạn:" : "Viết đánh giá của bạn:",
              style: textTheme.titleSmall
          ),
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

          // === SỬA: UI HIỂN THỊ ẢNH ĐÃ CHỌN (TỪ WRAPPER) ===
          if (_reviewImages.isNotEmpty)
            SizedBox(
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _reviewImages.length,
                itemBuilder: (ctx, index) {
                  final imageWrapper = _reviewImages[index];

                  Widget imageWidget;
                  if (imageWrapper.isNew) {
                    // Ảnh mới (từ XFile)
                    imageWidget = kIsWeb
                        ? Image.network(imageWrapper.newFile!.path, width: 70, height: 70, fit: BoxFit.cover)
                        : Image.file(File(imageWrapper.newFile!.path), width: 70, height: 70, fit: BoxFit.cover);
                  } else {
                    // Ảnh cũ (từ URL)
                    imageWidget = Image.network(
                      imageWrapper.existingFileUrl!,
                      width: 70, height: 70, fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        width: 70, height: 70,
                        color: Colors.grey.shade800,
                        child: Icon(Icons.broken_image, color: Colors.grey.shade600),
                      ),
                      loadingBuilder: (c, child, progress) =>
                      progress == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: imageWidget,
                        ),
                        Positioned(
                          top: -10, right: -10,
                          child: Material(
                            color: Colors.transparent,
                            child: IconButton(
                              iconSize: 18,
                              splashRadius: 18,
                              icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                              onPressed: () {
                                setState(() {
                                  _reviewImages.removeAt(index);
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 8),

          // SỬA: Nút thêm ảnh
          OutlinedButton.icon(
            onPressed: _pickImages, // <-- Gọi hàm _pickImages
            icon: Icon(Icons.add_a_photo_outlined, size: 18),
            label: Text("Đính kèm ảnh (Tối đa 5)"),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: theme.dividerColor.withOpacity(0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ),
          const SizedBox(height: 12),
          // === KẾT THÚC SỬA UI CHỌN ẢNH ===

          TextField(
            controller: _commentController,
            decoration: InputDecoration(
              hintText: "Bình luận của bạn...",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(50.0)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              suffixIcon: IconButton(
                icon: Icon(Icons.send_outlined, size: 20, color: theme.colorScheme.primary),
                onPressed: () => _submitReview(context),
              ),
            ),
            maxLines: 3,
            textInputAction: TextInputAction.newline,
          ),
        ],
      );
    }
    // ... (Khối else cho _hasSubmittedReview giữ nguyên) ...
    else {
      reviewInputSection = Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
        child: Center(
          child: Text(
            _hasSubmittedReview
                ? "Bạn đã gửi đánh giá cho Tour này."
                : "Để đánh giá, vui lòng truy cập Lịch sử Booking và chọn 'Đánh giá' cho Tour đã hoàn thành.",
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
          ),
        ),
      );
    }

    // === SỬA: Logic hiển thị danh sách review ===
    final int totalReviews = _reviews.length;
    final int reviewsToShow = math.min(totalReviews, 3);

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
              child: Center(child: Text("Chưa có đánh giá nào cho Tour này.")),
            ),

          // <<< ĐÂY LÀ PHẦN QUAN TRỌNG NHẤT >>>
          // Đảm bảo bạn đang gọi `_ReviewItemWidget` (được định nghĩa ở cuối file)
          // chứ không phải code `Padding(child: Column(...))` cũ.
          if (!_isLoadingReviews && _reviews.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: reviewsToShow,
              itemBuilder: (context, index) {
                final review = _reviews[index];
                // Gọi widget con
                return _ReviewItemWidget(
                    review: review,
                    appwriteService: _appwriteService
                );
              },
              separatorBuilder: (context, index) => Divider(thickness: 0.5, color: theme.dividerColor.withOpacity(0.5)),
            ),

          if (!_isLoadingReviews && totalReviews > 3) ...[
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => _showAllReviewsBottomSheet(context),
                child: Text("Xem tất cả $totalReviews đánh giá"),
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 10),

          if (_isLoadingExistingReview)
            const Center(child: Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(strokeWidth: 2.0),
            ))
          else
            reviewInputSection,
        ],
      ),
    );
  }

  // ... (Hàm _buildRatingsSection giữ nguyên) ...
  Widget _buildRatingsSection(TextTheme textTheme, ThemeData theme) {
    double averageTourRating = 0;
    if (_reviews.isNotEmpty) {
      double sum = _reviews.where((r) => r.rating != null).fold(0, (prev, review) => prev + review.rating!);
      int count = _reviews.where((r) => r.rating != null).length;
      if (count > 0) averageTourRating = sum / count;
    }

    return Padding(
      padding: EdgeInsets.all(_headerPaddingHorizontal + 6).copyWith(top: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(averageTourRating.toStringAsFixed(1), style: textTheme.headlineSmall?.copyWith(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.amber)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(5, (index) {
                      double rating = averageTourRating;
                      IconData iconData;

                      if (rating >= index + 1) {
                        iconData = Icons.star_rounded;
                      } else if (rating > index) {
                        iconData = Icons.star_half_rounded;
                      } else {
                        iconData = Icons.star_border_rounded;
                      }

                      return Icon(
                        iconData,
                        color: Colors.amber,
                        size: 22,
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

  // === (Hàm _showAllReviewsBottomSheet giữ nguyên) ===
  void _showAllReviewsBottomSheet(BuildContext context) {
    if (_tour == null) return;

    final appwriteService = Provider.of<AppwriteService>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          builder: (BuildContext sheetContext, ScrollController scrollController) {
            return _AllReviewsPaginatedContent(
              tourId: _tour!.id,
              appwriteService: appwriteService,
              scrollController: scrollController,
            );
          },
        );
      },
    );
  }

  // ... (Hàm build giữ nguyên) ...
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AuthProvider authP = Provider.of<AuthProvider>(context);

    const double kMobileLayoutBreakpoint = 600.0;

    PreferredSizeWidget appBar = FixedHeaderPart(
      mainAppBarContentHeight: _mainAppBarContentHeight,
      headerPaddingHorizontal: _headerPaddingHorizontal,
      headerPaddingVerticalSmall: _headerPaddingVerticalSmall,
      searchBarHeight: _searchBarHeight,
      onSwitchToLandingMode: _navigateToHome,
      onSearchSubmitted: _handleSearchSubmitted,
      onCategorySelected: (catId, catName) => _navigateToCategory(context, catId, catName),
      selectedCategoryId: _tour?.categoryId,
    );

    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_tour == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Tour không tìm thấy hoặc đã xảy ra lỗi."),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _navigateToHome,
                child: const Text("Về trang chủ"),
              ),
            ],
          ),
        ),
      );
    }

    Widget bodyContent;
    FloatingActionButton? fab;
    List<String> imageSources = _tour!.images;

    bodyContent = _buildTourDetail(context, theme, MediaQuery.of(context).size.width > kMobileLayoutBreakpoint, _tour!);
    fab = null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      floatingActionButton: fab,
      body: RefreshIndicator(
        onRefresh: _loadAllTourData,
        child: bodyContent,
      ),
    );
  }


  // === SỬA LỖI 1: _buildTourDetail ===
  Widget _buildTourDetail(BuildContext context, ThemeData theme, bool isWebView, AppwriteTour tour) {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);
    // Định dạng ngày
    final dateFormatter = DateFormat('dd/MM/yyyy', 'vi_VN');

    // === THÊM MỚI: Widget Huy hiệu ===
    Widget vettedBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2F1), // Màu xanh nhạt (teal 50)
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.teal.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user, color: Colors.teal.shade800, size: 18),
          const SizedBox(width: 8),
          Text(
            "Đã thẩm định 5 bước bởi GoLoca",
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.teal.shade900,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
    // === KẾT THÚC THÊM MỚI ===


    final mainContent = SingleChildScrollView(
      padding: EdgeInsets.all(isWebView ? 24 : 16),
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: BlurredContainer(
            padding: EdgeInsets.all(isWebView ? 24 : 16),
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tour.name, style: theme.textTheme.headlineSmall?.copyWith(fontFamily: 'Sixtyfour')),

                // === SỬA LỖI 3: Hiển thị huy hiệu (logic đã có từ lần trước) ===
                if (tour.isVetted) ...[
                  const SizedBox(height: 12),
                  vettedBadge,
                ],
                // === KẾT THÚC SỬA ===

                SizedBox(height: 16),
                Hero(
                  tag: 'tour_image_${tour.id}', // Phải khớp với tag trong _TourCard
                  child: ImageGalleryViewer(imageUrls: tour.images),
                ),
                SizedBox(height: 24),
                // === SỬA LỖI 1: Xóa bỏ ImageGalleryViewer bị lặp ===
                // ImageGalleryViewer(imageUrls: tour.images), // Dòng này đã bị xóa
                // SizedBox(height: 24), // Dòng này đã bị xóa
                // === KẾT THÚC SỬA ===
                Text("Mô tả trải nghiệm", style: theme.textTheme.titleLarge),
                SizedBox(height: 8),
                Text(tour.description, style: theme.textTheme.bodyLarge),
                SizedBox(height: 24),

                // =======================================================
                // === HÀM ĐÃ SỬA LỖI NẰM Ở ĐÂY ===
                _buildDateSelector(context, theme, tour),
                // =======================================================

                _buildInfoRow(context, Icons.location_on, "Địa điểm", tour.location),
                _buildInfoRow(context, Icons.access_time, "Thời lượng", tour.duration),
                if (tour.meetingPoint != null && tour.meetingPoint!.isNotEmpty)
                  _buildInfoRow(context, Icons.people, "Điểm tập trung", tour.meetingPoint!),

                _buildInfoRow(
                    context,
                    Icons.confirmation_number_outlined,
                    "Số vé còn lại",
                    _selectedTourAvailability != null
                        ? "${_selectedTourAvailability!.slotsRemaining} vé"
                        : "Vui lòng chọn ngày"
                ),

                SizedBox(height: 24),
                Text("Đặt chỗ", style: theme.textTheme.titleLarge),
                SizedBox(height: 16),

                _buildPeopleSelector(context, theme, tour.slotsPerDay),
                SizedBox(height: 24),
                const Divider(height: 20, thickness: 0.5),
                if (_reviews.isNotEmpty) _buildRatingsSection(theme.textTheme, theme),
                _buildCommentsSection(theme.textTheme, theme),
              ],
            ),
          ),
        ),
      ),
    );

    final stickyBookingButton = BlurredContainer(
      borderRadius: BorderRadius.zero,
      padding: const EdgeInsets.all(16.0).copyWith(bottom: 24),
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth - 48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Tổng cộng cho ${_numberOfPeople} người:", style: theme.textTheme.labelSmall),
                  SizedBox(height: 4),
                  Text(
                    formatter.format(tour.price * _numberOfPeople),
                    style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontSize: 20
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: _handleBookNow,
                child: Text("Đặt ngay"),
                style: theme.elevatedButtonTheme.style?.copyWith(
                  backgroundColor: MaterialStateProperty.all(theme.colorScheme.primary),
                  foregroundColor: MaterialStateProperty.all(Colors.black),
                  padding: MaterialStateProperty.all(EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                ),
              )
            ],
          ),
        ),
      ),
    );

    return Column(
      children: [
        Expanded(child: mainContent),
        if (!_isReviewAllowedInternal)
          stickyBookingButton,
      ],
    );
  }
  // === KẾT THÚC SỬA: _buildTourDetail ===


  // ===================================================================
  // === BẮT ĐẦU PHẦN SỬA LỖI DROPUPDOWN ===
  // ===================================================================
  Widget _buildDateSelector(BuildContext context, ThemeData theme, AppwriteTour tour) {
    final dateFormatter = DateFormat('dd/MM/yyyy', 'vi_VN');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 1. Lọc danh sách ngày hợp lệ (giữ nguyên)
    final validDates = tour.availableDates.where((avail) {
      try {
        final d = DateTime.parse(avail.date);
        return !d.isBefore(today) && avail.slotsRemaining > 0;
      } catch (_) { return false; }
    }).toList();
    validDates.sort((a, b) => a.date.compareTo(b.date));

    // 2. Xử lý khi không có ngày nào
    if (validDates.isEmpty) {
      return _buildInfoRow(context, Icons.calendar_today, "Ngày khởi hành", "Đã hết lịch khả dụng");
    }

    // === PHẦN SỬA LỖI QUAN TRỌNG ===
    AppwriteTourAvailability? currentValidSelection;
    final String? previouslySelectedDateString = _selectedTourAvailability?.date;

    if (previouslySelectedDateString != null) {
      // 3. Cố gắng tìm một item TRONG LIST MỚI (validDates) có date
      // khớp với date đã chọn TRƯỚC ĐÓ.
      try {
        // Dùng firstWhere để tìm, nếu không thấy sẽ ném lỗi
        currentValidSelection = validDates.firstWhere(
                (d) => d.date == previouslySelectedDateString
        );
      } catch (e) {
        // Không tìm thấy (hoặc lỗi) -> currentValidSelection vẫn là null
        developer.log("Ngày đã chọn trước đó ($previouslySelectedDateString) không còn hợp lệ.", name: "DateSelector");
      }
    }

    // 4. Nếu không có ngày nào khớp (hoặc chưa chọn từ đầu),
    // thì mặc định chọn ngày đầu tiên trong list.
    currentValidSelection ??= validDates.first;

    // 5. Cập nhật lại state chính (_selectedTourAvailability)
    // để khớp với đối tượng MỚI
    // (Dùng addPostFrameCallback để tránh lỗi setState-during-build)
    if (_selectedTourAvailability?.date != currentValidSelection.date) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _selectedTourAvailability = currentValidSelection;
            _numberOfPeople = 1; // Reset số người khi ngày thay đổi
          });
        }
      });
    }
    // === KẾT THÚC PHẦN SỬA LỖI ===

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.calendar_today, size: 20, color: theme.colorScheme.primary),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Ngày khởi hành", style: theme.textTheme.labelSmall),
                SizedBox(height: 4),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<AppwriteTourAvailability>(
                      value: currentValidSelection, // Dùng đối tượng đã được xác thực
                      isExpanded: true,
                      hint: Text("Chọn ngày"),
                      items: validDates.map((avail) {
                        final date = DateTime.parse(avail.date);
                        return DropdownMenuItem<AppwriteTourAvailability>(
                          value: avail, // 'value' khớp với 1 item trong 'items'
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(dateFormatter.format(date)),
                              Text(
                                  "Còn: ${avail.slotsRemaining}",
                                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey)
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedTourAvailability = value;
                            _numberOfPeople = 1;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
  // ===================================================================
  // === KẾT THÚC PHẦN SỬA LỖI ===
  // ===================================================================

  Widget _buildPeopleSelector(BuildContext context, ThemeData theme, int maxSlots) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Số lượng người:", style: theme.textTheme.bodyLarge),
        Container(
          decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.5),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: theme.dividerColor)
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.remove),
                onPressed: _decrementPeople,
                color: _numberOfPeople > 1 ? theme.colorScheme.onSurface : Colors.grey,
              ),
              Text(
                '$_numberOfPeople',
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
              ),
              IconButton(
                icon: Icon(Icons.add),
                onPressed: _incrementPeople,
                color: (_selectedTourAvailability != null && _numberOfPeople < _selectedTourAvailability!.slotsRemaining)
                    ? theme.colorScheme.onSurface
                    : Colors.grey,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
    );
  }
}

// === THÊM MỚI: Lớp Wrapper cho ảnh ===
// Lớp này giúp quản lý ảnh nào là ảnh cũ (đã upload) và ảnh nào là ảnh mới (chờ upload)
class _ReviewImageWrapper {
  final XFile? newFile; // Ảnh mới (đang chờ upload)
  final String? existingFileId; // ID ảnh cũ (đã có trên server)
  final String? existingFileUrl; // URL ảnh cũ (để hiển thị)
  final bool isNew;

  _ReviewImageWrapper({
    this.newFile,
    this.existingFileId,
    this.existingFileUrl,
    required this.isNew,
  });
}


// === SỬA LỖI 2: _ReviewItemWidget (thay đổi onTap) ===
class _ReviewItemWidget extends StatelessWidget {
  final AppwriteReview review;
  final AppwriteService appwriteService;

  const _ReviewItemWidget({
    Key? key,
    required this.review,
    required this.appwriteService,
  }) : super(key: key);

  // === THÊM MỚI: Hàm gọi dialog ===
  void _showReviewImageDialog(BuildContext context, List<String> imageUrls, int initialIndex) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return _ReviewImageDialog(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        );
      },
    );
  }
  // === KẾT THÚC THÊM MỚI ===

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    // === THAY ĐỔI: Lấy tất cả URL ảnh trước ===
    final List<String> allImageUrls = review.images
        .map((id) => appwriteService.getProductImageViewUrl(id))
        .toList();
    // === KẾT THÚC THAY ĐỔI ===

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(child: const Icon(Icons.person_outline, size: 18), radius: 16, backgroundColor: Colors.black.withOpacity(0.5)),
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
                children: List.generate(5, (starIndex) {
                  double rating = review.rating!;
                  IconData iconData;
                  if (rating >= starIndex + 1) iconData = Icons.star;
                  else if (rating > starIndex) iconData = Icons.star_half;
                  else iconData = Icons.star_border;
                  return Icon(iconData, color: Colors.amber, size: 16);
                }),
              ),
            ),
          const SizedBox(height: 6),
          Text(review.comment, style: textTheme.bodyMedium),

          // === LOGIC HIỂN THỊ ẢNH ĐÍNH KÈM (ĐÃ CẬP NHẬT) ===
          if (allImageUrls.isNotEmpty) ...[ // <-- Dùng list đã xử lý
            const SizedBox(height: 8),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: allImageUrls.length, // <-- Dùng list đã xử lý
                itemBuilder: (ctx, imgIndex) {
                  final imageUrl = allImageUrls[imgIndex]; // <-- Dùng list đã xử lý

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    // === THAY ĐỔI: Thêm GestureDetector ===
                    child: GestureDetector(
                      onTap: () {
                        // === SỬA LỖI 2: Gọi dialog mới ===
                        _showReviewImageDialog(context, allImageUrls, imgIndex);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: Image.network(
                          imageUrl,
                          height: 80,
                          width: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(
                            height: 80, width: 80,
                            color: Colors.grey[800],
                            child: Icon(Icons.broken_image, size: 30, color: Colors.grey[600]),
                          ),
                          loadingBuilder: (c, child, progress) =>
                          progress == null ? child : Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                        ),
                      ),
                    ),
                    // === KẾT THÚC THAY ĐỔI ===
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}


// === (Widget con _AllReviewsPaginatedContent giữ nguyên) ===
class _AllReviewsPaginatedContent extends StatefulWidget {
  final String tourId;
  final AppwriteService appwriteService;
  final ScrollController scrollController;

  const _AllReviewsPaginatedContent({
    Key? key,
    required this.tourId,
    required this.appwriteService,
    required this.scrollController,
  }) : super(key: key);

  @override
  State<_AllReviewsPaginatedContent> createState() => _AllReviewsPaginatedContentState();
}

class _AllReviewsPaginatedContentState extends State<_AllReviewsPaginatedContent> {
  final List<AppwriteReview> _reviews = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;
  int _currentPage = 0;
  final int _reviewsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _fetchReviews(refresh: true);
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (widget.scrollController.position.pixels >=
        widget.scrollController.position.maxScrollExtent * 0.9) {
      _fetchReviews();
    }
  }

  Future<void> _fetchReviews({bool refresh = false}) async {
    if (refresh) {
      if (_isLoading) return;
      setState(() {
        _isLoading = true;
        _currentPage = 0;
        _reviews.clear();
        _hasMore = true;
        _error = null;
      });
    } else {
      if (_isLoading || _isLoadingMore || !_hasMore) return;
      setState(() { _isLoadingMore = true; });
    }

    try {
      final newReviews = await widget.appwriteService.getReviewsForProductPaginated(
        widget.tourId,
        _reviewsPerPage,
        _currentPage * _reviewsPerPage,
      );

      if (newReviews.length < _reviewsPerPage) {
        _hasMore = false;
      }

      _currentPage++;
      setState(() {
        _reviews.addAll(newReviews);
      });

    } catch (e) {
      setState(() { _error = "Lỗi tải đánh giá: ${e.toString()}"; });
      developer.log("Error fetching paginated reviews: $e", name: "AllReviewsSheet");
    }

    setState(() {
      _isLoading = false;
      _isLoadingMore = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16.0),
          topRight: Radius.circular(16.0),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0).copyWith(bottom: 8.0),
            child: Text(
              "Tất cả đánh giá",
              style: theme.textTheme.titleLarge,
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _fetchReviews(refresh: true),
              child: Builder(
                  builder: (context) {
                    if (_isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (_error != null) {
                      return Center(child: Text(_error!));
                    }
                    if (_reviews.isEmpty) {
                      return const Center(child: Text("Chưa có đánh giá nào."));
                    }

                    return ListView.separated(
                      controller: widget.scrollController,
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _reviews.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _reviews.length) {
                          return _isLoadingMore
                              ? const Center(child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(strokeWidth: 2.0),
                          ))
                              : const SizedBox.shrink();
                        }

                        final review = _reviews[index];
                        // Widget này cũng được dùng ở đây
                        return _ReviewItemWidget(
                          review: review,
                          appwriteService: widget.appwriteService,
                        );
                      },
                      separatorBuilder: (context, index) => Divider(thickness: 0.5, color: theme.dividerColor.withOpacity(0.5)),
                    );
                  }
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// === SỬA LỖI 2: XÓA BỎ _ReviewImageGalleryPopup ===
// class _ReviewImageGalleryPopup extends ... (ĐÃ XÓA)


// === SỬA LỖI 2: THÊM MỚI _ReviewImageDialog ===
class _ReviewImageDialog extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _ReviewImageDialog({
    Key? key,
    required this.imageUrls,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<_ReviewImageDialog> createState() => _ReviewImageDialogState();
}

class _ReviewImageDialogState extends State<_ReviewImageDialog> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Giới hạn kích thước dialog
    final double screenWidth = MediaQuery.of(context).size.width;

    // 2. Tính toán chiều rộng dialog, nhưng dùng .clamp() để đặt giới hạn
    // Nó sẽ là 90% màn hình, nhưng TỐI ĐA là 560px.
    final double dialogWidth = (screenWidth * 0.9).clamp(0.0, 560.0);

    // 3. Tính chiều cao dựa trên chiều rộng đã được giới hạn
    final double dialogHeight = dialogWidth / (4/3); // Tỷ lệ 4:3

    return AlertDialog(
      // Xóa padding mặc định
      contentPadding: EdgeInsets.zero,
      // Thêm padding cho nội dung bên trong
      content: Container(
        width: dialogWidth,
        height: dialogHeight + 60, // Thêm không gian cho title và dots
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title (Tên + Nút X)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Ảnh (${_currentIndex + 1}/${widget.imageUrls.length})",
                    style: theme.textTheme.titleMedium,
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
            // PageView
            SizedBox(
              height: dialogHeight - 40, // Trừ bớt chiều cao title
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.imageUrls.length,
                onPageChanged: (index) {
                  setState(() { _currentIndex = index; });
                },
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    panEnabled: false,
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Center(
                      child: Image.network(
                        widget.imageUrls[index],
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey[600])),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Center(child: CircularProgressIndicator(strokeWidth: 2.0));
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            // Dots
            if (widget.imageUrls.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: widget.imageUrls.map((url) {
                  int index = widget.imageUrls.indexOf(url);
                  return Container(
                    width: 8.0,
                    height: 8.0,
                    margin: EdgeInsets.symmetric(vertical: 10.0, horizontal: 2.0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentIndex == index
                          ? theme.colorScheme.primary
                          : Colors.grey.withOpacity(0.5),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
      // Xóa actions (đã có nút X ở title)
      actions: [],
    );
  }
}
// === KẾT THÚC SỬA LỖI 2 ===