// final_project/lib/features/profiles/screens/add_edit_address_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/models/appwrite_address.dart';

class AddEditAddressScreen extends StatefulWidget {
  static const String routeName = '/profile/add-edit-address';
  final AppwriteAddress? addressToEdit;

  const AddEditAddressScreen({super.key, this.addressToEdit});

  @override
  State<AddEditAddressScreen> createState() => _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends State<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;

  // Controllers
  final _recipientNameController = TextEditingController();
  final _streetAddressController = TextEditingController();
  final _wardController = TextEditingController();
  final _districtController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final _labelController = TextEditingController();
  bool _isDefaultAddress = false;

  bool _isLoading = false;
  final double _formMaxWidth = 600.0; // Chiều rộng tối đa cho form

  @override
  void initState() {
    super.initState();
    if (widget.addressToEdit != null) {
      _isEditing = true;
      _recipientNameController.text = widget.addressToEdit!.recipientName;
      _streetAddressController.text = widget.addressToEdit!.streetAddress;
      _wardController.text = widget.addressToEdit!.ward;
      _districtController.text = widget.addressToEdit!.district;
      _cityController.text = widget.addressToEdit!.city;
      _phoneController.text = widget.addressToEdit!.phone;
      _labelController.text = widget.addressToEdit!.label ?? '';
      _isDefaultAddress = widget.addressToEdit!.isDefault;
    }
  }

  @override
  void dispose() {
    _recipientNameController.dispose();
    _streetAddressController.dispose();
    _wardController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() { _isLoading = true; });

    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    bool success;

    final addressData = AppwriteAddress(
      id: _isEditing ? widget.addressToEdit!.id : '',
      userId: profileProvider.userProfile!.userId,
      recipientName: _recipientNameController.text.trim(),
      streetAddress: _streetAddressController.text.trim(),
      ward: _wardController.text.trim(),
      district: _districtController.text.trim(),
      city: _cityController.text.trim(),
      phone: _phoneController.text.trim(),
      isDefault: _isDefaultAddress,
      label: _labelController.text.trim().isNotEmpty ? _labelController.text.trim() : null,
      createdAt: _isEditing ? widget.addressToEdit!.createdAt : DateTime.now(),
      updatedAt: DateTime.now(),
    );

    if (_isEditing) {
      success = await profileProvider.updateAddress(addressData);
    } else {
      success = await profileProvider.addAddress(addressData);
    }

    if (mounted) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? (_isEditing ? 'Update the address successful!' : 'Add an address successful!')
              : 'Error: ${profileProvider.error ?? "Cannot save the address"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Sử dụng màu từ theme tối của bạn
    final Color darkScaffoldBackgroundColor = Colors.black;
    final Color darkAppBarBackgroundColor = Colors.grey[900]!; // Màu xám đen cho AppBar
    final Color darkFormBackgroundColor = Colors.grey[900]!;  // Màu xám đen cho nền form (nếu cần)
    final Color darkInputFillColor = Colors.grey[850]!;    // Màu xám đen nhạt hơn cho ô nhập
    final Color lightTextColor = Colors.white.withOpacity(0.87);
    final Color hintTextColor = Colors.grey[500]!;
    final Color primaryColor = theme.colorScheme.primary; // Giữ màu primary của theme


