// final_project/lib/features/admin/screens/coupons/create_edit_coupon_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'package:intl/intl.dart';

// Định nghĩa chiều rộng tối đa cho form này khi hiển thị dạng popup
const double kAdminCouponFormMaxWidth = 500.0; // Bạn có thể điều chỉnh

class CreateCouponForm extends StatefulWidget {
  final VoidCallback onCouponCreated;
  final VoidCallback onCancel;

  const CreateCouponForm({
    super.key,
    required this.onCouponCreated,
    required this.onCancel,
  });

  @override
  State<CreateCouponForm> createState() => _CreateCouponFormState();
}

class _CreateCouponFormState extends State<CreateCouponForm> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _couponType = 'fixed_amount';
  final _valueController = TextEditingController();
  final _minOrderValueController = TextEditingController();
  final _maxDiscountValueController = TextEditingController();
  DateTime? _startDate;
  DateTime? _expiryDate;
  final _usageLimitTotalController = TextEditingController();
  final _usageLimitPerUserController = TextEditingController();

  bool _isLoading = false;
  bool _isActive = true;

  final List<double> _fixedDiscountOptions = [10000, 20000, 50000, 100000];

  String _generateRandomCode() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        5, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  @override
  void initState() {
    super.initState();
    _codeController.text = _generateRandomCode();
    _usageLimitTotalController.text = "10"; // Default as per original request (max 10 uses)
    _couponType = 'fixed_amount';
    _valueController.text = "10000"; // Default fixed amount
  }

  @override
  void dispose() {
    _codeController.dispose();
    _descriptionController.dispose();
    _valueController.dispose();
    _minOrderValueController.dispose();
    _maxDiscountValueController.dispose();
    _usageLimitTotalController.dispose();
    _usageLimitPerUserController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isStartDate ? _startDate : _expiryDate) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: const Locale('vi', 'VN'),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _expiryDate = picked;
        }
      });
    }
  }

  Future<void> _saveCoupon() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() { _isLoading = true; });

    final couponProvider = Provider.of<AdminCouponProvider>(context, listen: false);

    double? parsedValue = double.tryParse(_valueController.text.trim());
    if (parsedValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giá trị giảm không hợp lệ.'), backgroundColor: Colors.red),
      );
      setState(() { _isLoading = false; });
      return;
    }
    if (_couponType == 'percentage' && (parsedValue <= 0 || parsedValue > 100)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giá trị phần trăm phải từ 1 đến 100.'), backgroundColor: Colors.red),
      );
      setState(() { _isLoading = false; });
      return;
    }

    final couponData = {
      'code': _codeController.text.trim().toUpperCase(),
      'description': _descriptionController.text.trim().isNotEmpty ? _descriptionController.text.trim() : null,
      'type': _couponType,
      'value': parsedValue,
      'minOrderValue': _minOrderValueController.text.trim().isNotEmpty
          ? double.tryParse(_minOrderValueController.text.trim())
          : null,
      'maxDiscountValue': _couponType == 'percentage' && _maxDiscountValueController.text.trim().isNotEmpty
          ? double.tryParse(_maxDiscountValueController.text.trim())
          : null,
      'startDate': _startDate?.toIso8601String(),
      'expiryDate': _expiryDate?.toIso8601String(),
      'usageLimitTotal': int.tryParse(_usageLimitTotalController.text.trim()) ?? 1,
      'usageLimitPerUser': _usageLimitPerUserController.text.trim().isNotEmpty
          ? int.tryParse(_usageLimitPerUserController.text.trim())
          : null,
      'currentUsageTotal': 0,
      'isActive': _isActive,
      'appliedToOrders': [], // Sẽ được quản lý khi coupon được áp dụng
    };
    couponData.removeWhere((key, value) => value == null);

    final success = await couponProvider.createCoupon(couponData);

    if (mounted) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Tạo mã giảm giá thành công!' : 'Lỗi: ${couponProvider.errorLoadingCoupons ?? "Không thể tạo mã"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        widget.onCouponCreated();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox( // Thêm ConstrainedBox ở đây
      constraints: BoxConstraints(maxWidth: kAdminCouponFormMaxWidth),
      child: Card(
        elevation: 8,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24), // Điều chỉnh margin cho phù hợp với overlay
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tạo Mã Giảm Giá Mới',
                        style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.iconTheme.color?.withOpacity(0.7)),
                        onPressed: widget.onCancel,
                        tooltip: "Đóng",
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _codeController,
                    decoration: InputDecoration(
                        labelText: 'Mã Giảm Giá (5 ký tự) *',
                        hintText: 'Ví dụ: SALE50',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.refresh_outlined, size: 20),
                          tooltip: "Tạo mã ngẫu nhiên",
                          onPressed: () => setState(() => _codeController.text = _generateRandomCode()),
                        )
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(5),
                    ],
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Vui lòng nhập mã';
                      if (value.trim().length != 5) return 'Mã phải có đúng 5 ký tự';
                      if (!RegExp(r'^[a-zA-Z0-9]{5}$').hasMatch(value.trim())) return 'Chỉ dùng chữ và số';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Mô tả'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  // Type Dropdown (Fixed or Percentage)
                  DropdownButtonFormField<String>(
                    value: _couponType,
                    decoration: const InputDecoration(labelText: 'Loại giảm giá *'),
                    items: const [
                      DropdownMenuItem(value: 'fixed_amount', child: Text('Số tiền cố định (VNĐ)')),
                      DropdownMenuItem(value: 'percentage', child: Text('Phần trăm (%)')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _couponType = value;
                          // Reset value if switching type to avoid confusion
                          if (value == 'fixed_amount' && !_fixedDiscountOptions.contains(double.tryParse(_valueController.text))) {
                            _valueController.text = _fixedDiscountOptions.first.toInt().toString();
                          } else if (value == 'percentage') {
                            // _valueController.clear(); // Or set a default percentage
                          }
                        });
                      }
                    },
                    validator: (value) => value == null ? 'Vui lòng chọn loại giảm giá' : null,
                  ),
                  const SizedBox(height: 16),

                  // Value Input (TextFormField)
                  TextFormField(
                    controller: _valueController,
                    decoration: InputDecoration(
                      labelText: _couponType == 'fixed_amount' ? 'Giá trị giảm (VNĐ) *' : 'Tỷ lệ giảm (%) *',
                      hintText: _couponType == 'fixed_amount' ? 'Ví dụ: 10000' : 'Ví dụ: 10 (cho 10%)',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: _couponType == 'percentage'),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(_couponType == 'percentage' ? RegExp(r'^\d+\.?\d{0,2}') : RegExp(r'^\d+'))
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Vui lòng nhập giá trị';
                      final val = double.tryParse(value.trim());
                      if (val == null || val <= 0) return 'Giá trị phải lớn hơn 0';
                      if (_couponType == 'percentage' && val > 100) return 'Tỷ lệ không quá 100%';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Max Discount Value (only for percentage)
                  if (_couponType == 'percentage')
                    TextFormField(
                      controller: _maxDiscountValueController,
                      decoration: const InputDecoration(
                          labelText: 'Giảm tối đa (VNĐ) (Bỏ trống nếu không giới hạn)'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  if (_couponType == 'percentage') const SizedBox(height: 16),

                  TextFormField(
                    controller: _minOrderValueController,
                    decoration: const InputDecoration(
                        labelText: 'Đơn hàng tối thiểu (VNĐ) (Bỏ trống nếu không)'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _usageLimitTotalController,
                          decoration: const InputDecoration(labelText: 'Tổng lượt sử dụng *'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Nhập giới hạn';
                            final numVal = int.tryParse(value.trim());
                            if (numVal == null || numVal <= 0) return 'Phải > 0';
                            if (numVal > 10 && _couponType == 'fixed_amount' && _fixedDiscountOptions.contains(double.tryParse(_valueController.text))) {
                              // This specific validation for 10 uses was for the simple version.
                              // For the extended form, you might allow more.
                              // For now, let's keep it flexible or remove this specific check.
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _usageLimitPerUserController,
                          decoration: const InputDecoration(labelText: 'Lượt dùng/User (Để trống nếu không giới hạn)'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text("Thời gian hiệu lực (bỏ trống nếu không giới hạn):", style: theme.textTheme.bodySmall),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, true),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Từ ngày',
                              suffixIcon: _startDate != null ? IconButton(icon: Icon(Icons.clear, size: 18), onPressed: () => setState(()=> _startDate = null)) : null,
                            ),
                            child: Text(_startDate != null ? DateFormat('dd/MM/yyyy').format(_startDate!) : 'Chọn ngày'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, false),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Đến ngày',
                              suffixIcon: _expiryDate != null ? IconButton(icon: Icon(Icons.clear, size: 18), onPressed: () => setState(()=> _expiryDate = null)) : null,
                            ),
                            child: Text(_expiryDate != null ? DateFormat('dd/MM/yyyy').format(_expiryDate!) : 'Chọn ngày'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Kích hoạt mã?'),
                    value: _isActive,
                    onChanged: (bool value) => setState(() => _isActive = value),
                    activeColor: theme.colorScheme.secondaryContainer.withOpacity(0.7), dense: true, contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: theme.elevatedButtonTheme.style?.copyWith(
                        minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48))
                    ),
                    onPressed: _isLoading ? null : _saveCoupon,
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Text('Lưu Mã Giảm Giá'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}