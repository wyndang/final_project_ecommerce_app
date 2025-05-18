// final_project/lib/features/profile/screens/add_edit_address_screen.dart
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
      id: _isEditing ? widget.addressToEdit!.id : '', // ID sẽ được tạo bởi Appwrite khi thêm mới
      userId: profileProvider.userProfile!.userId, // Lấy từ profile đã load
      recipientName: _recipientNameController.text,
      streetAddress: _streetAddressController.text,
      ward: _wardController.text,
      district: _districtController.text,
      city: _cityController.text,
      phone: _phoneController.text,
      isDefault: _isDefaultAddress,
      label: _labelController.text.isNotEmpty ? _labelController.text : null,
      createdAt: _isEditing ? widget.addressToEdit!.createdAt : DateTime.now(), // Giữ nguyên hoặc set mới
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
              ? (_isEditing ? 'Cập nhật địa chỉ thành công!' : 'Thêm địa chỉ thành công!')
              : 'Lỗi: ${profileProvider.error ?? "Không thể lưu địa chỉ"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        Navigator.of(context).pop(true); // Trả về true để AddressListScreen biết cần refresh
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa địa chỉ' : 'Thêm địa chỉ mới', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
        iconTheme: theme.appBarTheme.iconTheme,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _recipientNameController,
                decoration: const InputDecoration(labelText: 'Tên người nhận *'),
                validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập tên người nhận' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Số điện thoại *'),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Vui lòng nhập số điện thoại';
                  if (!RegExp(r'^[0-9]{10,11}$').hasMatch(value)) return 'Số điện thoại không hợp lệ';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _streetAddressController,
                decoration: const InputDecoration(labelText: 'Địa chỉ (Số nhà, tên đường) *'),
                validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập địa chỉ' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _wardController,
                      decoration: const InputDecoration(labelText: 'Phường/Xã *'),
                      validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập phường/xã' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _districtController,
                      decoration: const InputDecoration(labelText: 'Quận/Huyện *'),
                      validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập quận/huyện' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(labelText: 'Tỉnh/Thành phố *'),
                validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập tỉnh/thành phố' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(labelText: 'Nhãn địa chỉ (Ví dụ: Nhà, Công ty)'),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Đặt làm địa chỉ mặc định'),
                value: _isDefaultAddress,
                onChanged: (bool value) {
                  setState(() {
                    _isDefaultAddress = value;
                  });
                },
                activeColor: theme.colorScheme.primary,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: theme.elevatedButtonTheme.style?.copyWith(
                    minimumSize: MaterialStateProperty.all(const Size(double.infinity, 48))
                ),
                onPressed: _isLoading ? null : _saveAddress,
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(_isEditing ? 'Lưu thay đổi' : 'Thêm địa chỉ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}