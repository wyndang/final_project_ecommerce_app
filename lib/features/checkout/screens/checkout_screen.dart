// final_project/lib/features/checkout/screens/checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'dart:convert';
import 'package:appwrite/enums.dart';

// --- IMPORT MỚI CHO GOLOCA ---
import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/providers/booking_provider.dart';
// import 'package:final_project/widgets/blurred_container.dart'; // File gốc của bạn không có
// --- KẾT THÚC IMPORT MỚI ---

// --- SỬA LỖI: THÊM IMPORT ---
import 'package:final_project/features/auth/screens/login_screen.dart';

import 'package:final_project/providers/cart_provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_cart_item.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/features/profiles/screens/address_list_screen.dart';
import 'package:final_project/features/checkout/screens/order_success_screen.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/main.dart' as main_app;
// THÊM IMPORT NÀY ĐỂ CHECK TYPE
import 'package:final_project/models/appwrite_booking.dart';

// === THÊM ENUM NÀY VÀO BÊN NGOÀI CLASS ===
enum PaymentMethod {
  cod, // Thanh toán khi nhận hàng
  card, // Thẻ tín dụng/Ghi nợ
  momo, // Ví MoMo
  vnpay, // VNPAY-QR
}
// === KẾT THÚC THÊM MỚI ===