    return Scaffold(
      backgroundColor: darkScaffoldBackgroundColor, // <--- NỀN ĐEN CHO TOÀN MÀN HÌNH
      appBar: AppBar(
        title: Text(
            _isEditing ? 'Edit the address' : 'Add a new address',
            style: theme.appBarTheme.titleTextStyle?.copyWith(color: lightTextColor)
        ),
        backgroundColor: darkAppBarBackgroundColor, // <--- NỀN APPBAR XÁM ĐEN
        elevation: 1,
        iconTheme: theme.appBarTheme.iconTheme?.copyWith(color: lightTextColor),
      ),
      body: Center( // <--- CĂN GIỮA FORM
        child: ConstrainedBox( // <--- GIỚI HẠN CHIỀU RỘNG FORM
          constraints: BoxConstraints(maxWidth: _formMaxWidth),
          child: Container( // <--- KHUNG FORM VỚI NỀN XÁM ĐEN (optional, nếu form cần nền riêng)
            // Nếu muốn form có nền riêng, thêm: color: darkFormBackgroundColor,
            // và padding/margin cho container này.
            // Hiện tại để trong suốt, ăn theo màu của SingleChildScrollView nếu có
            padding: const EdgeInsets.all(16.0), // Padding cho vùng form
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTextFormField(
                        controller: _recipientNameController,
                        labelText: 'Recipients name *',
                        validator: (value) => (value == null || value.isEmpty) ? 'Please enter the recipients name' : null,
                        inputFillColor: darkInputFillColor,
                        textColor: lightTextColor,
                        hintTextColor: hintTextColor,
                        borderColor: primaryColor
                    ),
                    const SizedBox(height: 16),
                    _buildTextFormField(
                        controller: _phoneController,
                        labelText: 'Phone number *',
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter the phone number';
                          if (!RegExp(r'^[0-9]{10,11}$').hasMatch(value)) return 'Invalid phone number ';
                          return null;
                        },
                        inputFillColor: darkInputFillColor,
                        textColor: lightTextColor,
                        hintTextColor: hintTextColor,
                        borderColor: primaryColor
                    ),
                    const SizedBox(height: 16),
                    _buildTextFormField(
                        controller: _streetAddressController,
                        labelText: 'Address (House number, street name) *',
                        validator: (value) => (value == null || value.isEmpty) ? 'Please enter the address' : null,
                        inputFillColor: darkInputFillColor,
                        textColor: lightTextColor,
                        hintTextColor: hintTextColor,
                        borderColor: primaryColor
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextFormField(
                              controller: _wardController,
                              labelText: 'Wards/Communes *',
                              validator: (value) => (value == null || value.isEmpty) ? 'Please enter the ward/commune' : null,
                              inputFillColor: darkInputFillColor,
                              textColor: lightTextColor,
                              hintTextColor: hintTextColor,
                              borderColor: primaryColor
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextFormField(
                              controller: _districtController,
                              labelText: 'District *',
                              validator: (value) => (value == null || value.isEmpty) ? 'Please enter the district' : null,
                              inputFillColor: darkInputFillColor,
                              textColor: lightTextColor,
                              hintTextColor: hintTextColor,
                              borderColor: primaryColor
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildTextFormField(
                        controller: _cityController,
                        labelText: 'Province/City *',
                        validator: (value) => (value == null || value.isEmpty) ? 'Please enter the province/city' : null,
                        inputFillColor: darkInputFillColor,
                        textColor: lightTextColor,
                        hintTextColor: hintTextColor,
                        borderColor: primaryColor
                    ),
                    const SizedBox(height: 16),
                    _buildTextFormField(
                        controller: _labelController,
                        labelText: 'Address lable (Example: Home, Bussiness)',
                        inputFillColor: darkInputFillColor,
                        textColor: lightTextColor,
                        hintTextColor: hintTextColor,
                        borderColor: primaryColor
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: Text('Set as default address', style: TextStyle(color: lightTextColor, fontSize: 14)),
                      value: _isDefaultAddress,
                      onChanged: (bool value) {
                        setState(() {
                          _isDefaultAddress = value;
                        });
                      },
                      activeColor: primaryColor,
                      inactiveTrackColor: Colors.grey[700],
                      tileColor: darkInputFillColor.withOpacity(0.5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: theme.colorScheme.onPrimary,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _isLoading ? null : _saveAddress,
                      child: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(_isEditing ? 'Save changes' : 'Add a address'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper widget để tạo TextFormField với style tùy chỉnh cho nền tối
  Widget _buildTextFormField({
    required TextEditingController controller,
    required String labelText,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    required Color inputFillColor,
    required Color textColor,
    required Color hintTextColor,
    required Color borderColor,
  }) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: textColor, fontSize: 14),
      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: TextStyle(color: hintTextColor, fontSize: 13),
        filled: true,
        fillColor: inputFillColor,
        hintStyle: TextStyle(color: hintTextColor.withOpacity(0.7), fontSize: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(color: Colors.grey[700]!, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(color: borderColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.error, width: 1.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        isDense: true, // Giúp ô input nhỏ gọn hơn
      ),
      keyboardType: keyboardType,
      validator: validator,
    );
  }
}