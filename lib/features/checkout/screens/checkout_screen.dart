// final_project/lib/features/checkout/screens/checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'dart:convert';
import 'package:appwrite/enums.dart';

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
  String _selectedPaymentMethod = "cod";
  aw_models.Document? _validatedDiscountInfo;
  String? _discountErrorText;
  bool _isApplyingDiscount = false;
  double _discountAmountFromCode = 0.0;
  bool _isPlacingOrder = false;

  bool _isBuyNowFlow = false;
  AppwriteProduct? _buyNowProductDetails;
  String? _buyNowProductSelectedVariant;
  List<AppwriteCartItem> _itemsForCheckout = [];

  double _currentItemsTotalForSummary = 0;
  double _currentShippingForSummary = 0;
  double _currentTaxForSummary = 0;
  double _finalTotalForSummary = 0;

  // --- Loyalty Points State Variables ---
  final _loyaltyPointsController = TextEditingController();
  int _availableLoyaltyPoints = 0;
  int _pointsToUse = 0;
  double _loyaltyDiscountAmount = 0.0;
  final int _pointsToVNDExchangeRate = 1000; // 1 điểm = 1000 VND

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final arguments = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (arguments != null && arguments['isBuyNow'] == true) {
        _isBuyNowFlow = true;
        _buyNowProductDetails = arguments['buyNowProduct'] as AppwriteProduct?;
        _buyNowProductSelectedVariant = arguments['buyNowSelectedVariant'] as String?;

        if (_buyNowProductDetails != null) {
          _itemsForCheckout = [
            AppwriteCartItem(
              id: 'buy_now_${_buyNowProductDetails!.id}',
              userId: '', // Not relevant for buy now before auth check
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
    _loyaltyPointsController.dispose(); // Dispose loyalty controller
    super.dispose();
  }

  void _initializeCheckout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    if (authProvider.isLoggedIn && authProvider.currentUser != null) {
      _emailController.text = authProvider.currentUser!.email;
      // Tên và SĐT sẽ ưu tiên từ địa chỉ mặc định nếu có
      // _nameController.text = authProvider.currentUser!.name; // Sẽ bị ghi đè nếu có profile/địa chỉ

      if (profileProvider.userProfile == null || profileProvider.userProfile!.userId != authProvider.currentUser!.$id) {
        await profileProvider.loadUserProfile(authProvider.currentUser!.$id);
      }
      if (profileProvider.userProfile != null) {
        if (profileProvider.userProfile!.fullName.isNotEmpty && _nameController.text.isEmpty) {
          // Chỉ set nếu chưa có tên từ địa chỉ
          _nameController.text = profileProvider.userProfile!.fullName;
        }
        if (_phoneController.text.isEmpty) {
          _phoneController.text = profileProvider.userProfile!.phone ?? '';
        }
        _availableLoyaltyPoints = profileProvider.userProfile!.loyaltyPoints;
        if (mounted) {
          _loyaltyPointsController.text = '0';
        }
        // Load addresses if not already loaded and profile exists
        if (profileProvider.addresses.isEmpty && !profileProvider.isLoadingAddresses && !profileProvider.errorOccurredLoadingProfilePublic) {
          await profileProvider.loadAddresses(profileProvider.userProfile!.userId);
        }
      }
      await _loadUserAddress(); // Gọi sau khi profile có thể đã được load
    } else {
      // Clear fields for guest user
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

    if (!_isBuyNowFlow) {
      if (cartProvider.items.isNotEmpty || !cartProvider.isLoading) {
        _itemsForCheckout = List.from(cartProvider.items);
      } else {
        _itemsForCheckout = []; // Handle case where cart is loading/empty
      }
    }
    _calculateSummaryTotals();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadUserAddress() async {
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    if (profileProvider.userProfile == null) return; // Cần profile để lấy userId

    // Ưu tiên địa chỉ mặc định từ danh sách địa chỉ
    AppwriteAddress? defaultAddress;
    if (profileProvider.addresses.isNotEmpty) {
      try {
        defaultAddress = profileProvider.addresses.firstWhere(
              (addr) => addr.id == profileProvider.userProfile!.defaultShippingAddressId,
          orElse: () => profileProvider.addresses.firstWhere((addr) => addr.isDefault), // Fallback to first isDefault
        );
      } catch (e) { // Nếu không có defaultShippingAddressId hoặc isDefault nào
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
    } else if (profileProvider.userProfile!.address != null && profileProvider.userProfile!.address!.isNotEmpty) {
      // Fallback cho địa chỉ lưu trực tiếp trong profile (nếu có)
      _addressController.text = profileProvider.userProfile!.address!;
      // Các trường ward, district, city có thể cần để trống hoặc tách từ address nếu có logic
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
      // Nếu không có địa chỉ nào, lấy tên và sđt từ profile (nếu người dùng nhập vào profile mà chưa có địa chỉ cụ thể)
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
    final cartP = Provider.of<CartProvider>(context, listen: false);
    double itemsTotal = 0;

    for (var item in _itemsForCheckout) {
      AppwriteProduct? productDetails;
      if (_isBuyNowFlow && item.productId == _buyNowProductDetails?.id) {
        productDetails = _buyNowProductDetails;
      } else {
        productDetails = cartP.getProductDetails(item.productId);
      }
      if (productDetails != null) {
        itemsTotal += productDetails.price * item.quantity;
      }
    }

    _currentItemsTotalForSummary = itemsTotal;
    _currentShippingForSummary = _itemsForCheckout.isNotEmpty ? 15000.0 : 0.0; // Phí ship ví dụ
    _currentTaxForSummary = _currentItemsTotalForSummary * 0.05; // Thuế VAT ví dụ

    _finalTotalForSummary = _currentItemsTotalForSummary +
        _currentShippingForSummary +
        _currentTaxForSummary -
        _discountAmountFromCode -  // Giảm từ mã KM
        _loyaltyDiscountAmount;    // Giảm từ điểm thưởng

    if (_finalTotalForSummary < 0) _finalTotalForSummary = 0;

    if(mounted) setState(() {});
  }

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      return _formKeyStep1.currentState?.validate() ?? false;
    }
    // Các bước sau không có form riêng để validate trong ví dụ này
    return true;
  }

  Future<void> _applyDiscountCode() async {
    if (_discountCodeController.text.isEmpty) {
      setState(() {
        _discountErrorText = "Vui lòng nhập mã giảm giá.";
        _validatedDiscountInfo = null; _discountAmountFromCode = 0.0;
        _calculateSummaryTotals(); // Tính lại tổng khi xóa mã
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
          _discountErrorText = 'Đơn hàng chưa đạt GT tối thiểu (${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(minOrderValue)})';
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
          // Đảm bảo giảm giá không vượt quá tổng tiền hàng (sau khi trừ điểm thưởng nếu có)
          double subTotalAfterLoyalty = _currentItemsTotalForSummary - _loyaltyDiscountAmount;
          if(subTotalAfterLoyalty < 0) subTotalAfterLoyalty = 0;

          if (calculatedDiscount > subTotalAfterLoyalty) {
            calculatedDiscount = subTotalAfterLoyalty;
          }

          _validatedDiscountInfo = discountInfo; _discountAmountFromCode = calculatedDiscount; _discountErrorText = null;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Áp dụng mã "${discountInfo.data['code']}" thành công!'), backgroundColor: Colors.green));
        }
      } else {
        _discountErrorText = 'Mã không hợp lệ, hết hạn hoặc hết lượt sử dụng.';
        _validatedDiscountInfo = null; _discountAmountFromCode = 0.0;
      }
      _calculateSummaryTotals();
      setState(() { _isApplyingDiscount = false; });
    }
  }

  void _applyLoyaltyPoints() {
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
          SnackBar(content: const Text('Đã hủy sử dụng điểm thưởng.'), backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.8)),
        );
      } else if (_loyaltyPointsController.text.isNotEmpty && pointsInput <=0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Số điểm sử dụng phải lớn hơn 0.'), backgroundColor: theme.colorScheme.error),
        );
      }
      return;
    }


    if (pointsInput > _availableLoyaltyPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Số điểm sử dụng không được vượt quá số điểm hiện có (${NumberFormat('#,##0').format(_availableLoyaltyPoints)}).'), backgroundColor: theme.colorScheme.error),
      );
      _loyaltyPointsController.text = _availableLoyaltyPoints.toString();
      _applyLoyaltyPointsWithMaxValue(_availableLoyaltyPoints);
      return;
    }
    _applyLoyaltyPointsWithMaxValue(pointsInput);
  }

  void _applyLoyaltyPointsWithMaxValue(int pointsToConsider) {
    double discountFromPoints = (pointsToConsider * _pointsToVNDExchangeRate).toDouble();
    // Tổng tiền tối đa có thể giảm (sau khi đã trừ mã KM)
    double maxPossibleDiscountFromPoints = _currentItemsTotalForSummary +
        _currentShippingForSummary +
        _currentTaxForSummary -
        _discountAmountFromCode; // Trừ đi giảm giá từ mã KM đã áp dụng

    if (maxPossibleDiscountFromPoints < 0) maxPossibleDiscountFromPoints = 0;

    if (discountFromPoints > maxPossibleDiscountFromPoints) {
      discountFromPoints = maxPossibleDiscountFromPoints;
      // Tính lại số điểm thực tế dựa trên số tiền giảm tối đa
      _pointsToUse = (discountFromPoints / _pointsToVNDExchangeRate).floor(); // Dùng floor để không vượt quá
      if (mounted) {
        _loyaltyPointsController.text = _pointsToUse.toString(); // Cập nhật lại ô input
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Số điểm đã được điều chỉnh để không vượt quá giá trị còn lại của đơn hàng.'), backgroundColor: Colors.orangeAccent),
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
        SnackBar(content: Text('Đã áp dụng ${NumberFormat('#,##0').format(_pointsToUse)} điểm. Giảm ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_loyaltyDiscountAmount)}.'), backgroundColor: Colors.green),
      );
    }
  }


  Future<void> _placeOrder() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    if (_isPlacingOrder) return;
    if (_itemsForCheckout.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không có sản phẩm để đặt hàng.')));
      return;
    }
    if (!(_formKeyStep1.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng điền đủ thông tin giao hàng.'), backgroundColor: Colors.redAccent));
      setState(() { _currentStep = 0; }); // Quay lại bước thông tin nếu chưa valid
      return;
    }

    setState(() { _isPlacingOrder = true; });
    // Hiển thị dialog loading
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Dialog(child: Padding(padding: EdgeInsets.all(20.0), child: Row(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(width: 20), Text("Đang xử lý đơn hàng...")]))));

    String? currentUserId;
    String orderCustomerEmail = _emailController.text.trim();

    try {
      if (authProvider.isLoggedIn && authProvider.currentUser != null) {
        currentUserId = authProvider.currentUser!.$id;
        // Email có thể đã được người dùng sửa, nên lấy từ controller
        orderCustomerEmail = _emailController.text.trim();
        developer.log("Đặt hàng cho user đã đăng nhập: $currentUserId, Email: $orderCustomerEmail", name: "CheckoutScreen");
      } else {
        // Logic xử lý cho khách (guest) - có thể cần tạo tài khoản tạm hoặc lưu email
        currentUserId = null; // Hoặc một ID đặc biệt cho guest orders nếu có
        developer.log("Đặt hàng cho khách (guest) với email: $orderCustomerEmail", name: "CheckoutScreen.Guest");
        // Cân nhắc: Nếu là guest, có thể bạn muốn tạo một tài khoản cho họ sau khi đặt hàng
        // và gửi thông tin đăng nhập qua email. (Phức tạp hơn)
      }

      // Tính toán lại lần cuối trước khi gửi đi (phòng trường hợp có thay đổi ngầm)
      _calculateSummaryTotals();

      // Tạo payload cho đơn hàng
      final orderPayload = {
        'recipientName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'streetAddress': _addressController.text.trim(),
        'ward': _wardController.text.trim(),
        'district': _districtController.text.trim(),
        'city': _cityController.text.trim(),
        'shippingAddressFull': '${_addressController.text.trim()}, ${_wardController.text.trim()}, ${_districtController.text.trim()}, ${_cityController.text.trim()}',
        'itemsTotalAmount': _currentItemsTotalForSummary,
        'shippingFee': _currentShippingForSummary,
        'taxAmount': _currentTaxForSummary,
        // Quan trọng: discountAmount là tổng giảm giá
        'discountAmount': _discountAmountFromCode + _loyaltyDiscountAmount,
        'discountCode': _validatedDiscountInfo?.data['code'], // Chỉ mã KM
        'loyaltyPointsUsed': _pointsToUse, // Số điểm đã dùng
        'loyaltyDiscountAmount': _loyaltyDiscountAmount, // Số tiền giảm từ điểm
        'finalTotalAmount': _finalTotalForSummary,
        'paymentMethod': _selectedPaymentMethod,
        'paymentStatus': _selectedPaymentMethod == 'cod' ? 'pending_payment' : 'pending_payment', // Hoặc 'paid' nếu thanh toán online
        'orderStatus': 'pending_confirmation', // Trạng thái ban đầu
        'notes': _notesController.text.trim(),
        // userId và customerEmail sẽ được thêm trong appwriteService.createOrder
      };

      // Gọi service để tạo đơn hàng
      final orderDocument = await appwriteService.createOrder(
        appwriteUserId: currentUserId, // Có thể là null nếu là guest
        customerEmail: orderCustomerEmail,
        orderData: orderPayload,
      );
      final String orderId = orderDocument.$id;

      // Tạo các order items
      List<AppwriteOrderItem> createdOrderItems = [];
      for (var checkoutItem in _itemsForCheckout) {
        AppwriteProduct? productDetails;
        if (_isBuyNowFlow && checkoutItem.productId == _buyNowProductDetails?.id) {
          productDetails = _buyNowProductDetails;
        } else {
          productDetails = cartProvider.getProductDetails(checkoutItem.productId);
          if (productDetails == null) { // Dự phòng nếu product details không có trong cache của cartProvider
            productDetails = await appwriteService.getProductByAppwriteId(checkoutItem.productId);
          }
        }

        if (productDetails == null) {
          developer.log("Không tìm thấy chi tiết sản phẩm cho ID: ${checkoutItem.productId} khi tạo order item.", name: "CheckoutScreen.Error");
          // Có thể throw lỗi ở đây để dừng quá trình nếu một sản phẩm không tìm thấy
          // Hoặc bỏ qua sản phẩm này và tiếp tục, tùy logic nghiệp vụ
          continue;
        }

        final orderItemPayload = {
          'orderId': orderId,
          'productId': checkoutItem.productId,
          'productName': productDetails.name,
          'productImageUrl': productDetails.imageUrl,
          'quantity': checkoutItem.quantity,
          'priceAtPurchase': productDetails.price, // Giá tại thời điểm mua
          'selectedVariant': checkoutItem.selectedVariant,
        };
        final itemDoc = await appwriteService.createOrderItemWithReturn(
          appwriteUserId: currentUserId, // Để set permission nếu cần
          orderItemData: orderItemPayload,
        );
        createdOrderItems.add(AppwriteOrderItem.fromAppwrite(itemDoc));
      }

      // Tạo đối tượng AppwriteOrder hoàn chỉnh để truyền đi
      final DateTime orderCreatedAt = DateTime.tryParse(orderDocument.$createdAt ?? '') ?? DateTime.now();
      final DateTime orderUpdatedAt = DateTime.tryParse(orderDocument.$updatedAt ?? '') ?? DateTime.now();

      final Map<String, dynamic> completeOrderDataMap = {
        ...orderPayload, // payload đã có các trường discount
        'userId': currentUserId,
        'customerEmail': orderCustomerEmail, // Đảm bảo customerEmail có ở đây
      };

      final AppwriteOrder completeOrderDetails = AppwriteOrder.fromMap(
        id: orderId,
        createdAt: orderCreatedAt,
        updatedAt: orderUpdatedAt,
        orderDataMap: completeOrderDataMap,
        orderItems: createdOrderItems,
      );

      // Gửi email xác nhận (nếu có)
      if (mounted) {
        try {
          final Map<String, dynamic> orderDetailsMapForEmail = completeOrderDetails.toMapForEmailFunction();
          final functionPayload = {
            'orderDetails': orderDetailsMapForEmail,
            'recipientEmail': orderCustomerEmail, // Email người nhận
          };
          developer.log('Chuẩn bị gọi function gửi email với payload: ${jsonEncode(functionPayload)}', name: "CheckoutScreen.Email");
          await main_app.functions.createExecution(
            functionId: main_app.YOUR_EMAIL_FUNCTION_ID, // Đảm bảo ID function đúng
            body: jsonEncode(functionPayload),
            method: ExecutionMethod.pOST, // POST method
          );
          developer.log('Gọi Function gửi email xác nhận đơn hàng $orderId thành công.', name: "CheckoutScreen.Email");
        } catch (emailError) {
          developer.log('Lỗi khi gọi Function gửi email: $emailError', name: "CheckoutScreen.EmailError");
          // Không nên dừng luồng chính nếu gửi email lỗi, chỉ log lại
        }
      }


      // Cập nhật lượt sử dụng mã giảm giá (nếu có)
      if (_validatedDiscountInfo != null) {
        await appwriteService.incrementDiscountCodeUsage(_validatedDiscountInfo!.$id);
      }

      // Trừ điểm thưởng của người dùng (nếu có)
      if (currentUserId != null && _pointsToUse > 0) {
        bool success = await profileProvider.useLoyaltyPoints(currentUserId, _pointsToUse);
        if (!success && mounted) {
          // Ghi log hoặc hiển thị cảnh báo nhỏ, không nên chặn thành công của đơn hàng
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Lưu ý: Có lỗi khi trừ điểm thưởng của bạn. ${profileProvider.error ?? ""}'), backgroundColor: Colors.orangeAccent)
          );
        }
      }

      // Xóa giỏ hàng nếu không phải là "Mua ngay" và người dùng đã đăng nhập
      if (!_isBuyNowFlow && currentUserId != null) {
        await cartProvider.clearCart(currentUserId);
      }

      // Đóng dialog loading
      if (mounted) Navigator.of(context).pop();

      // Điều hướng đến màn hình thành công
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đặt hàng thành công! Mã đơn: ${orderId.substring(0,8).toUpperCase()}'), backgroundColor: Colors.green));
      Navigator.of(context).pushNamedAndRemoveUntil(
          OrderSuccessScreen.routeName, (route) => false,
          arguments: {
            'placedOrder': completeOrderDetails, // Truyền đối tượng AppwriteOrder
            'isNewUserCreated': false, // Xử lý logic này nếu bạn có tạo user cho guest
            'customerEmail': orderCustomerEmail,
          });

    } catch (e) {
      if (mounted) Navigator.of(context).pop(); // Đóng dialog loading nếu có lỗi
      developer.log('Lỗi đặt hàng (_placeOrder): ${e.toString()}', name: "CheckoutScreen.Error");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi đặt hàng: ${e.toString()}'), backgroundColor: Theme.of(context).colorScheme.error));
    } finally {
      if (mounted) setState(() { _isPlacingOrder = false; });
    }
  }


  Widget _buildOrderItemTile(AppwriteCartItem cartItem, AppwriteProduct? product, ThemeData theme) {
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
      title: Text(product?.name ?? 'Sản phẩm không rõ',
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12)),
      subtitle: Text(
          'SL: ${cartItem.quantity} ${cartItem.selectedVariant != null && cartItem.selectedVariant!.isNotEmpty ? "(${cartItem.selectedVariant})" : ""}',
          style: theme.textTheme.bodySmall),
      trailing: Text(
          product != null
              ? NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0)
              .format(product.price * cartItem.quantity)
              : 'N/A',
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildSummaryRow(String label, String value, ThemeData theme,
      {bool isTotal = false, bool isDiscount = false}) {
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
    final authProvider = Provider.of<AuthProvider>(context, listen: false); // listen: false nếu chỉ dùng trong build và các hàm callback
    final cartP = Provider.of<CartProvider>(context, listen: false);
    final theme = Theme.of(context);

    // Gọi _calculateSummaryTotals trong build để đảm bảo UI luôn cập nhật nếu có thay đổi ngầm,
    // nhưng chỉ khi widget đã được build xong (addPostFrameCallback) để tránh lỗi setState.
    // Hoặc, bạn có thể gọi nó mỗi khi _itemsForCheckout, _discountAmountFromCode, hoặc _loyaltyDiscountAmount thay đổi.
    // Hiện tại, nó đã được gọi ở cuối _initializeCheckout, _applyDiscountCode, _applyLoyaltyPoints.
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if(mounted) _calculateSummaryTotals();
    // });

    List<Step> steps = [
      Step(
        title: Text('Thông tin Giao hàng & Liên hệ', style: theme.textTheme.titleMedium),
        content: Form(
          key: _formKeyStep1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Địa chỉ Email *',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return 'Vui lòng nhập email';
                  if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                    return 'Email không hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                    labelText: 'Họ và tên người nhận *', prefixIcon: Icon(Icons.person_outline)),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập họ tên' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                      labelText: 'Số điện thoại *', prefixIcon: Icon(Icons.phone_outlined)),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Vui lòng nhập số điện thoại';
                    if (!RegExp(r'^[0-9]{10,11}$').hasMatch(value.trim())) return 'Số điện thoại không hợp lệ';
                    return null;
                  }),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                    labelText: 'Địa chỉ (Số nhà, tên đường) *', prefixIcon: Icon(Icons.home_outlined)),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập địa chỉ' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: TextFormField(
                      controller: _wardController,
                      decoration: const InputDecoration(
                          labelText: 'Phường/Xã *', prefixIcon: Icon(Icons.location_city_outlined, size: 20)),
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập Phường/Xã' : null,
                    )),
                const SizedBox(width: 8),
                Expanded(
                    child: TextFormField(
                      controller: _districtController,
                      decoration: const InputDecoration(
                          labelText: 'Quận/Huyện *', prefixIcon: Icon(Icons.map_outlined, size: 20)),
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập Quận/Huyện' : null,
                    )),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                    labelText: 'Tỉnh/Thành phố *', prefixIcon: Icon(Icons.public_outlined, size: 20)),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập tỉnh/thành phố' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                    labelText: 'Ghi chú cho đơn hàng (tùy chọn)',
                    prefixIcon: Icon(Icons.notes_outlined),
                    alignLabelWithHint: true),
                maxLines: 2,
                textInputAction: TextInputAction.newline,
              ),
              const SizedBox(height: 10),
              if (authProvider.isLoggedIn)
                TextButton.icon(
                  icon: Icon(Icons.list_alt_outlined, size: 18, color: theme.colorScheme.primary),
                  label: Text('Chọn từ sổ địa chỉ', style: TextStyle(color: theme.colorScheme.primary, fontSize: 13)),
                  onPressed: () async {
                    final selectedAddress = await Navigator.of(context)
                        .pushNamed(AddressListScreen.routeName, arguments: {'isPickerMode': true});
                    if (selectedAddress is AppwriteAddress && mounted) {
                      setState(() {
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
            ],
          ),
        ),
        isActive: _currentStep >= 0,
        state: _currentStep == 0
            ? StepState.editing
            : ((_formKeyStep1.currentState?.validate() ?? false) ? StepState.complete : StepState.error),
      ),
      Step(
        title: Text('Thanh toán & Ưu đãi', style: theme.textTheme.titleMedium),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Chọn phương thức thanh toán:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            RadioListTile<String>(
              title: const Text("Thanh toán khi nhận hàng (COD)"),
              value: "cod",
              groupValue: _selectedPaymentMethod,
              onChanged: (v) => setState(() => _selectedPaymentMethod = v!),
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.zero,
            ),
            // Bạn có thể thêm các phương thức thanh toán khác ở đây

            const SizedBox(height: 20),
            Text('Mã giảm giá:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start, // Để errorText hiển thị đúng
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _discountCodeController,
                    decoration: InputDecoration(
                      hintText: 'Nhập mã giảm giá',
                      errorText: _discountErrorText, // Hiển thị lỗi nếu có
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) { // Xóa lỗi và reset mã khi người dùng thay đổi input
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
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12)), // Điều chỉnh padding cho vừa
                  child: _isApplyingDiscount
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Áp dụng', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            if (_validatedDiscountInfo != null && _discountAmountFromCode > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Đã áp dụng mã "${_validatedDiscountInfo!.data['code']}". Giảm: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_discountAmountFromCode)}',
                  style: TextStyle(color: Colors.green.shade600, fontSize: 12),
                ),
              ),
            const SizedBox(height: 20),

            // --- PHẦN ĐIỂM THƯỞNG ---
            if (authProvider.isLoggedIn && _availableLoyaltyPoints > 0) ...[
              Text('Sử dụng điểm thưởng (Hiện có: ${NumberFormat('#,##0').format(_availableLoyaltyPoints)} điểm):', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
              Text('1 điểm = ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_pointsToVNDExchangeRate)}', style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey[400])),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                        controller: _loyaltyPointsController,
                        decoration: const InputDecoration(
                          hintText: 'Nhập số điểm muốn dùng', // 0 nếu không dùng
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) { // Thêm validator cơ bản
                          if (value == null || value.isEmpty) return null; // Cho phép rỗng
                          final n = int.tryParse(value);
                          if (n == null) return 'Chỉ nhập số';
                          if (n < 0) return 'Điểm không thể âm';
                          return null;
                        },
                        onChanged: (value){
                          if (value.isEmpty && (_loyaltyDiscountAmount > 0 || _pointsToUse > 0) ) {
                            setState(() {
                              _pointsToUse = 0;
                              _loyaltyDiscountAmount = 0.0;
                              _calculateSummaryTotals();
                            });
                          }
                        }
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _applyLoyaltyPoints,
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12)),
                    child: const Text('Dùng điểm', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
              if (_loyaltyDiscountAmount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'Sử dụng ${NumberFormat('#,##0').format(_pointsToUse)} điểm. Giảm thêm: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_loyaltyDiscountAmount)}',
                    style: TextStyle(color: Colors.green.shade600, fontSize: 12),
                  ),
                ),
            ] else if (authProvider.isLoggedIn) ... [ // Người dùng đăng nhập nhưng không có điểm
              Text('Điểm thưởng của bạn: 0 điểm', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[500])),
            ],
            const SizedBox(height: 10), // Khoảng cách cuối cùng
          ],
        ),
        isActive: _currentStep >= 1,
        state: _currentStep == 1 ? StepState.editing : (_currentStep > 1 ? StepState.complete : StepState.indexed),
      ),
      Step(
        title: Text('Xem lại Đơn hàng', style: theme.textTheme.titleMedium),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vui lòng kiểm tra lại thông tin:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            Text('Thông tin liên hệ & giao hàng:', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            Text('Email: ${_emailController.text.trim()}'),
            Text('Người nhận: ${_nameController.text.trim()}'),
            Text('SĐT: ${_phoneController.text.trim()}'),
            Text('Địa chỉ: ${_addressController.text.trim()}, ${_wardController.text.trim()}, ${_districtController.text.trim()}, ${_cityController.text.trim()}'),
            if (_notesController.text.trim().isNotEmpty) Text('Ghi chú: ${_notesController.text.trim()}'),
            const Divider(height: 20),
            Text('Sản phẩm:', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (_itemsForCheckout.isNotEmpty)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _itemsForCheckout.length,
                itemBuilder: (ctx, index) {
                  final checkoutItem = _itemsForCheckout[index];
                  AppwriteProduct? product;
                  if (_isBuyNowFlow && checkoutItem.productId == _buyNowProductDetails?.id) {
                    product = _buyNowProductDetails;
                  } else {
                    product = cartP.getProductDetails(checkoutItem.productId);
                  }
                  return _buildOrderItemTile(checkoutItem, product, theme);
                },
              )
            else
              const Text("Không có sản phẩm nào."),
            const Divider(height: 20),
            _buildSummaryRow('Tiền hàng:',
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_currentItemsTotalForSummary), theme),
            _buildSummaryRow('Phí vận chuyển:',
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_currentShippingForSummary),
                theme),
            _buildSummaryRow('Thuế (VAT):',
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_currentTaxForSummary), theme),
            if (_discountAmountFromCode > 0) // Chỉ hiển thị nếu có giảm giá từ mã KM
              _buildSummaryRow(
                  'Giảm giá mã KM${_validatedDiscountInfo?.data['code'] != null ? " (${_validatedDiscountInfo!.data['code']})" : ""}:',
                  '- ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_discountAmountFromCode)}',
                  theme,
                  isDiscount: true),
            if (_loyaltyDiscountAmount > 0) // Chỉ hiển thị nếu có giảm giá từ điểm
              _buildSummaryRow(
                  'Giảm giá điểm thưởng (${NumberFormat('#,##0').format(_pointsToUse)} điểm):',
                  '- ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_loyaltyDiscountAmount)}',
                  theme,
                  isDiscount: true),
            const Divider(thickness: 0.5),
            _buildSummaryRow(
                'Tổng cộng:',
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0).format(_finalTotalForSummary),
                theme,
                isTotal: true),
            const SizedBox(height: 10),
            Text('Phương thức thanh toán: ${_selectedPaymentMethod == "cod" ? "Thanh toán khi nhận hàng" : _selectedPaymentMethod}',
                style: theme.textTheme.bodySmall),
          ],
        ),
        isActive: _currentStep >= 2,
        state: _currentStep >= 2 ? StepState.complete : StepState.indexed,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Thanh toán', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: Stepper(
            type: StepperType.vertical,
            currentStep: _currentStep,
            onStepContinue: () {
              bool isLastStep = _currentStep == steps.length - 1;
              if (!_validateCurrentStep()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Vui lòng điền đầy đủ thông tin bắt buộc ở bước hiện tại.'),
                      backgroundColor: Colors.redAccent),
                );
                return;
              }

              if (isLastStep) {
                _placeOrder();
              } else {
                // Trước khi chuyển bước, tính toán lại tổng tiền một lần nữa
                // để đảm bảo tóm tắt ở bước sau là chính xác nhất
                _calculateSummaryTotals();
                setState(() {
                  _currentStep += 1;
                });
              }
            },
            onStepCancel: () {
              if (_currentStep > 0) {
                setState(() {
                  _currentStep -= 1;
                });
                _calculateSummaryTotals(); // Tính lại khi quay lại bước trước
              } else {
                if (Navigator.canPop(context)) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).pushReplacementNamed(LandingScreen.routeName);
                }
              }
            },
            onStepTapped: (step) {
              bool canTap = true;
              // Kiểm tra validation của các bước trước bước được tap
              for (int i = 0; i < step; i++) {
                if (i == 0 && !(_formKeyStep1.currentState?.validate() ?? false)) {
                  canTap = false;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Vui lòng hoàn tất thông tin giao hàng trước khi chuyển bước.'),
                        backgroundColor: Colors.orangeAccent),
                  );
                  break;
                }
                // Thêm validate cho các bước khác nếu có form
              }

              if (canTap) {
                setState(() {
                  _currentStep = step;
                });
                _calculateSummaryTotals(); // Tính lại khi tap sang bước khác
              }
            },
            steps: steps,
            controlsBuilder: (BuildContext context, ControlsDetails details) {
              return Padding(
                padding: const EdgeInsets.only(top: 24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    if (_currentStep > 0)
                      TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text('QUAY LẠI'),
                      ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _isPlacingOrder && _currentStep == steps.length -1 ? null : details.onStepContinue,
                      child: _isPlacingOrder && _currentStep == steps.length -1
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_currentStep == steps.length - 1 ? 'XÁC NHẬN ĐẶT HÀNG' : 'TIẾP TỤC'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}