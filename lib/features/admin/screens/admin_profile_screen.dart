import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart'; // Vẫn dùng để đổi mật khẩu
import 'package:final_project/services/appwrite_service.dart'; // Để cập nhật tên account
import 'package:image_picker/image_picker.dart'; // Để chọn ảnh đại diện

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final _formKeyPassword = GlobalKey<FormState>();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmNewPasswordController = TextEditingController();

  bool _isEditingFullName = false;
  final _fullNameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _isPasswordSaving = false;
  bool _isNameSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeControllers();
    });
  }

  void _initializeControllers() {
    // Sử dụng listen:false vì đây là thiết lập ban đầu
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    if (authProvider.currentUser != null) {
      _fullNameController.text = authProvider.currentUser!.name;
    }
    // UserProfileProvider sẽ được dùng để lấy avatarUrl nếu admin có profile riêng
    // và cho chức năng đổi mật khẩu.
    // Nếu bạn muốn admin cũng có UserProfile document riêng trên Appwrite (khác với user thường)
    // thì bạn cần load nó ở đây. Hiện tại, ta giả định tên lấy từ Account object.
    if (profileProvider.userProfile != null && profileProvider.userProfile!.userId == authProvider.currentUser!.$id) {
      // Nếu admin có UserProfile document, có thể lấy avatar từ đó
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cập nhật controller nếu tên trong AuthProvider thay đổi (ví dụ sau khi refresh)
    final authProvider = Provider.of<AuthProvider>(context); // listen:true để cập nhật nếu tên thay đổi
    if (authProvider.currentUser != null && !_isEditingFullName) {
      _fullNameController.text = authProvider.currentUser!.name;
    }
  }


  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final authP = Provider.of<AuthProvider>(context, listen: false);

    // Admin cũng có thể có UserProfile document để lưu avatar
    // Nếu chưa có, bạn có thể tạo một UserProfile cho admin
    if (authP.currentUser == null) return;

    if (profileProvider.userProfile == null || profileProvider.userProfile!.userId != authP.currentUser!.$id) {
      // Nếu admin chưa có UserProfile document, hoặc UserProfileProvider đang giữ profile của user khác
      // Cần load hoặc tạo UserProfile cho admin hiện tại trước
      await profileProvider.loadUserProfile(authP.currentUser!.$id);
      if (profileProvider.userProfile == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tìm thấy hồ sơ để cập nhật ảnh. Vui lòng thử lại.'), backgroundColor: Colors.orange),
        );
        return;
      }
    }


    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        // UserProfileProvider đã có hàm uploadAndSetAvatar, admin cũng có thể dùng
        final success = await profileProvider.uploadAndSetAvatar(pickedFile);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success ? 'Ảnh đại diện đã được cập nhật!' : 'Lỗi tải lên ảnh: ${profileProvider.error ?? "Không xác định"}'),
              backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
            ),
          );
          // UserProfileProvider sẽ tự notifyListeners, AdminCustomAppBar sẽ cập nhật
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

  void _updateAdminName() async {
    if (_fullNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tên không được để trống'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _isNameSaving = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);

    try {
      // Cập nhật tên trên Appwrite Account object
      await appwriteService.updateUserNameOnAccount(_fullNameController.text.trim());
      // Cập nhật tên trong UserProfile document (nếu admin có)
      final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
      if (profileProvider.userProfile != null && profileProvider.userProfile!.userId == authProvider.currentUser!.$id) {
        await profileProvider.updateProfileData(profileFullName: _fullNameController.text.trim());
      } else if (profileProvider.userProfile == null && authProvider.currentUser != null){
        // Nếu admin chưa có UserProfile, tạo mới với tên này
        await profileProvider.loadUserProfile(authProvider.currentUser!.$id); // loadUserProfile sẽ tự tạo nếu chưa có
      }


      // Quan trọng: Refresh lại currentUser trong AuthProvider để cập nhật tên hiển thị ở mọi nơi
      await authProvider.refreshCurrentUser();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật tên thành công!'), backgroundColor: Colors.green),
        );
        setState(() {
          _isEditingFullName = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật tên: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isNameSaving = false);
      }
    }
  }

  void _changePassword() async {
    if (!_formKeyPassword.currentState!.validate()) return;
    setState(() => _isPasswordSaving = true);

    // UserProfileProvider có hàm changePassword, dùng chung được
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final success = await profileProvider.changePassword(
      _oldPasswordController.text,
      _newPasswordController.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Đổi mật khẩu thành công!' : 'Đổi mật khẩu thất bại: ${profileProvider.error ?? "Lỗi không xác định"}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
      if (success) {
        _formKeyPassword.currentState?.reset();
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmNewPasswordController.clear();
      }
    }
    if (mounted) {
      setState(() => _isPasswordSaving = false);
    }
  }

  Widget _buildInfoTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String currentValue,
    required TextEditingController controller,
    required bool isEditing,
    required VoidCallback onEditToggle,
    required VoidCallback onSave,
    bool isSaving = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      leading: Icon(icon, color: theme.colorScheme.primary, size: 26),
      title: Text(title, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7))),
      subtitle: isEditing
          ? Row(
        children: [
          Expanded(
            child: TextFormField( // Sử dụng TextFormField để có validation
              controller: controller,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintText: "Nhập $title mới",
                border: UnderlineInputBorder(borderSide: BorderSide(color: theme.dividerColor)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5)),
              ),
              keyboardType: keyboardType,
              autofocus: true,
              validator: validator,
            ),
          ),
          if (isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            IconButton(
              icon: Icon(Icons.done, color: theme.colorScheme.primary),
              onPressed: onSave,
              tooltip: "Lưu $title",
            )
        ],
      )
          : Text(currentValue.isNotEmpty ? currentValue : 'Chưa cập nhật', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
      trailing: !isEditing
          ? IconButton(
        icon: Icon(Icons.edit_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.7)),
        onPressed: onEditToggle,
        tooltip: "Sửa $title",
      )
          : IconButton( // Nút cancel khi đang edit
        icon: Icon(Icons.cancel_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.7)),
        onPressed: onEditToggle, // Gọi lại onEditToggle để tắt chế độ sửa
        tooltip: "Hủy",
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Dùng Consumer để UI tự cập nhật khi avatarUrl hoặc tên trong AuthProvider thay đổi
    return Consumer2<AuthProvider, UserProfileProvider>(
      builder: (context, authProvider, profileProvider, child) {
        if (authProvider.isLoading || (authProvider.isLoggedIn && authProvider.currentUser == null)) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!authProvider.isLoggedIn) {
          // Trường hợp này không nên xảy ra nếu AdminLayoutScreen đã check, nhưng để an toàn
          return const Center(child: Text("Vui lòng đăng nhập lại."));
        }

        // Lấy avatar từ UserProfileProvider nếu admin có profile
        // Nếu admin không có UserProfile riêng (ví dụ chỉ dùng Account object), avatarUrl có thể là null
        String? adminAvatarUrl = (profileProvider.userProfile != null &&
            profileProvider.userProfile!.userId == authProvider.currentUser!.$id)
            ? profileProvider.userProfile!.avatarUrl
            : null; // Hoặc một ảnh placeholder mặc định cho admin nếu muốn


        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hồ sơ Quản trị viên', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 22)),
              const SizedBox(height: 24),

              // Phần thông tin cá nhân
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 45,
                                backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.6),
                                backgroundImage: (adminAvatarUrl != null && adminAvatarUrl.isNotEmpty)
                                    ? NetworkImage(adminAvatarUrl)
                                    : null, // Không dùng AssetImage ở đây trừ khi có sẵn
                                child: (adminAvatarUrl == null || adminAvatarUrl.isEmpty)
                                    ? Icon(Icons.shield_moon_outlined, size: 40, color: theme.colorScheme.primary)
                                    : null,
                              ),
                              Material(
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
                            ],
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  authProvider.currentUser?.name ?? 'Admin',
                                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  authProvider.currentUser?.email ?? 'N/A',
                                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.badge_outlined,
                        title: 'Tên hiển thị',
                        currentValue: _fullNameController.text, // Luôn lấy từ controller
                        controller: _fullNameController,
                        isEditing: _isEditingFullName,
                        isSaving: _isNameSaving,
                        onEditToggle: () {
                          setState(() {
                            if (_isEditingFullName) { // Nếu đang sửa mà nhấn cancel
                              _fullNameController.text = authProvider.currentUser?.name ?? ''; // Reset về giá trị cũ
                            }
                            _isEditingFullName = !_isEditingFullName;
                          });
                        },
                        onSave: _updateAdminName,
                        validator: (value) => (value == null || value.trim().isEmpty) ? 'Tên không được để trống' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Phần đổi mật khẩu
              Text('Đổi mật khẩu', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKeyPassword,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _oldPasswordController,
                          decoration: const InputDecoration(labelText: 'Mật khẩu cũ', prefixIcon: Icon(Icons.vpn_key_outlined, size: 20)),
                          obscureText: true,
                          validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng nhập mật khẩu cũ' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _newPasswordController,
                          decoration: const InputDecoration(labelText: 'Mật khẩu mới', prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu mới!';
                            if (value.length < 8) return 'Mật khẩu mới phải ít nhất 8 ký tự!';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmNewPasswordController,
                          decoration: const InputDecoration(labelText: 'Xác nhận mật khẩu mới', prefixIcon: Icon(Icons.lock_reset_rounded, size: 20)),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Vui lòng xác nhận mật khẩu mới';
                            if (value != _newPasswordController.text) return 'Mật khẩu xác nhận không khớp';
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isPasswordSaving ? null : _changePassword,
                          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                          child: _isPasswordSaving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : const Text('Lưu mật khẩu mới'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30), // Khoảng trống dưới cùng
            ],
          ),
        );
      },
    );
  }
}