// lib/widgets/booking_checkout_dialog.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Enum thanh toán (từ CheckoutScreen của bạn)
enum PaymentMethod { cod, card, momo, vnpay }

class BookingCheckoutDialog extends StatefulWidget {
  final String title;
  final Widget summaryItem;
  final double totalAmount;
  final String initialEmail;
  final String initialName;
  final String initialPhone;

  const BookingCheckoutDialog({
    Key? key,
    required this.title,
    required this.summaryItem,
    required this.totalAmount,
    required this.initialEmail,
    required this.initialName,
    required this.initialPhone,
  }) : super(key: key);

  @override
  State<BookingCheckoutDialog> createState() => _BookingCheckoutDialogState();
}

class _BookingCheckoutDialogState extends State<BookingCheckoutDialog> {
  int _currentStep = 0;
  final _formKeyStep1 = GlobalKey<FormState>();

  late TextEditingController _emailController;
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  final _cardFormKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _cardExpiryController = TextEditingController();
  final _cardCvvController = TextEditingController();

  PaymentMethod _selectedPaymentMethod = PaymentMethod.card; // Mặc định là thẻ
  bool _isPlacingOrder = false;

  final NumberFormat _currencyFormatter =
  NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    _nameController = TextEditingController(text: widget.initialName);
    _phoneController = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    super.dispose();
  }

  Widget _buildCardInputForm(ThemeData theme) {
    // (Sao chép từ CheckoutScreen của bạn)
    return Form(
      key: _cardFormKey,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Chi tiết thẻ (Tượng trưng)", style: theme.textTheme.labelMedium?.copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardNumberController,
              decoration: const InputDecoration(labelText: "Số thẻ", hintText: "0000 0000 0000 0000", border: OutlineInputBorder(), isDense: true),
              keyboardType: TextInputType.number,
              validator: (value) => (value == null || value.isEmpty || value.length < 16) ? 'Vui lòng nhập số thẻ hợp lệ' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardNameController,
              decoration: const InputDecoration(labelText: "Tên chủ thẻ", border: OutlineInputBorder(), isDense: true),
              validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập tên chủ thẻ' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cardExpiryController,
                    decoration: const InputDecoration(labelText: "Hết hạn (MM/YY)", hintText: "MM/YY", border: OutlineInputBorder(), isDense: true),
                    validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cardCvvController,
                    decoration: const InputDecoration(labelText: "CVV", hintText: "123", border: OutlineInputBorder(), isDense: true),
                    keyboardType: TextInputType.number,
                    validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập' : null,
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
    // (Sao chép từ CheckoutScreen của bạn)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Chọn phương thức thanh toán:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        RadioListTile<PaymentMethod>(
          title: const Text("Thẻ Tín dụng/Ghi nợ (Visa/Master)"),
          value: PaymentMethod.card,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) { if (value != null) setState(() => _selectedPaymentMethod = value); },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
        if (_selectedPaymentMethod == PaymentMethod.card) _buildCardInputForm(theme),
        RadioListTile<PaymentMethod>(
          title: const Text("Ví MoMo"),
          value: PaymentMethod.momo,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) { if (value != null) setState(() => _selectedPaymentMethod = value); },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
        RadioListTile<PaymentMethod>(
          title: const Text("VNPAY-QR"),
          value: PaymentMethod.vnpay,
          groupValue: _selectedPaymentMethod,
          onChanged: (PaymentMethod? value) { if (value != null) setState(() => _selectedPaymentMethod = value); },
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      return _formKeyStep1.currentState?.validate() ?? false;
    }
    if (_currentStep == 1 && _selectedPaymentMethod == PaymentMethod.card) {
      return _cardFormKey.currentState?.validate() ?? false;
    }
    return true;
  }

  Future<void> _placeBooking() async {
    if (!_validateCurrentStep()) {
      return;
    }

    setState(() { _isPlacingOrder = true; });

    // Giả lập thanh toán
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đang xử lý thanh toán (Tượng trưng)..."), backgroundColor: Colors.blue),
    );
    await Future.delayed(const Duration(seconds: 2));

    // Thành công
    if (mounted) {
      Navigator.of(context).pop(true); // Trả về true để báo thành công
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Giới hạn chiều cao và chiều rộng của Dialog
    final dialogWidth = MediaQuery.of(context).size.width * 0.9;
    final dialogHeight = MediaQuery.of(context).size.height * 0.85;

    List<Step> steps = [
      Step(
        title: Text('Thông tin Liên hệ', style: theme.textTheme.titleMedium),
        content: Form(
          key: _formKeyStep1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(labelText: 'Email *', prefixIcon: const Icon(Icons.email_outlined)),
                keyboardType: TextInputType.emailAddress,
                validator: (value) { /* (Validator từ file của bạn) */ return (value == null || value.trim().isEmpty || !value.contains('@')) ? 'Email không hợp lệ' : null; },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: 'Họ tên *', prefixIcon: const Icon(Icons.person_outline)),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(labelText: 'Số điện thoại *', prefixIcon: const Icon(Icons.phone_outlined)),
                  keyboardType: TextInputType.phone,
                  validator: (value) { /* (Validator từ file của bạn) */ return (value == null || value.trim().length < 9) ? 'Số điện thoại không hợp lệ' : null; }),
            ],
          ),
        ),
        isActive: _currentStep >= 0,
        state: _currentStep == 0 ? StepState.editing : (_formKeyStep1.currentState?.validate() ?? false ? StepState.complete : StepState.error),
      ),
      Step(
        title: Text('Thanh toán', style: theme.textTheme.titleMedium),
        content: _buildPaymentMethodSelector(theme),
        isActive: _currentStep >= 1,
        state: _currentStep == 1 ? StepState.editing : (_currentStep > 1 ? StepState.complete : StepState.indexed),
      ),
      Step(
        title: Text('Xem lại', style: theme.textTheme.titleMedium),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chi tiết Đặt chỗ:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            widget.summaryItem,
            const Divider(height: 20),
            Text('Thông tin Liên hệ:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            Text(_nameController.text),
            Text(_emailController.text),
            Text(_phoneController.text),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tổng cộng:', style: theme.textTheme.titleMedium),
                Text(
                  _currencyFormatter.format(widget.totalAmount),
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
        isActive: _currentStep >= 2,
      ),
    ];

    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.all(0),
      content: Container(
        width: dialogWidth,
        height: dialogHeight,
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < steps.length - 1) {
              if (_validateCurrentStep()) {
                setState(() => _currentStep += 1);
              }
            } else {
              _placeBooking();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep -= 1);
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
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: Text(details.currentStep == 0 ? 'Hủy' : 'Quay lại'),
                  ),
                  ElevatedButton(
                    onPressed: _isPlacingOrder ? null : details.onStepContinue,
                    child: _isPlacingOrder
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(details.currentStep == steps.length - 1 ? 'Xác nhận' : 'Tiếp tục'),
                  ),
                ],
              ),
            );
          },
          steps: steps,
        ),
      ),
      actions: [
        // Các nút điều khiển đã được chuyển vào Stepper
      ],
    );
  }
}