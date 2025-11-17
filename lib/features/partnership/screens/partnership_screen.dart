// lib/features/partnership/screens/partnership_screen.dart
import 'package:flutter/material.dart';
import 'package:final_project/widgets/common_app_header.dart'; // Để lấy kPastelGradient
import 'package:final_project/widgets/blurred_container.dart';
import 'package:final_project/features/home/screens/landing_screen.dart';
import 'package:final_project/widgets/booking_success_dialog.dart'; // Tái sử dụng dialog
import 'dart:developer' as developer;

class PartnershipScreen extends StatefulWidget {
  static const String routeName = '/partnership';
  const PartnershipScreen({super.key});

  @override
  State<PartnershipScreen> createState() => _PartnershipScreenState();
}

class _PartnershipScreenState extends State<PartnershipScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();

  String? _selectedCategory;
  bool _isLoading = false;

  final List<String> _partnershipCategories = [
    'Nhà cung cấp Tour',
    'Khách sạn / Khu nghỉ dưỡng',
    'Nhà hàng / Ăn uống',
    'Dịch vụ vận chuyển',
    'Hợp tác quảng bá',
    'Khác'
  ];

  // ======================================================
  // #### SỬA LỖI DOUBLE HEADER ####
  // Xóa bỏ các hằng số và hàm điều hướng của appbar
  // vì widget này sẽ không còn build appbar của riêng nó nữa.
  // ======================================================

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // --- Hàm xử lý mock submit ---
  Future<void> _submitPartnershipForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() { _isLoading = true; });

    // Giả lập việc gửi form (giống mock checkout)
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    setState(() { _isLoading = false; });

    developer.log(
        "Mock Submit: Name: ${_nameController.text}, Email: ${_emailController.text}, Phone: ${_phoneController.text}, Category: $_selectedCategory, Message: ${_messageController.text}",
        name: "PartnershipScreen");

    // Hiển thị hộp thoại hoàn tất
    showDialog(
      context: context,
      builder: (ctx) => BookingSuccessDialog(
        title: "Gửi thành công!",
        message: "Cảm ơn bạn đã quan tâm hợp tác cùng GoLoca. Chúng tôi sẽ liên hệ với bạn trong thời gian sớm nhất.",
        summaryItem: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Họ tên: ${_nameController.text}", style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text("Hạng mục: $_selectedCategory", style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );

    // Xóa form sau khi gửi
    _formKey.currentState?.reset();
    _nameController.clear();
    _emailController.clear();
    _phoneController.clear();
    _messageController.clear();
    setState(() {
      _selectedCategory = null;
    });
  }

  // Widget build nội dung chính
  Widget _buildPartnershipContent(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Hợp tác cùng GoLoca',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontFamily: 'Sixtyfour', // Font nổi bật
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 25),

        // --- Phần Lợi ích ---
        Text(
          'Lợi ích khi trở thành đối tác',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        _buildBenefitItem(theme, Icons.people_alt_outlined, "Tiếp cận hàng ngàn du khách tiềm năng mỗi ngày."),
        _buildBenefitItem(theme, Icons.trending_up, "Tăng trưởng doanh thu và nhận diện thương hiệu."),
        _buildBenefitItem(theme, Icons.laptop_chromebook, "Nền tảng công nghệ hiện đại, dễ dàng quản lý dịch vụ."),
        _buildBenefitItem(theme, Icons.support_agent, "Hỗ trợ marketing và quảng bá chuyên nghiệp từ GoLoca."),
        const Divider(height: 30),

        // --- Phần Form ---
        Text(
          'Điền thông tin hợp tác',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Tên của bạn / Tên công ty *', prefixIcon: Icon(Icons.person_outline)),
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email liên hệ *', prefixIcon: Icon(Icons.email_outlined)),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return 'Vui lòng nhập email';
                  if (!RegExp(r"^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                    return 'Email không hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Số điện thoại *', prefixIcon: Icon(Icons.phone_outlined)),
                keyboardType: TextInputType.phone,
                validator: (value) => (value == null || value.trim().isEmpty) ? 'Vui lòng nhập số điện thoại' : null,
              ),
              const SizedBox(height: 18),
              // Dropdown cho hạng mục
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                isExpanded: true,
                // Gói trong InputDecoration để có style giống
                decoration: const InputDecoration(
                  labelText: 'Hạng mục hợp tác *',
                  prefixIcon: Icon(Icons.category_outlined),
                  contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 10), // Căn chỉnh padding
                ),
                hint: const Text('Chọn hạng mục'),
                onChanged: (String? newValue) {
                  setState(() { _selectedCategory = newValue; });
                },
                validator: (value) => (value == null) ? 'Vui lòng chọn hạng mục' : null,
                items: _partnershipCategories.map((String category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(category, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Lời nhắn (Tùy chọn)',
                  prefixIcon: Icon(Icons.message_outlined),
                  contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 15),
                ),
                maxLines: 3, // Cho phép nhập nhiều dòng
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),

        // --- Nút Submit (Dùng style gradient) ---
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            padding: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed: _isLoading ? null : _submitPartnershipForm,
          child: Ink(
            decoration: BoxDecoration(
              gradient: kPastelGradient, // Gradient từ common_app_header
              borderRadius: BorderRadius.circular(50),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 50.0),
              alignment: Alignment.center,
              child: _isLoading
                  ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5)
              )
                  : const Text(
                'Hoàn tất gửi',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Caudex',
                    fontSize: 14,
                    color: Colors.black // Chữ đen nổi bật trên gradient
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Widget helper cho lợi ích
  Widget _buildBenefitItem(ThemeData theme, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktopOrTablet = screenWidth > 720;
    // Lấy max width giống register_screen để đồng bộ
    double maxFormWidth = isDesktopOrTablet ? 520 : screenWidth * 0.9; // Tăng nhẹ cho form dài hơn

    // ======================================================
    // #### SỬA LỖI DOUBLE HEADER ####
    // Loại bỏ Scaffold và AppBar.
    // Trả về trực tiếp nội dung để được render bên trong SliverFillRemaining của LandingScreen.
    // ======================================================
    return Center(
      child: SingleChildScrollView(
        // Thêm padding để nội dung không bị header che khuất khi ở đầu
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Container(
          constraints: BoxConstraints(maxWidth: maxFormWidth),
          padding: EdgeInsets.symmetric(
              horizontal: isDesktopOrTablet ? 40.0 : 20.0,
              vertical: 30.0
          ),
          // Dùng BlurredContainer để có nền mờ nhất quán
          child: BlurredContainer(
            borderRadius: BorderRadius.circular(16.0),
            padding: EdgeInsets.all(isDesktopOrTablet ? 32.0 : 24.0),
            child: _buildPartnershipContent(theme),
          ),
        ),
      ),
    );
  }
}