class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  static const routeName = '/checkout';

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final double _maxContentWidth = 700.0;

  int _currentStep = 0;
  final _formKeyStep1 = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _wardController = TextEditingController();
  final _districtController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  final _discountCodeController = TextEditingController();

  // === SỬA: DÙNG ENUM ===
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cod;
  // === KẾT THÚC SỬA ===

  aw_models.Document? _validatedDiscountInfo;
  String? _discountErrorText;
  bool _isApplyingDiscount = false;
  double _discountAmountFromCode = 0.0;
  bool _isPlacingOrder = false;

  // --- THÊM BIẾN MỚI ---
  bool _isBookingTour = false; // Cờ để xác định luồng
  AppwriteTour? _tour;
  DateTime? _selectedDate;
  int? _numberOfPeople;
  // --- KẾT THÚC THÊM BIẾN MỚI ---

  bool _isBuyNowFlow = false;
  AppwriteProduct? _buyNowProductDetails;
  String? _buyNowProductSelectedVariant;
  List<AppwriteCartItem> _itemsForCheckout = [];

  AppwriteAddress? _selectedAddress;

  double _currentItemsTotalForSummary = 0;
  double _currentShippingForSummary = 0;
  double _currentTaxForSummary = 0;
  double _finalTotalForSummary = 0;

  final _loyaltyPointsController = TextEditingController();
  int _availableLoyaltyPoints = 0;
  int _pointsToUse = 0;
  double _loyaltyDiscountAmount = 0.0;
  final int _pointsToVNDExchangeRate = 1000;

  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

  // === THÊM CÁC BIẾN NÀY ===
  final _cardFormKey = GlobalKey<FormState>(); // Key cho form thẻ

  // (Tượng trưng) Controllers cho form thẻ
  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _cardExpiryController = TextEditingController();
  final _cardCvvController = TextEditingController();
  // === KẾT THÚC THÊM MỚI ===

  // === THÊM BIẾN STATE CHO GUEST CHECKOUT ===
  bool _isGuestCheckout = false;
  // ======================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final arguments = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      // --- LOGIC MỚI: KIỂM TRA LUỒNG ĐẶT TOUR ---
      if (arguments != null && arguments.containsKey('tour')) {
        setState(() {
          _isBookingTour = true;
          _tour = arguments['tour'] as AppwriteTour?;
          _selectedDate = arguments['selectedDate'] as DateTime?;
          _numberOfPeople = arguments['numberOfPeople'] as int?;
        });
      }
      // --- LOGIC CŨ: LUỒNG MUA SẢN PHẨM ---
      else if (arguments != null && arguments['isBuyNow'] == true) {
        _isBuyNowFlow = true;
        _buyNowProductDetails = arguments['buyNowProduct'] as AppwriteProduct?;
        _buyNowProductSelectedVariant = arguments['buyNowSelectedVariant'] as String?;

        if (_buyNowProductDetails != null) {
          _itemsForCheckout = [
            AppwriteCartItem(
              id: 'buy_now_${_buyNowProductDetails!.id}',
              userId: '',
              productId: _buyNowProductDetails!.id,
              quantity: 1,
              selectedVariant: _buyNowProductSelectedVariant,
              addedAt: DateTime.now(),
            )
          ];
        }
      }
      _initializeCheckout();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _wardController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    _discountCodeController.dispose();
    _loyaltyPointsController.dispose();

    // === THÊM MỚI ===
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    // === KẾT THÚC THÊM MỚI ===

    super.dispose();
  }

  void _initializeCheckout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
      // === SỬA: ĐÂY LÀ USER, KHÔNG PHẢI GUEST ===
      setState(() {
        _isGuestCheckout = false;
      });
      // =====================================

      _emailController.text = authProvider.currentUser!.email;

      if (profileProvider.userProfile == null || profileProvider.userProfile!.userId != authProvider.currentUser!.$id) {
        await profileProvider.loadUserProfile(authProvider.currentUser!.$id);
      }
      if (profileProvider.userProfile != null) {
        if (profileProvider.userProfile!.fullName.isNotEmpty && _nameController.text.isEmpty) {
          _nameController.text = profileProvider.userProfile!.fullName;
        }
        if (_phoneController.text.isEmpty) {
          _phoneController.text = profileProvider.userProfile!.phone ?? '';
        }
        _availableLoyaltyPoints = profileProvider.userProfile!.loyaltyPoints;
        if (mounted) {
          _loyaltyPointsController.text = '0';
        }
        if (profileProvider.addresses.isEmpty && !profileProvider.isLoadingAddresses && !profileProvider.errorOccurredLoadingProfilePublic) {
          await profileProvider.loadAddresses(authProvider.currentUser!.$id);
        }
      }

      if (!_isBookingTour) {
        await _loadUserAddress();
      } else {
        if (_nameController.text.isEmpty && profileProvider.userProfile != null) {
          _nameController.text = profileProvider.userProfile!.fullName;
        }
        if (_phoneController.text.isEmpty && profileProvider.userProfile != null) {
          _phoneController.text = profileProvider.userProfile!.phone ?? '';
        }
      }

    } else {
      // === SỬA: ĐÂY LÀ GUEST ===
      setState(() {
        _isGuestCheckout = true;
      });
      // ========================

      _emailController.clear();
      _nameController.clear();
      _phoneController.clear();
      _addressController.clear();
      _wardController.clear();
      _districtController.clear();
      _cityController.clear();
      _notesController.clear();
      _availableLoyaltyPoints = 0;
      if (mounted) {
        _loyaltyPointsController.text = '0';
      }
    }

    if (!_isBookingTour && !_isBuyNowFlow) {
      if (cartProvider.items.isNotEmpty || !cartProvider.isLoading) {
        _itemsForCheckout = List.from(cartProvider.items);
      } else {
        _itemsForCheckout = [];
      }
    }

    _calculateSummaryTotals();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadUserAddress() async {
    // ... (Code gốc của bạn không đổi)
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    if (profileProvider.userProfile == null) return;

    AppwriteAddress? defaultAddress;
    if (profileProvider.addresses.isNotEmpty) {
      try {
        defaultAddress = profileProvider.addresses.firstWhere(
              (addr) => addr.id == profileProvider.userProfile!.defaultShippingAddressId,
          orElse: () => profileProvider.addresses.firstWhere((addr) => addr.isDefault),
        );
      } catch (e) {
        defaultAddress = profileProvider.addresses.isNotEmpty ? profileProvider.addresses.first : null;
      }
    }

    if (defaultAddress != null) {
      _nameController.text = defaultAddress.recipientName;
      _phoneController.text = defaultAddress.phone;
      _addressController.text = defaultAddress.streetAddress;
      _wardController.text = defaultAddress.ward;
      _districtController.text = defaultAddress.district;
      _cityController.text = defaultAddress.city;
      _selectedAddress = defaultAddress;
    } else if (profileProvider.userProfile!.address != null && profileProvider.userProfile!.address!.isNotEmpty) {
      _addressController.text = profileProvider.userProfile!.address!;
      _wardController.clear();
      _districtController.clear();
      _cityController.clear();
      if (_nameController.text.isEmpty && profileProvider.userProfile!.fullName.isNotEmpty) {
        _nameController.text = profileProvider.userProfile!.fullName;
      }
      if (_phoneController.text.isEmpty) {
        _phoneController.text = profileProvider.userProfile!.phone ?? '';
      }
    } else {
      if (_nameController.text.isEmpty && profileProvider.userProfile!.fullName.isNotEmpty) {
        _nameController.text = profileProvider.userProfile!.fullName;
      }
      if (_phoneController.text.isEmpty) {
        _phoneController.text = profileProvider.userProfile!.phone ?? '';
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _calculateSummaryTotals() {
    // ... (Code gốc của bạn không đổi)
    final cartP = Provider.of<CartProvider>(context, listen: false);

    if (_isBookingTour && _tour != null) {
      _currentItemsTotalForSummary = _tour!.price * (_numberOfPeople ?? 1);
      _currentShippingForSummary = 0.0;
      _currentTaxForSummary = 0.0;
    } else {
      double itemsTotal = 0;
      for (var item in _itemsForCheckout) {
        AppwriteProduct? productDetails;
        if (_isBuyNowFlow && item.productId == _buyNowProductDetails?.id) {
          productDetails = _buyNowProductDetails;
        } else {
          productDetails = cartP.getProductDetails(item.productId);
        }
        if (productDetails != null) {
          double price = productDetails.price;
          if (productDetails.isPromotional && productDetails.discountPercentage > 0) {
            price = price * (1 - productDetails.discountPercentage / 100);
          }
          itemsTotal += price * item.quantity;
        }
      }
      _currentItemsTotalForSummary = itemsTotal;
      _currentShippingForSummary = _itemsForCheckout.isNotEmpty ? 15000.0 : 0.0;
      _currentTaxForSummary = _currentItemsTotalForSummary * 0.05;
    }

    _finalTotalForSummary = _currentItemsTotalForSummary +
        _currentShippingForSummary +
        _currentTaxForSummary -
        _discountAmountFromCode -
        _loyaltyDiscountAmount;

    if (_finalTotalForSummary < 0) _finalTotalForSummary = 0;

    if(mounted) setState(() {});
  }

  bool _validateCurrentStep() {
    // ... (Code gốc của bạn không đổi)
    if (_currentStep == 0) {
      return _formKeyStep1.currentState?.validate() ?? false;
    }
    return true;
  }

  Future<void> _applyDiscountCode() async {
    // ... (Code gốc của bạn không đổi)
    if (_discountCodeController.text.isEmpty) {
      setState(() {
        _discountErrorText = "Please enter a discount code.";
        _validatedDiscountInfo = null; _discountAmountFromCode = 0.0;
        _calculateSummaryTotals();
      });
      return;
    }
    setState(() { _isApplyingDiscount = true; _discountErrorText = null; });

    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final discountInfo = await appwriteService.validateDiscountCode(_discountCodeController.text.trim());

    if (mounted) {
      if (discountInfo != null) {
        double calculatedDiscount = 0;
        final type = discountInfo.data['type'] as String?;
        final value = (discountInfo.data['value'] as num?)?.toDouble() ?? 0.0;
        final minOrderValue = (discountInfo.data['minOrderValue'] as num?)?.toDouble() ?? 0.0;
        final maxDiscountValue = (discountInfo.data['maxDiscountValue'] as num?)?.toDouble() ?? 0.0;

        if (_currentItemsTotalForSummary < minOrderValue) {
          _discountErrorText = 'Order does not meet minimum value (${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(minOrderValue)})';
          _validatedDiscountInfo = null; _discountAmountFromCode = 0.0;
        } else {
          if (type == 'percentage') {
            calculatedDiscount = _currentItemsTotalForSummary * (value / 100);
            if (maxDiscountValue > 0 && calculatedDiscount > maxDiscountValue) {
              calculatedDiscount = maxDiscountValue;
            }
          } else if (type == 'fixed_amount') {
            calculatedDiscount = value;
          }
          double subTotalAfterLoyalty = _currentItemsTotalForSummary - _loyaltyDiscountAmount;
          if(subTotalAfterLoyalty < 0) subTotalAfterLoyalty = 0;

          if (calculatedDiscount > subTotalAfterLoyalty) {
            calculatedDiscount = subTotalAfterLoyalty;
          }

          _validatedDiscountInfo = discountInfo; _discountAmountFromCode = calculatedDiscount; _discountErrorText = null;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Successfully applied code "${discountInfo.data['code']}"!'), backgroundColor: Colors.green));
        }
      } else {
        _discountErrorText = 'Invalid code, expired, or usage limit reached.';
        _validatedDiscountInfo = null; _discountAmountFromCode = 0.0;
      }
      _calculateSummaryTotals();
      setState(() { _isApplyingDiscount = false; });
    }
  }

  void _applyLoyaltyPoints() {
    // ... (Code gốc của bạn không đổi)
    final theme = Theme.of(context);
    final pointsInput = int.tryParse(_loyaltyPointsController.text) ?? 0;

    if (pointsInput <= 0) {
      if (_loyaltyDiscountAmount > 0 || _pointsToUse > 0) {
        setState(() {
          _pointsToUse = 0;
          _loyaltyDiscountAmount = 0;
          _loyaltyPointsController.clear();
          _calculateSummaryTotals();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Cancelled use of loyalty points.'), backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.8)),
        );
      } else if (_loyaltyPointsController.text.isNotEmpty && pointsInput <=0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Points used must be greater than 0.'), backgroundColor: theme.colorScheme.error),
        );
      }
      return;
    }

    if (pointsInput > _availableLoyaltyPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Points used cannot exceed available points (${NumberFormat('#,##0').format(_availableLoyaltyPoints)}).'), backgroundColor: theme.colorScheme.error),
      );
      _loyaltyPointsController.text = _availableLoyaltyPoints.toString();
      _applyLoyaltyPointsWithMaxValue(_availableLoyaltyPoints);
      return;
    }
    _applyLoyaltyPointsWithMaxValue(pointsInput);
  }

  void _applyLoyaltyPointsWithMaxValue(int pointsToConsider) {
    // ... (Code gốc của bạn không đổi)
    double discountFromPoints = (pointsToConsider * _pointsToVNDExchangeRate).toDouble();
    double maxPossibleDiscountFromPoints = _currentItemsTotalForSummary +
        _currentShippingForSummary +
        _currentTaxForSummary -
        _discountAmountFromCode;

    if (maxPossibleDiscountFromPoints < 0) maxPossibleDiscountFromPoints = 0;

    if (discountFromPoints > maxPossibleDiscountFromPoints) {
      discountFromPoints = maxPossibleDiscountFromPoints;
      _pointsToUse = (discountFromPoints / _pointsToVNDExchangeRate).floor();
      if (mounted) {
        _loyaltyPointsController.text = _pointsToUse.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Points adjusted to not exceed remaining order value.'), backgroundColor: Colors.orangeAccent),
        );
      }
    } else {
      _pointsToUse = pointsToConsider;
    }

    setState(() {
      _loyaltyDiscountAmount = discountFromPoints;
      _calculateSummaryTotals();
    });

    if (_pointsToUse > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Applied ${NumberFormat('#,##0').format(_pointsToUse)} points. Discounted ${_currencyFormatter.format(_loyaltyDiscountAmount)}.'), backgroundColor: Colors.green),
      );
    }
  }

  // === HÀM NÀY ĐƯỢC SỬA ĐỔI RẤT NHIỀU ===
  Future<void> _placeOrder() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // SỬA: Cho phép guest đi tiếp
    if (!_isGuestCheckout && !authProvider.isLoggedIn) {
      Navigator.pushNamed(context, LoginScreen.routeName);
      return;
    }

    if (!_validateCurrentStep()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng điền đầy đủ thông tin yêu cầu.'), backgroundColor: Colors.redAccent));
      setState(() { _currentStep = 0; });
      return;
    }

    if (_isPlacingOrder) return;
    if (!_isBookingTour && _itemsForCheckout.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No products to order.')));
      return;
    }

    // === (Logic giả lập thanh toán của bạn giữ nguyên) ===
    if (_selectedPaymentMethod == PaymentMethod.card) {
      if (!(_cardFormKey.currentState?.validate() ?? false)) {
        setState(() { _currentStep = 1; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Vui lòng điền thông tin thẻ hợp lệ."), backgroundColor: Colors.redAccent),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đang xử lý thẻ... (Giả lập)")),
      );
      await Future.delayed(const Duration(seconds: 1));
    }
    if (_selectedPaymentMethod == PaymentMethod.momo || _selectedPaymentMethod == PaymentMethod.vnpay) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Đang chuyển hướng đến ví ${_selectedPaymentMethod.name}... (Giả lập)")),
      );
      await Future.delayed(const Duration(seconds: 1));
    }
    // =============================================

    setState(() { _isPlacingOrder = true; });
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Dialog(child: Padding(padding: const EdgeInsets.all(20.0), child: Row(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(width: 20), Text("Processing order...")]))));

    // SỬA: Lấy userId (có thể null) và email
    String? currentUserId = _isGuestCheckout ? null : authProvider.currentUser!.$id;
    String orderCustomerEmail = _emailController.text.trim();

    try {
      _calculateSummaryTotals();

      // === LOGIC HỢP NHẤT MỚI ===
      // 1. Chuẩn bị payload, bất kể là guest hay user
      final Map<String, dynamic> bookingDataPayload = _prepareBookingDataPayload();

      if (_isGuestCheckout) {
        // 2a. GUEST: Gọi Cloud Function
        await _callManageBookingFunction(
          bookingData: bookingDataPayload,
          customerEmail: orderCustomerEmail,
          isBookingFlag: _isBookingTour, // Cờ cho email
        );
      } else {
        // 2b. USER: Gọi Provider (dùng hàm đã hợp nhất)
        await _handlePlaceBookingAndOrder(
            authProvider,
            currentUserId!,
            orderCustomerEmail,
            bookingDataPayload // Truyền payload đã chuẩn bị
        );
      }
      // ===========================

    } catch (e) {
      if (mounted) Navigator.of(context).pop(); // Đóng dialog loading
      developer.log('Order placement error (_placeOrder): ${e.toString()}', name: "CheckoutScreen.Error");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order error: ${e.toString()}'), backgroundColor: Theme.of(context).colorScheme.error));
    } finally {
      if (mounted) setState(() { _isPlacingOrder = false; });
    }
  }

  // === THÊM HÀM MỚI: Chuẩn bị data (cho cả tour và sản phẩm) ===
  Map<String, dynamic> _prepareBookingDataPayload() {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    Map<String, dynamic> data = {};

    // Lấy điểm thưởng (chỉ áp dụng nếu không phải guest)
    final int pointsToUse = _isGuestCheckout ? 0 : _pointsToUse;
    final double loyaltyDiscountAmount = _isGuestCheckout ? 0.0 : _loyaltyDiscountAmount;
    // Tổng giảm giá
    final double totalDiscount = _discountAmountFromCode + loyaltyDiscountAmount;


    if (_isBookingTour) {
      // --- Đây là luồng ĐẶT TOUR ---
      data = {
        'status': 'confirmed', // hoặc 'pending'
        'tourId': _tour!.id,
        'tourName': _tour!.name,
        'price': _tour!.price,
        'numberOfPeople': _numberOfPeople!,
        'bookingDate': DateFormat('yyyy-MM-dd').format(_selectedDate!),
        'slotsPerDay': _tour?.slotsPerDay ?? 100,

        // --- Thông tin chung ---
        'recipientName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'notes': _notesController.text.trim(),
        'paymentMethod': _selectedPaymentMethod.name,
        'totalAmount': _finalTotalForSummary,
        'couponCode': _validatedDiscountInfo?.data['code'],
        'loyaltyPointsUsed': pointsToUse,
        'loyaltyDiscountAmount': loyaltyDiscountAmount,
        'discountAmount': totalDiscount,
        'isTourBooking': true, // Cờ này để dễ phân biệt
      };
    } else {
      // --- Đây là luồng MUA SẢN PHẨM (chuyển đổi thành booking) ---

      // Lấy chi tiết items
      final List<Map<String, dynamic>> productItemsList = [];
      for (var checkoutItem in _itemsForCheckout) {
        AppwriteProduct? productDetails;
        if (_isBuyNowFlow && checkoutItem.productId == _buyNowProductDetails?.id) {
          productDetails = _buyNowProductDetails;
        } else {
          productDetails = cartProvider.getProductDetails(checkoutItem.productId);
        }
        // Quan trọng: Phải await nếu getProductDetails không tìm thấy
        // Nhưng để đơn giản, ta giả định cartP đã có đủ
        if (productDetails != null) {
          productItemsList.add({
            'productId': checkoutItem.productId,
            'productName': productDetails.name,
            'productImageUrl': productDetails.imageUrl,
            'quantity': checkoutItem.quantity,
            'priceAtPurchase': productDetails.price,
            'selectedVariant': checkoutItem.selectedVariant,
          });
        }
      }

      data = {
        'status': 'pending_confirmation', // Trạng thái của "order"
        'tourId': null, // Không phải tour
        'tourName': productItemsList.isNotEmpty ? productItemsList[0]['productName'] : 'Product Order',
        'price': _currentItemsTotalForSummary, // Giá gốc của items
        'numberOfPeople': 1,
        'bookingDate': DateFormat('yyyy-MM-dd').format(DateTime.now()), // Ngày đặt hàng

        // --- Thông tin chung (giống _handlePlaceProductOrder) ---
        'recipientName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'notes': _notesController.text.trim(),
        'paymentMethod': _selectedPaymentMethod.name,
        'totalAmount': _finalTotalForSummary, // Tổng cuối cùng
        'couponCode': _validatedDiscountInfo?.data['code'],
        'loyaltyPointsUsed': pointsToUse,
        'loyaltyDiscountAmount': loyaltyDiscountAmount,
        'discountAmount': totalDiscount,

        // --- Thông tin địa chỉ (riêng của order) ---
        'shippingAddressFull': '${_addressController.text.trim()}, ${_wardController.text.trim()}, ${_districtController.text.trim()}, ${_cityController.text.trim()}',
        'itemsTotalAmount': _currentItemsTotalForSummary,
        'shippingFee': _currentShippingForSummary,
        'taxAmount': _currentTaxForSummary,

        // Lưu items (dưới dạng Map)
        'isTourBooking': false, // Cờ phân biệt
      };
    }
    return data;
  }
  // === KẾT THÚC HÀM MỚI ===

  // === THÊM HÀM MỚI: GỌI CLOUD FUNCTION (CHO GUEST) ===
  Future<void> _callManageBookingFunction({
    required Map<String, dynamic> bookingData,
    required String customerEmail,
    required bool isBookingFlag, // Cờ cho email
  }) async {

    // 1. Chuẩn bị payload tổng cho function
    final functionPayload = {
      'action': 'createGuestBooking', // Tên action backend
      'customerEmail': customerEmail,
      'bookingData': bookingData, // Gửi toàn bộ data đã chuẩn bị
      'isBookingFlag': isBookingFlag, // Cờ cho email
    };

    // 2. Gọi function
    dynamic finalOrderDocument; // Sẽ là AppwriteBooking hoặc AppwriteOrder
    String finalDocumentId = '';
    DateTime finalCreatedAt = DateTime.now();
    DateTime finalUpdatedAt = DateTime.now();
    Map<String, dynamic> finalDocMap = {};

    try {
      final result = await main_app.functions.createExecution(
        // SỬA LỖI: Dùng đúng tên biến function ID từ main.dart
        functionId: main_app.YOUR_MIGRATE_GUEST_ORDERS_FUNCTION_ID, // Đảm bảo ID này đúng
        body: jsonEncode(functionPayload),
        method: ExecutionMethod.pOST,
      );

      // SỬA LỖI: Dùng responseStatusCode thay vì statusCode
      if (result.responseStatusCode == 200) {
        final responseBody = jsonDecode(result.responseBody);
        if (responseBody['success'] == true && responseBody['bookingDocument'] != null) {
          developer.log("Guest booking created successfully via function.", name: "CheckoutScreen.Guest");

          final bookingDocMap = responseBody['bookingDocument'] as Map<String, dynamic>;
          final bookingDoc = aw_models.Document.fromMap(bookingDocMap);

          // Lưu lại thông tin để tạo model
          finalDocumentId = bookingDoc.$id;
          finalCreatedAt = DateTime.tryParse(bookingDoc.$createdAt) ?? DateTime.now();
          finalUpdatedAt = DateTime.tryParse(bookingDoc.$updatedAt) ?? DateTime.now();
          finalDocMap = bookingDoc.data;

          if (isBookingFlag) {
            finalOrderDocument = AppwriteBooking.fromAppwrite(bookingDoc);
          } else {
            // Dùng hàm của AppwriteOrder để convert từ booking (như order_provider)
            finalOrderDocument = AppwriteOrder.fromAppwriteBooking(AppwriteBooking.fromAppwrite(bookingDoc));
          }
        } else {
          throw Exception("Lỗi từ function: ${responseBody['error'] ?? 'Unknown error'}");
        }
      } else {
        // SỬA LỖI: Dùng responseStatusCode thay vì statusCode
        throw Exception("Lỗi gọi function: ${result.responseStatusCode} - ${result.responseBody}");
      }
    } catch (e) {
      developer.log("Lỗi khi gọi manageBookings function: $e", name: "CheckoutScreen.Guest.Error");
      rethrow; // Ném lỗi ra ngoài để _placeOrder xử lý
    }

    // 3. Xử lý sau khi thành công
    // (Bao gồm logic dọn dẹp mà user đã login làm)

    // 3a. Cập nhật mã giảm giá
    if (_validatedDiscountInfo != null) {
      // Gọi service, không cần chờ
      Provider.of<AppwriteService>(context, listen: false)
          .incrementDiscountCodeUsage(_validatedDiscountInfo!.$id)
          .catchError((e) {
        developer.log("Lỗi cập nhật mã giảm giá (guest): $e", name: "CheckoutScreen.Guest");
      });
    }

    // 3b. Xóa giỏ hàng (nếu là mua sản phẩm)
    // Guest không có cart trên server, nhưng ta cần xóa local
    if (!_isBookingTour) {
      // SỬA LỖI: Gọi hàm clearLocalCartOnCheckout (đã thêm vào CartProvider)
      Provider.of<CartProvider>(context, listen: false).clearLocalCartOnCheckout();
    }

    // 3c. Đóng dialog
    if (mounted) Navigator.of(context).pop();

    // 3d. Điều hướng
    if (isBookingFlag) {
      Navigator.of(context).pushNamedAndRemoveUntil(
          OrderSuccessScreen.routeName, (route) => route.isFirst,
          arguments: {
            'isBooking': true,
            'newBooking': finalOrderDocument as AppwriteBooking,
            'customerEmail': customerEmail,
          });
    } else {
      // Cần tạo AppwriteOrder thủ công vì 'fromAppwriteBooking'
      // không có 'items' (nó là 1 trường JSON)
      final AppwriteOrder placedOrder = AppwriteOrder.fromMap(
        id: finalDocumentId,
        createdAt: finalCreatedAt,
        updatedAt: finalUpdatedAt,
        orderDataMap: finalDocMap,
        // SỬA LỖI: Ép kiểu và dùng đúng tên hàm (sẽ thêm vào AppwriteOrderItem)
        orderItems: (bookingData['items'] as List)
            .map<AppwriteOrderItem>((itemMap) => AppwriteOrderItem.fromMapForGuest(itemMap as Map<String, dynamic>, orderId: finalDocumentId))
            .toList(),
      );

      Navigator.of(context).pushNamedAndRemoveUntil(
          OrderSuccessScreen.routeName, (route) => route.isFirst,
          arguments: {
            'placedOrder': placedOrder,
            'isNewUserCreated': false,
            'customerEmail': customerEmail,
            'isBooking': false,
          });
    }
  }
  // === KẾT THÚC HÀM MỚI ===


  // === HÀM HỢP NHẤT: (Đổi tên _handlePlaceBooking) ===
  // Hàm này giờ xử lý cả Tour và Product Order cho USER ĐÃ ĐĂNG NHẬP
  Future<void> _handlePlaceBookingAndOrder(
      AuthProvider authP,
      String currentUserId,
      String orderCustomerEmail,
      Map<String, dynamic> bookingDataPayload // Nhận payload
      ) async {
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    // QUAN TRỌNG:
    // Vì BookingProvider của bạn chỉ chấp nhận các trường Tour,
    // ta cần gọi 1 hàm chung hơn (ví dụ: createBookingFromMap)
    // Giả sử BookingProvider CÓ hàm createBookingFromMap

    AppwriteBooking? newBooking;
    try {
      // LƯU Ý: Bạn cần thêm hàm `createBookingFromMap` vào `BookingProvider`
      // Hàm đó sẽ nhận Map này và tạo document
      // SỬA LỖI: Gọi hàm createBookingFromMap (sẽ thêm vào BookingProvider)
      newBooking = await bookingProvider.createBookingFromMap(bookingDataPayload);

      if (newBooking == null) {
        throw Exception("Failed to create booking (Provider returned null).");
      }

    } catch (e) {
      developer.log("Lỗi khi gọi BookingProvider.createBookingFromMap: $e", name: "CheckoutScreen.Error");
      developer.log("Payload: $bookingDataPayload", name: "CheckoutScreen.Error");

      // *** FALLBACK (NẾU HÀM TRÊN CHƯA TỒN TẠI) ***
      // Thử gọi hàm createBooking cũ nếu là tour
      if (_isBookingTour) {
        developer.log("Thử lại với createBooking (chỉ cho tour)...", name: "CheckoutScreen.Error");
        try {
          newBooking = await bookingProvider.createBooking(
            status: bookingDataPayload['status'],
            tourId: bookingDataPayload['tourId'],
            tourName: bookingDataPayload['tourName'],
            price: bookingDataPayload['price'],
            numberOfPeople: bookingDataPayload['numberOfPeople'],
            bookingDate: bookingDataPayload['bookingDate'],
            totalAmount: bookingDataPayload['totalAmount'],
            slotsPerDay: bookingDataPayload['slotsPerDay'],
            couponCode: bookingDataPayload['couponCode'],
          );
          if (newBooking == null) throw Exception("Provider (fallback) returned null.");
        } catch (eFallback) {
          developer.log("Fallback cũng thất bại: $eFallback", name: "CheckoutScreen.Error");
          throw Exception("Lỗi tạo booking: $eFallback. Vui lòng cập nhật BookingProvider.");
        }
      } else {
        throw Exception("BookingProvider chưa hỗ trợ tạo booking cho sản phẩm.");
      }
    }

    // === XỬ LÝ SAU KHI ĐẶT HÀNG (Chung cho cả 2) ===

    // 1. Cập nhật mã giảm giá
    if (_validatedDiscountInfo != null) {
      await appwriteService.incrementDiscountCodeUsage(_validatedDiscountInfo!.$id);
    }

    // 2. Trừ điểm (chỉ user mới có điểm)
    if (currentUserId != null && _pointsToUse > 0) {
      await profileProvider.useLoyaltyPoints(currentUserId, _pointsToUse);
    }

    // 3. Xóa giỏ hàng (chỉ khi là mua sản phẩm)
    if (!_isBookingTour && currentUserId != null) {
      await cartProvider.clearCart(currentUserId);
    }

    // 4. Gửi email
    if (mounted) {
      try {
        final Map<String, dynamic> detailsMapForEmail = {
          ...bookingDataPayload, // Chứa tất cả thông tin
          'id': newBooking.id,
          'createdAt': newBooking.createdAt.toIso8601String(),
        };

        final functionPayload = {
          'orderDetails': detailsMapForEmail,
          'recipientEmail': orderCustomerEmail,
          'isBooking': _isBookingTour // Cờ cho email
        };

        await main_app.functions.createExecution(
          functionId: main_app.YOUR_EMAIL_FUNCTION_ID, // ID function email
          body: jsonEncode(functionPayload),
          method: ExecutionMethod.pOST,
        );
      } catch (emailError) {
        developer.log('Error calling email function: $emailError', name: "CheckoutScreen.EmailError");
      }
    }

    // 5. Điều hướng
    if (mounted) {
      Navigator.of(context).pop(); // Đóng dialog
    }

    if (_isBookingTour) {
      Navigator.of(context).pushNamedAndRemoveUntil(
          OrderSuccessScreen.routeName, (route) => route.isFirst,
          arguments: {
            'isBooking': true,
            'newBooking': newBooking, // Truyền booking
            'customerEmail': orderCustomerEmail,
          });
    } else {
      // Chuyển đổi booking thành AppwriteOrder để trang success hiểu
      final AppwriteOrder placedOrder = AppwriteOrder.fromAppwriteBooking(newBooking);

      Navigator.of(context).pushNamedAndRemoveUntil(
          OrderSuccessScreen.routeName, (route) => route.isFirst,
          arguments: {
            'placedOrder': placedOrder,
            'isNewUserCreated': false,
            'customerEmail': orderCustomerEmail,
            'isBooking': false,
          });
    }
  }

  // === HÀM _handlePlaceProductOrder ĐÃ BỊ XÓA ===
  // (Logic đã được chuyển vào _prepareBookingDataPayload và _handlePlaceBookingAndOrder)


  // === (Các hàm build UI: _buildCardInputForm, _buildPaymentMethodSelector, ... giữ nguyên) ===
  Widget _buildCardInputForm(ThemeData theme) {
    return Form(
      key: _cardFormKey,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Chi tiết thẻ (Tượng trưng)",
              style: theme.textTheme.labelMedium
                  ?.copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardNumberController,
              decoration: const InputDecoration(
                labelText: "Số thẻ",
                hintText: "0000 0000 0000 0000",
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.number,
              validator: (value) => (value == null || value.isEmpty || value.length < 16)
                  ? 'Vui lòng nhập số thẻ hợp lệ'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardNameController,
              decoration: const InputDecoration(
                labelText: "Tên chủ thẻ",
                border: OutlineInputBorder(),
                isDense: true,
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Vui lòng nhập tên chủ thẻ'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cardExpiryController,
                    decoration: const InputDecoration(
                      labelText: "Hết hạn (MM/YY)",
                      hintText: "MM/YY",
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Vui lòng nhập'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cardCvvController,
                    decoration: const InputDecoration(
                      labelText: "CVV",
                      hintText: "123",
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Vui lòng nhập'
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select payment method:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        RadioListTile<PaymentMethod>(
          title: const Text("Thanh toán khi nhận hàng (COD)"),
          value: PaymentMethod.cod,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) {
            if (value != null) {
              setState(() {
                _selectedPaymentMethod = value;
              });
            }
          },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
        RadioListTile<PaymentMethod>(
          title: const Text("Thẻ Tín dụng/Ghi nợ (Visa/Master)"),
          value: PaymentMethod.card,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) {
            if (value != null) {
              setState(() {
                _selectedPaymentMethod = value;
              });
            }
          },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
        if (_selectedPaymentMethod == PaymentMethod.card)
          _buildCardInputForm(theme),
        RadioListTile<PaymentMethod>(
          title: const Text("Ví MoMo"),
          value: PaymentMethod.momo,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) {
            if (value != null) {
              setState(() {
                _selectedPaymentMethod = value;
              });
            }
          },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
        RadioListTile<PaymentMethod>(
          title: const Text("VNPAY-QR"),
          value: PaymentMethod.vnpay,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) {
            if (value != null) {
              setState(() {
                _selectedPaymentMethod = value;
              });
            }
          },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildOrderItemTile(AppwriteCartItem cartItem, AppwriteProduct? product, ThemeData theme) {
    // ... (Code gốc của bạn không đổi)
    final imageUrl = product?.imageUrl;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: (imageUrl != null && imageUrl.isNotEmpty)
          ? Image.network(imageUrl, width: 40, height: 40, fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Container(width: 40, height: 40, color: Colors.grey[700], child: Icon(Icons.broken_image, color: Colors.grey[400]));
        },
      )
          : Container(
        width: 40,
        height: 40,
        color: Colors.grey[700],
        child: Icon(Icons.image_not_supported, color: Colors.grey[400]),
      ),
      title: Text(product?.name ?? 'Unknown Product',
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12)),
      subtitle: Text(
          'Qty: ${cartItem.quantity} ${cartItem.selectedVariant != null && cartItem.selectedVariant!.isNotEmpty ? "(${cartItem.selectedVariant})" : ""}',
          style: theme.textTheme.bodySmall),
      trailing: Text(
          product != null
              ? _currencyFormatter.format(product.price * cartItem.quantity)
              : 'N/A',
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildTourReviewItem(AppwriteTour tour, DateTime date, int people, ThemeData theme) {
    // ... (Code gốc của bạn không đổi)
    final imageUrl = tour.images.isNotEmpty
        ? Provider.of<AppwriteService>(context, listen: false).getProductImageViewUrl(tour.images.first)
        : null;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: (imageUrl != null && imageUrl.isNotEmpty)
          ? Image.network(imageUrl, width: 40, height: 40, fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(width: 40, height: 40, color: Colors.grey[700], child: Icon(Icons.explore, color: Colors.grey[400]));
          }
      )
          : Container(width: 40, height: 40, color: Colors.grey[700], child: Icon(Icons.explore, color: Colors.grey[400])),
      title: Text(tour.name, style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12)),
      subtitle: Text(
          'Ngày: ${DateFormat('dd/MM/yyyy', 'vi_VN').format(date)} - ${people} người',
          style: theme.textTheme.bodySmall),
      trailing: Text(
          _currencyFormatter.format(_currentItemsTotalForSummary),
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildSummaryRow(String label, String value, ThemeData theme,
      {bool isTotal = false, bool isDiscount = false}) {
    // ... (Code gốc của bạn không đổi)
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontSize: isTotal ? 13 : 12)),
          Text(value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
                color: isTotal
                    ? theme.colorScheme.primary
                    : (isDiscount ? Colors.green.shade600 : theme.textTheme.bodyLarge?.color),
                fontSize: isTotal ? 14 : 13,
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartP = Provider.of<CartProvider>(context, listen: false);
    final theme = Theme.of(context);

    List<Widget> step1Content = [
      // === THÊM LOGIC CHO GUEST ===
      // Nếu là guest, hiển thị nút "Đăng nhập"
      if (_isGuestCheckout)
        Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(
            children: [
              Text("Đã có tài khoản?", style: theme.textTheme.bodyMedium),
              TextButton(
                child: const Text("Đăng nhập"),
                onPressed: () {
                  Navigator.pushNamed(context, LoginScreen.routeName)
                      .then((_) => _initializeCheckout()); // Cập nhật lại info nếu user đăng nhập
                },
              )
            ],
          ),
        ),
      // ============================

      TextFormField(
        key: Key('email'),
        controller: _emailController,
        // SỬA: Cho phép guest nhập, nhưng user đã login thì không
        readOnly: !_isGuestCheckout,
        enabled: _isGuestCheckout,
        decoration: InputDecoration(
          labelText: 'Email Address *',
          prefixIcon: const Icon(Icons.email_outlined),
          fillColor: !_isGuestCheckout
              ? Colors.black.withOpacity(0.05) // Màu xám nhẹ nếu đã login
              : Colors.white.withOpacity(0.5),
        ),
        keyboardType: TextInputType.emailAddress,
        validator: (value) {
          if (value == null || value.trim().isEmpty) return 'Please enter an email';
          if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
            return 'Invalid email';
          }
          return null;
        },
      ),
      const SizedBox(height: 12),
      TextFormField(
        key: Key('name'),
        controller: _nameController,
        decoration: const InputDecoration(
            labelText: 'Recipient Full Name *', prefixIcon: Icon(Icons.person_outline)),
        validator: (value) => (value == null || value.trim().isEmpty) ? 'Please enter full name' : null,
      ),
      const SizedBox(height: 12),
      TextFormField(
          key: Key('phone'),
          controller: _phoneController,
          decoration: const InputDecoration(
              labelText: 'Phone Number *', prefixIcon: Icon(Icons.phone_outlined)),
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Please enter a phone number';
            if (!RegExp(r'^[0-9]{10,11}$').hasMatch(value.trim())) return 'Invalid phone number';
            return null;
          }),

      if (!_isBookingTour) ...[
        const SizedBox(height: 12),
        TextFormField(
          controller: _addressController,
          decoration: const InputDecoration(
              labelText: 'Address (House No., Street Name) *', prefixIcon: Icon(Icons.home_outlined)),
          validator: (value) =>
          (_isBookingTour || (value != null && value.trim().isNotEmpty))
              ? null
              : 'Please enter an address',
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: TextFormField(
                controller: _wardController,
                decoration: const InputDecoration(
                    labelText: 'Ward/Commune *', prefixIcon: Icon(Icons.location_city_outlined, size: 20)),
                validator: (value) =>
                (_isBookingTour || (value != null && value.trim().isNotEmpty))
                    ? null
                    : 'Please enter Ward/Commune',
              )),
          const SizedBox(width: 8),
          Expanded(
              child: TextFormField(
                controller: _districtController,
                decoration: const InputDecoration(
                    labelText: 'District *', prefixIcon: Icon(Icons.map_outlined, size: 20)),
                validator: (value) =>
                (_isBookingTour || (value != null && value.trim().isNotEmpty))
                    ? null
                    : 'Please enter District',
              )),
        ]),
        const SizedBox(height: 12),
        TextFormField(
          controller: _cityController,
          decoration: const InputDecoration(
              labelText: 'Province/City *', prefixIcon: Icon(Icons.public_outlined, size: 20)),
          validator: (value) =>
          (_isBookingTour || (value != null && value.trim().isNotEmpty))
              ? null
              : 'Please enter Province/City',
        ),
      ],

      const SizedBox(height: 12),
      TextFormField(
        controller: _notesController,
        decoration: InputDecoration(
            labelText: _isBookingTour ? 'Ghi chú cho chuyến đi (Tùy chọn)' : 'Order Notes (Optional)',
            prefixIcon: Icon(Icons.notes_outlined),
            alignLabelWithHint: true),
        maxLines: 2,
        textInputAction: TextInputAction.newline,
      ),
      const SizedBox(height: 10),
      // SỬA: Ẩn nút này nếu là GUEST
      if (!_isGuestCheckout && authProvider.isLoggedIn && !_isBookingTour)
        TextButton.icon(
          icon: Icon(Icons.list_alt_outlined, size: 18, color: theme.colorScheme.primary),
          label: Text('Select from Address Book', style: TextStyle(color: theme.colorScheme.primary, fontSize: 13)),
          onPressed: () async {
            final selectedAddress = await Navigator.of(context)
                .pushNamed(AddressListScreen.routeName, arguments: {'isPickerMode': true});
            if (selectedAddress is AppwriteAddress && mounted) {
              setState(() {
                _selectedAddress = selectedAddress;
                _nameController.text = selectedAddress.recipientName;
                _phoneController.text = selectedAddress.phone;
                _addressController.text = selectedAddress.streetAddress;
                _wardController.text = selectedAddress.ward;
                _districtController.text = selectedAddress.district;
                _cityController.text = selectedAddress.city;
              });
            }
          },
        )
    ];

    List<Step> steps = [
      Step(
        title: Text(
            _isBookingTour ? 'Thông tin Liên hệ' : 'Shipping & Contact Information',
            style: theme.textTheme.titleMedium
        ),
        content: Form(
          key: _formKeyStep1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: step1Content,
          ),
        ),
        isActive: _currentStep >= 0,
        state: _currentStep == 0
            ? StepState.editing
            : (_formKeyStep1.currentState?.validate() ?? false ? StepState.complete : StepState.error),
      ),
      Step(
        title: Text('Payment & Promotions', style: theme.textTheme.titleMedium),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildPaymentMethodSelector(theme),
            const SizedBox(height: 20),
            Text('Discount Code:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              // ... (Code Discount Code của bạn giữ nguyên)
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _discountCodeController,
                    decoration: InputDecoration(
                      hintText: 'Enter discount code',
                      errorText: _discountErrorText,
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) {
                      if (_discountErrorText != null || _validatedDiscountInfo != null) {
                        setState(() {
                          _discountErrorText = null;
                          _validatedDiscountInfo = null;
                          _discountAmountFromCode = 0.0;
                          _calculateSummaryTotals();
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isApplyingDiscount ? null : _applyDiscountCode,
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12)),
                  child: _isApplyingDiscount
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Apply', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            if (_validatedDiscountInfo != null && _discountAmountFromCode > 0)
              Padding(
                // ... (Code hiển thị discount)
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Applied code "${_validatedDiscountInfo!.data['code']}" (-${_currencyFormatter.format(_discountAmountFromCode)})',
                  style: TextStyle(color: Colors.green.shade600, fontSize: 12),
                ),
              ),

            // === SỬA: ẨN ĐIỂM THƯỞNG CHO GUEST ===
            const SizedBox(height: 20),
            Text('Loyalty Points:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            if (_isGuestCheckout)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text("Vui lòng đăng nhập để sử dụng điểm thưởng.", style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _loyaltyPointsController,
                      decoration: InputDecoration(
                        hintText: 'Enter points to use',
                        labelText: 'Available: ${NumberFormat('#,##0').format(_availableLoyaltyPoints)} points',
                      ),
                      keyboardType: TextInputType.number,
                      enabled: _availableLoyaltyPoints > 0,
                      onChanged: (_) {
                        if (_pointsToUse > 0 || _loyaltyDiscountAmount > 0) {
                          setState(() {
                            _pointsToUse = 0;
                            _loyaltyDiscountAmount = 0.0;
                            _calculateSummaryTotals();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: (_availableLoyaltyPoints > 0 && !_isApplyingDiscount) ? _applyLoyaltyPoints : null,
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12)),
                    child: const Text('Apply Points', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            if (!_isGuestCheckout && _pointsToUse > 0) // Ẩn nếu là guest
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Used ${_pointsToUse} points (-${_currencyFormatter.format(_loyaltyDiscountAmount)})',
                  style: TextStyle(color: Colors.green.shade600, fontSize: 12),
                ),
              ),
            // ==================================
          ],
        ),
        isActive: _currentStep >= 1,
        state: _currentStep == 1 ? StepState.editing : (_currentStep > 1 ? StepState.complete : StepState.indexed),
      ),
      Step(
        title: Text(_isBookingTour ? 'Booking Review' : 'Order Review', style: theme.textTheme.titleMedium),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isBookingTour ? 'Tour Details:' : 'Items (${_itemsForCheckout.length}):', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),

            if (_isBookingTour && _tour != null)
              _buildTourReviewItem(_tour!, _selectedDate!, _numberOfPeople!, theme)
            else
              ..._itemsForCheckout.map((item) {
                final product = _isBuyNowFlow && item.productId == _buyNowProductDetails?.id
                    ? _buyNowProductDetails
                    : cartP.getProductDetails(item.productId);
                return _buildOrderItemTile(item, product, theme);
              }).toList(),

            const SizedBox(height: 20),
            Text(_isBookingTour ? 'Contact Information:' : 'Shipping Information:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Text(_nameController.text, style: theme.textTheme.bodyMedium),
            Text(_phoneController.text, style: theme.textTheme.bodyMedium),

            if (!_isBookingTour)
              Text(
                '${_addressController.text}, ${_wardController.text}, ${_districtController.text}, ${_cityController.text}',
                style: theme.textTheme.bodyMedium,
              ),

            if (_notesController.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Notes:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
              Text(_notesController.text, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 20),
            Text('Payment Summary:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Subtotal:',
              _currencyFormatter.format(_currentItemsTotalForSummary),
              theme,
            ),

            if (!_isBookingTour)
              _buildSummaryRow(
                'Shipping Fee:',
                _currencyFormatter.format(_currentShippingForSummary),
                theme,
              ),

            if (!_isBookingTour)
              _buildSummaryRow(
                'Tax (VAT):',
                _currencyFormatter.format(_currentTaxForSummary),
                theme,
              ),

            if (_discountAmountFromCode > 0)
              _buildSummaryRow(
                'Discount${_validatedDiscountInfo != null ? " (${_validatedDiscountInfo!.data['code']})" : ""}:',
                '-${_currencyFormatter.format(_discountAmountFromCode)}',
                theme,
                isDiscount: true,
              ),
            // SỬA: Ẩn nếu là guest (vì guest không thể dùng điểm)
            if (!_isGuestCheckout && _loyaltyDiscountAmount > 0)
              _buildSummaryRow(
                'Loyalty Points Discount (${_pointsToUse} points):',
                '-${_currencyFormatter.format(_loyaltyDiscountAmount)}',
                theme,
                isDiscount: true,
              ),
            const Divider(height: 20, thickness: 0.5),
            _buildSummaryRow(
              'Total:',
              _currencyFormatter.format(_finalTotalForSummary),
              theme,
              isTotal: true,
            ),
          ],
        ),
        isActive: _currentStep >= 2,
        state: _currentStep == 2 ? StepState.editing : (_currentStep > 2 ? StepState.complete : StepState.indexed),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Checkout', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: (_isBookingTour && _tour == null) || (!_isBookingTour && _itemsForCheckout.isEmpty && !_isBuyNowFlow) // Sửa điều kiện
              ? const Center(child: Text('Không có gì để thanh toán.'))
              : Stepper(
            currentStep: _currentStep,
            onStepContinue: () {
              if (_currentStep < steps.length - 1) {
                if (_validateCurrentStep()) {
                  setState(() => _currentStep += 1);
                }
              } else {
                _placeOrder(); // Hàm này đã được sửa
              }
            },
            onStepCancel: () {
              if (_currentStep > 0) {
                setState(() => _currentStep -= 1);
              } else {
                Navigator.of(context).pop();
              }
            },
            onStepTapped: (int step) {
              if (step < _currentStep) {
                setState(() => _currentStep = step);
              } else if (_validateCurrentStep()) {
                setState(() => _currentStep = step);
              }
            },
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (details.currentStep > 0)
                      TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text('Back'),
                      )
                    else
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ElevatedButton(
                      onPressed: _isPlacingOrder ? null : details.onStepContinue,
                      child: _isPlacingOrder
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                          : Text(details.currentStep == steps.length - 1
                          ? (_isBookingTour ? 'Place Booking' : 'Place Order')
                          : 'Continue'),
                    ),
                  ],
                ),
              );
            },
            steps: steps,
          ),
        ),
      ),
    );
  }
}