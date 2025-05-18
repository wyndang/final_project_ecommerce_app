// final_project/lib/features/profiles/widgets/user_profile_info_section.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';

class UserProfileInfoSection extends StatefulWidget {
  const UserProfileInfoSection({super.key});

  @override
  State<UserProfileInfoSection> createState() => _UserProfileInfoSectionState();
}

class _UserProfileInfoSectionState extends State<UserProfileInfoSection> {
  bool _isEditingFullName = false;
  bool _isEditingPhone = false;
  bool _isEditingAddress = false;

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  final _formKey = GlobalKey<FormState>(); // Vẫn giữ lại nếu có validation cho từng field
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeControllers();
    });
  }

  void _initializeControllers() {
    // Sử dụng listen:false trong initState và các hàm gọi một lần
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (profileProvider.userProfile != null) {
      _fullNameController.text = profileProvider.userProfile!.fullName;
      _phoneController.text = profileProvider.userProfile!.phone ?? "";
      _addressController.text = profileProvider.userProfile!.address ?? "";
    } else if (authProvider.currentUser != null) {
      _fullNameController.text = authProvider.currentUser!.name;
      // Các trường khác sẽ trống nếu profile chưa có
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cập nhật controller nếu userProfile thay đổi từ provider (ví dụ sau khi fetch/lưu)
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false); // Nghe sự thay đổi ở đây
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Chỉ cập nhật controller nếu không ở chế độ chỉnh sửa cho trường đó
    if (profileProvider.userProfile != null) {
      if (!_isEditingFullName) {
        _fullNameController.text = profileProvider.userProfile!.fullName;
      }
      if (!_isEditingPhone) {
        _phoneController.text = profileProvider.userProfile!.phone ?? "";
      }
      if (!_isEditingAddress) {
        _addressController.text = profileProvider.userProfile!.address ?? "";
      }
    } else if (authProvider.currentUser != null && !_isEditingFullName) {
      // Fallback cho full name nếu profile là null
      _fullNameController.text = authProvider.currentUser!.name;
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        final success = await profileProvider.uploadAndSetAvatar(pickedFile);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success ? 'Ảnh đại diện đã được cập nhật!' : 'Lỗi tải lên ảnh: ${profileProvider.error ?? "Không xác định"}'),
              backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
            ),
          );
          if (success) {
            // Không cần reload toàn bộ profile ở đây nữa vì UserProfileProvider sẽ notifyListeners
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn hoặc tải ảnh: ${e.toString()}'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  Widget _buildInfoRow({
    required IconData icon,
    // required String label, // Bỏ label vì sẽ hiển thị placeholder trong TextFormField
    required String currentValue,
    required TextEditingController controller,
    required bool isEditing,
    required VoidCallback onEditToggle, // Hàm để bật/tắt và lưu khi nhấn Done
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool canEdit = true, // Quan trọng: quyết định có icon bút hay không
    int maxLines = 1,
    String? hintText, // Placeholder cho TextFormField
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0), // Giảm padding một chút
      child: Row(
        crossAxisAlignment: maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: maxLines > 1 ? 6.0 : 0.0, right: 16.0),
            child: Icon(icon, size: 22, color: theme.iconTheme.color?.withOpacity(0.7)),
          ),
          Expanded(
            child: isEditing && canEdit
                ? TextFormField(
              controller: controller,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: hintText ?? 'Nhập thông tin...',
                hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    color: theme.colorScheme.onSurface.withOpacity(0.5)
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
                ),
                errorBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: theme.colorScheme.error, width: 1.0),
                ),
                focusedErrorBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: theme.colorScheme.error, width: 1.5),
                ),
              ),
              keyboardType: keyboardType,
              validator: validator,
              maxLines: maxLines,
              autofocus: true, // Tự động focus khi chuyển sang edit
            )
                : InkWell( // Cho phép nhấn vào Text để vào chế độ edit nếu canEdit
              onTap: canEdit ? onEditToggle : null,
              child: Padding( // Thêm padding để dễ nhấn hơn
                padding: const EdgeInsets.symmetric(vertical: 10.5), // Giống TextFormField
                child: Text(
                  currentValue.isNotEmpty ? currentValue : (canEdit ? (hintText ?? 'Chưa cập nhật') : currentValue),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    color: currentValue.isNotEmpty
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.6),
                    height: 1.3,
                  ),
                  maxLines: maxLines == 1 ? 2 : maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (canEdit) // Chỉ hiển thị icon nếu trường đó cho phép chỉnh sửa
            IconButton(
              icon: Icon(
                isEditing ? Icons.done : Icons.edit_outlined,
                size: 20,
                color: isEditing ? theme.colorScheme.primary : theme.iconTheme.color?.withOpacity(0.6),
              ),
              onPressed: onEditToggle, // onEditToggle sẽ xử lý việc lưu khi isEditing là true (nhấn Done)
            ),
        ],
      ),
    );
  }

  // Hàm được gọi khi nhấn icon "Done" của một trường cụ thể (hoặc khi onEditToggle được gọi lúc isEditing = true)
  void _saveFieldAndUpdateState(String fieldName) async {
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    String? updatedValue;
    bool validationPassed = true;

    // 1. Lấy giá trị mới và validate (nếu có)
    if (fieldName == 'fullName') {
      if (_fullNameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Họ tên không được để trống.'), backgroundColor: Colors.orange));
        _fullNameController.text = profileProvider.userProfile?.fullName ?? authProvider.currentUser?.name ?? ""; // Reset
        validationPassed = false;
      } else {
        updatedValue = _fullNameController.text.trim();
      }
    } else if (fieldName == 'phone') {
      if (_phoneController.text.isNotEmpty && !RegExp(r'^[0-9]{10,11}$').hasMatch(_phoneController.text)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Số điện thoại không hợp lệ.'), backgroundColor: Colors.orange));
        _phoneController.text = profileProvider.userProfile?.phone ?? ""; // Reset
        validationPassed = false;
      } else {
        updatedValue = _phoneController.text.trim();
      }
    } else if (fieldName == 'address') {
      updatedValue = _addressController.text.trim();
      // Không có validation cụ thể cho địa chỉ ở đây, nhưng bạn có thể thêm nếu muốn
    }

    // 2. Tắt chế độ chỉnh sửa cho trường hiện tại bất kể lưu thành công hay không
    // để người dùng không bị kẹt ở chế độ sửa nếu có lỗi validation
    setState(() {
      if (fieldName == 'fullName') _isEditingFullName = false;
      if (fieldName == 'phone') _isEditingPhone = false;
      if (fieldName == 'address') _isEditingAddress = false;
    });

    // 3. Nếu validation không qua, không thực hiện lưu
    if (!validationPassed) return;

    // 4. Kiểm tra xem giá trị có thực sự thay đổi không
    bool hasChanged = false;
    if (fieldName == 'fullName' && updatedValue != (profileProvider.userProfile?.fullName ?? authProvider.currentUser?.name)) {
      hasChanged = true;
    } else if (fieldName == 'phone' && updatedValue != (profileProvider.userProfile?.phone ?? "")) {
      hasChanged = true;
    } else if (fieldName == 'address' && updatedValue != (profileProvider.userProfile?.address ?? "")) {
      hasChanged = true;
    }

    if (!hasChanged) {
      print("No changes detected for $fieldName.");
      return; // Không cần gọi API nếu không có gì thay đổi
    }

    // 5. Tiến hành cập nhật
    // Tạo một map chỉ chứa trường cần cập nhật
    Map<String, dynamic> dataToUpdate = {};
    if (fieldName == 'fullName') dataToUpdate['profileFullName'] = updatedValue;
    if (fieldName == 'phone') dataToUpdate['phone'] = updatedValue; // Gửi "" nếu rỗng
    if (fieldName == 'address') dataToUpdate['address'] = updatedValue; // Gửi "" nếu rỗng

    // Nếu bạn muốn cập nhật tên hiển thị trên Account object của Appwrite (khác với UserProfile document)
    // thì cần xử lý riêng. Hiện tại, hàm updateProfileData chỉ cập nhật UserProfile document.
    // Ví dụ: nếu fullName thay đổi, bạn có thể muốn gọi thêm:
    // if (fieldName == 'fullName' && updatedValue != authProvider.currentUser?.name) {
    //   await authProvider.updateAccountName(updatedValue!); // Cần thêm hàm này vào AuthProvider
    // }

    final success = await profileProvider.updateProfileData(
      profileFullName: fieldName == 'fullName' ? updatedValue : profileProvider.userProfile?.fullName,
      phone: fieldName == 'phone' ? (updatedValue!.isEmpty ? null : updatedValue) : profileProvider.userProfile?.phone,
      address: fieldName == 'address' ? (updatedValue!.isEmpty ? null : updatedValue) : profileProvider.userProfile?.address,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Đã cập nhật $fieldName.' : 'Lỗi cập nhật $fieldName: ${profileProvider.error ?? "Lỗi không xác định"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 2),
        ),
      );
      if (success) {
        // UserProfileProvider sẽ tự động notifyListeners và cập nhật userProfile
        // Không cần gọi loadUserProfile ở đây nữa trừ khi bạn muốn đảm bảo dữ liệu từ server là mới nhất ngay lập tức
        // và bỏ qua cache (nếu có) trong provider.
        // Tuy nhiên, vì provider đã cập nhật local userProfile và notify, UI nên tự động phản ánh.
      } else {
        // Nếu lưu thất bại, khôi phục giá trị cũ cho controller từ provider
        // và đảm bảo UI quay về trạng thái hiển thị (đã làm ở trên)
        _initializeControllers(); // Gọi lại để reset về giá trị từ provider
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    // Sử dụng Consumer ở đây để rebuild khi userProfile trong provider thay đổi
    return Consumer<UserProfileProvider>(
      builder: (context, profileProvider, child) {
        final userProfile = profileProvider.userProfile;
        final authProvider = Provider.of<AuthProvider>(context, listen: false); // Không cần listen ở đây
        final theme = Theme.of(context);

        // Cập nhật controller mỗi khi widget rebuild nếu không ở chế độ chỉnh sửa
        // Điều này quan trọng để đảm bảo dữ liệu hiển thị luôn là mới nhất từ provider
        if (userProfile != null) {
          if (!_isEditingFullName) _fullNameController.text = userProfile.fullName;
          if (!_isEditingPhone) _phoneController.text = userProfile.phone ?? "";
          if (!_isEditingAddress) _addressController.text = userProfile.address ?? "";
        } else if (authProvider.currentUser != null) {
          if (!_isEditingFullName) _fullNameController.text = authProvider.currentUser!.name;
        }


        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form( // Form vẫn cần thiết nếu bạn dùng TextFormField và validator
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                          backgroundImage: (userProfile?.avatarUrl != null && userProfile!.avatarUrl!.isNotEmpty)
                              ? NetworkImage(userProfile.avatarUrl!)
                              : const AssetImage('assets/images/placeholder_avatar.png') as ImageProvider,
                          onBackgroundImageError: (exception, stackTrace) {
                            print("Lỗi tải ảnh avatar: $exception");
                          },
                          child: profileProvider.isUploadingAvatar
                              ? CircularProgressIndicator(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                            strokeWidth: 2.5,
                          )
                              : null,
                        ),
                        if(!profileProvider.isUploadingAvatar)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Material(
                              color: theme.colorScheme.primary,
                              shape: const CircleBorder(),
                              elevation: 2,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _pickAndUploadAvatar,
                                child: const Padding(
                                  padding: EdgeInsets.all(6.0),
                                  child: Icon(Icons.camera_alt, color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.only(top: 10), // Để tên thẳng hàng với avatar
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              userProfile?.fullName ?? authProvider.currentUser?.name ?? "Người dùng",
                              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 20),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authProvider.currentUser?.email ?? "email@example.com",
                              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Divider(color: theme.dividerColor.withOpacity(0.5)),
                const SizedBox(height: 16),

                Text("Profile", style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),

                _buildInfoRow(
                  icon: Icons.badge_outlined,
                  currentValue: _fullNameController.text, // Lấy từ controller để phản ánh thay đổi ngay
                  controller: _fullNameController,
                  isEditing: _isEditingFullName,
                  hintText: 'Enter your full name',
                  onEditToggle: () {
                    if (_isEditingFullName) { // Đang từ edit -> done
                      _saveFieldAndUpdateState('fullName');
                    } else { // Từ display -> edit
                      setState(() => _isEditingFullName = true);
                    }
                  },
                  validator: (value) => (value == null || value.trim().isEmpty) ? '"Full name cannot be empty"' : null,
                ),

                _buildInfoRow(
                  icon: Icons.email_outlined,
                  currentValue: authProvider.currentUser?.email ?? "N/A",
                  controller: TextEditingController(text: authProvider.currentUser?.email ?? "N/A"), // Dùng controller tạm vì không sửa
                  isEditing: false, // Email không cho sửa
                  canEdit: false,   // Không hiển thị bút
                  onEditToggle: () {},
                ),

                _buildInfoRow(
                  icon: Icons.phone_outlined,
                  currentValue: _phoneController.text,
                  controller: _phoneController,
                  isEditing: _isEditingPhone,
                  hintText: 'Enter your phone number',
                  onEditToggle: () {
                    if (_isEditingPhone) {
                      _saveFieldAndUpdateState('phone');
                    } else {
                      setState(() => _isEditingPhone = true);
                    }
                  },
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value != null && value.isNotEmpty && !RegExp(r'^[0-9]{10,11}$').hasMatch(value)) {
                      return '"Invalid phone number"';
                    }
                    return null;
                  },
                ),

                _buildInfoRow(
                  icon: Icons.location_on_outlined,
                  currentValue: _addressController.text,
                  controller: _addressController,
                  isEditing: _isEditingAddress,
                  hintText: 'Enter the primary address (house number, street)',
                  onEditToggle: () {
                    if (_isEditingAddress) {
                      _saveFieldAndUpdateState('address');
                    } else {
                      setState(() => _isEditingAddress = true);
                    }
                  },
                  maxLines: 2, // Cho phép địa chỉ nhiều dòng
                ),
                // Không cần nút "Lưu thay đổi" chung ở đây nữa
              ],
            ),
          ),
        );
      },
    );
  }
}