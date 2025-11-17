// final_project/lib/features/admin/screens/coupons/create_edit_coupon_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/admin/providers/admin_coupon_provider.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'package:intl/intl.dart';

const double kAdminCouponFormMaxWidth = 500.0;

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

  @override
  void initState() {
    super.initState();
    _codeController.text = _generateRandomCode();
    _usageLimitTotalController.text = "100"; // Default max uses
    _couponType = 'fixed_amount';
    _valueController.text = "10"; // Default fixed amount
  }

  String _generateRandomCode() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        5, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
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
      locale: const Locale('en', 'US'),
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
        const SnackBar(content: Text('Invalid discount value.'), backgroundColor: Colors.red),
      );
      setState(() { _isLoading = false; });
      return;
    }
    if (_couponType == 'percentage' && (parsedValue <= 0 || parsedValue > 100)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Percentage value must be between 1 and 100.'), backgroundColor: Colors.red),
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
      'appliedToOrders': [],
    };
    couponData.removeWhere((key, value) => value == null);

    final success = await couponProvider.createCoupon(couponData);

    if (mounted) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Coupon created successfully!' : 'Error: ${couponProvider.errorLoadingCoupons ?? "Could not create coupon"}'),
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
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: kAdminCouponFormMaxWidth),
      child: Card(
        elevation: 8,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
                        'Create New Coupon',
                        style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.iconTheme.color?.withOpacity(0.7)),
                        onPressed: widget.onCancel,
                        tooltip: "Close",
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _codeController,
                    decoration: InputDecoration(
                        labelText: 'Coupon Code (5 chars) *',
                        hintText: 'e.g., SALE50',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.refresh_outlined, size: 20),
                          tooltip: "Generate random code",
                          onPressed: () => setState(() => _codeController.text = _generateRandomCode()),
                        )
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(5),
                    ],
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Please enter a code';
                      if (value.trim().length != 5) return 'Code must be exactly 5 characters';
                      if (!RegExp(r'^[a-zA-Z0-9]{5}$').hasMatch(value.trim())) return 'Only letters and numbers allowed';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _couponType,
                    decoration: const InputDecoration(labelText: 'Discount Type *'),
                    items: const [
                      DropdownMenuItem(value: 'fixed_amount', child: Text('Fixed Amount (\$)')),
                      DropdownMenuItem(value: 'percentage', child: Text('Percentage (%)')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _couponType = value;
                          if (value == 'percentage') {
                            _valueController.text = "10";
                          } else {
                            _valueController.text = "10";
                          }
                        });
                      }
                    },
                    validator: (value) => value == null ? 'Please select a discount type' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _valueController,
                    decoration: InputDecoration(
                      labelText: _couponType == 'fixed_amount' ? 'Discount Value (\$) *' : 'Discount Rate (%) *',
                      hintText: _couponType == 'fixed_amount' ? 'e.g., 10' : 'e.g., 15 (for 15%)',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: _couponType == 'percentage'),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(_couponType == 'percentage' ? RegExp(r'^\d+\.?\d{0,2}') : RegExp(r'^\d+'))
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Please enter a value';
                      final val = double.tryParse(value.trim());
                      if (val == null || val <= 0) return 'Value must be greater than 0';
                      if (_couponType == 'percentage' && val > 100) return 'Rate cannot exceed 100%';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_couponType == 'percentage')
                    TextFormField(
                      controller: _maxDiscountValueController,
                      decoration: const InputDecoration(
                          labelText: 'Max Discount (\$) (Leave empty for no limit)'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  if (_couponType == 'percentage') const SizedBox(height: 16),

                  TextFormField(
                    controller: _minOrderValueController,
                    decoration: const InputDecoration(
                        labelText: 'Minimum Order (\$) (Leave empty if none)'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _usageLimitTotalController,
                          decoration: const InputDecoration(labelText: 'Total Usage Limit *'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Enter limit';
                            final numVal = int.tryParse(value.trim());
                            if (numVal == null || numVal <= 0) return 'Must be > 0';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _usageLimitPerUserController,
                          decoration: const InputDecoration(labelText: 'Uses/User (Empty if no limit)'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text("Validity Period (leave empty for no limit):", style: theme.textTheme.bodySmall),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, true),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'From Date',
                              suffixIcon: _startDate != null ? IconButton(icon: Icon(Icons.clear, size: 18), onPressed: () => setState(()=> _startDate = null)) : null,
                            ),
                            child: Text(_startDate != null ? DateFormat('MM/dd/yyyy').format(_startDate!) : 'Select date'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, false),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'To Date',
                              suffixIcon: _expiryDate != null ? IconButton(icon: Icon(Icons.clear, size: 18), onPressed: () => setState(()=> _expiryDate = null)) : null,
                            ),
                            child: Text(_expiryDate != null ? DateFormat('MM/dd/yyyy').format(_expiryDate!) : 'Select date'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Activate coupon?'),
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
                        : const Text('Save Coupon'),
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