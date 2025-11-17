import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:image_picker/image_picker.dart';

class AdminProfileScreen extends StatefulWidget {
  static const String routeName = '/admin/profile'; // Đã thêm định nghĩa routeName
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

  final double _maxContentWidth = 700.0; // Content width limit

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeControllers();
    });
  }

  void _initializeControllers() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);

    if (authProvider.currentUser != null) {
      _fullNameController.text = authProvider.currentUser!.name;
    }
    // UserProfileProvider will be used for changing the password.
    // We assume the name is taken from the Account object.
    if (profileProvider.userProfile != null && profileProvider.userProfile!.userId == authProvider.currentUser!.$id) {
      // If admin has a UserProfile doc, avatar can be loaded from there
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Update controller if the name in AuthProvider changes (e.g., after a refresh)
    final authProvider = Provider.of<AuthProvider>(context);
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

    // Admins can also have a UserProfile document to store their avatar
    if (authP.currentUser == null) return;

    if (profileProvider.userProfile == null || profileProvider.userProfile!.userId != authP.currentUser!.$id) {
      // If admin doesn't have a UserProfile document, or the provider holds another user's profile
      // Load or create the UserProfile for the current admin first
      await profileProvider.loadUserProfile(authP.currentUser!.$id);
      if (profileProvider.userProfile == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not find profile to update photo. Please try again.'), backgroundColor: Colors.orange),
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
        // UserProfileProvider has an uploadAndSetAvatar method, which admins can also use
        final success = await profileProvider.uploadAndSetAvatar(pickedFile);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success ? 'Avatar updated successfully!' : 'Error uploading photo: ${profileProvider.error ?? "Unknown"}'),
              backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select or upload photo: ${e.toString()}'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  void _updateAdminName() async {
    if (_fullNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _isNameSaving = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);

    try {
      // Update name on the Appwrite Account object
      await appwriteService.updateUserNameOnAccount(_fullNameController.text.trim());
      // Update name in the UserProfile document (if admin has one)
      final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
      if (profileProvider.userProfile != null && profileProvider.userProfile!.userId == authProvider.currentUser!.$id) {
        await profileProvider.updateProfileData(profileFullName: _fullNameController.text.trim());
      } else if (profileProvider.userProfile == null && authProvider.currentUser != null){
        // If admin doesn't have a UserProfile, create one with this name
        await profileProvider.loadUserProfile(authProvider.currentUser!.$id); // loadUserProfile will auto-create if non-existent
      }


      // Important: Refresh currentUser in AuthProvider to update the name everywhere
      await authProvider.refreshCurrentUser();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Name updated successfully!'), backgroundColor: Colors.green),
        );
        setState(() {
          _isEditingFullName = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating name: ${e.toString()}'), backgroundColor: Colors.red),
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

    // UserProfileProvider has a reusable changePassword method
    final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
    final success = await profileProvider.changePassword(
      _oldPasswordController.text,
      _newPasswordController.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Password changed successfully!' : 'Password change failed: ${profileProvider.error ?? "Unknown error"}'),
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
            child: TextFormField( // Use TextFormField for validation
              controller: controller,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintText: "Enter new $title",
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
              tooltip: "Save $title",
            )
        ],
      )
          : Text(currentValue.isNotEmpty ? currentValue : 'Not set', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
      trailing: !isEditing
          ? IconButton(
        icon: Icon(Icons.edit_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.7)),
        onPressed: onEditToggle,
        tooltip: "Edit $title",
      )
          : IconButton( // Cancel button when editing
        icon: Icon(Icons.cancel_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.7)),
        onPressed: onEditToggle, // Call onEditToggle to cancel editing mode
        tooltip: "Cancel",
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Use Consumer to auto-update UI when avatarUrl or name in AuthProvider changes
    return Consumer2<AuthProvider, UserProfileProvider>(
      builder: (context, authProvider, profileProvider, child) {
        if (authProvider.isLoading || (authProvider.isLoggedIn && authProvider.currentUser == null)) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!authProvider.isLoggedIn) {
          // This case shouldn't happen if AdminLayoutScreen checks correctly, but for safety
          return const Center(child: Text("Please log in again."));
        }

        // Get avatar from UserProfileProvider if admin has a profile
        String? adminAvatarUrl = (profileProvider.userProfile != null &&
            profileProvider.userProfile!.userId == authProvider.currentUser!.$id)
            ? profileProvider.userProfile!.avatarUrl
            : null;

        return Center( // Center the content
          child: Container(
            constraints: BoxConstraints(maxWidth: _maxContentWidth), // Apply width constraint
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Admin Profile', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 22)),
                  const SizedBox(height: 24),

                  // Personal info section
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
                                        : null,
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
                            title: 'Display Name',
                            currentValue: _fullNameController.text, // Always get from controller
                            controller: _fullNameController,
                            isEditing: _isEditingFullName,
                            isSaving: _isNameSaving,
                            onEditToggle: () {
                              setState(() {
                                if (_isEditingFullName) { // If currently editing and cancel is pressed
                                  _fullNameController.text = authProvider.currentUser?.name ?? ''; // Reset to old value
                                }
                                _isEditingFullName = !_isEditingFullName;
                              });
                            },
                            onSave: _updateAdminName,
                            validator: (value) => (value == null || value.trim().isEmpty) ? 'Name cannot be empty' : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Change password section
                  Text('Change Password', style: theme.textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600)),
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
                              decoration: const InputDecoration(labelText: 'Old Password', prefixIcon: Icon(Icons.vpn_key_outlined, size: 20)),
                              obscureText: true,
                              validator: (value) => (value == null || value.isEmpty) ? 'Please enter your old password' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _newPasswordController,
                              decoration: const InputDecoration(labelText: 'New Password', prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Please enter a new password';
                                if (value.length < 8) return 'New password must be at least 8 characters';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _confirmNewPasswordController,
                              decoration: const InputDecoration(labelText: 'Confirm New Password', prefixIcon: Icon(Icons.lock_reset_rounded, size: 20)),
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Please confirm your new password';
                                if (value != _newPasswordController.text) return 'Passwords do not match';
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: _isPasswordSaving ? null : _changePassword,
                              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                              child: _isPasswordSaving
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                                  : const Text('Save New Password'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30), // Bottom spacing
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}