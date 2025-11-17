// final_project/lib/features/admin/screens/user_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/features/admin/providers/admin_user_management_provider.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});
  static const String routeName = '/admin-user-management';
  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final double _maxContentWidth = 900.0; // Giới hạn chiều rộng nội dung

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<AdminUserManagementProvider>(context, listen: false);
    if (provider.users.isEmpty) {
      provider.fetchUsers(refresh: true);
    }
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final provider = Provider.of<AdminUserManagementProvider>(context, listen: false);
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        provider.hasMoreUsers &&
        !provider.isLoading) {
      provider.fetchUsers(searchQuery: _searchController.text.trim());
    }
  }

  void _onSearchChanged(String query) {
    Provider.of<AdminUserManagementProvider>(context, listen: false)
        .fetchUsers(searchQuery: query.trim(), refresh: true);
  }

  // --- START: MODIFIED EDIT DIALOG ---
  void _showEditUserDialog(BuildContext context, aw_models.User user) {
    final provider = Provider.of<AdminUserManagementProvider>(context, listen: false);
    final formKey = GlobalKey<FormState>();

    // Controllers
    final nameController = TextEditingController(text: user.name);
    final emailController = TextEditingController(text: user.email);
    final phoneController = TextEditingController(text: user.phone);

    // Store initial values to compare later
    final initialName = user.name;
    final initialEmail = user.email;
    final initialPhone = user.phone;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text("Editing a user account", style: Theme.of(context).textTheme.titleLarge),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (value) => value == null || value.isEmpty ? 'Please enter your name!' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Vui lòng nhập email';
                      if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) return 'Email không hợp lệ';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'Phone number'),
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                // Build a payload with ONLY the changed fields
                final Map<String, dynamic> updatePayload = {};

                final newName = nameController.text.trim();
                final newEmail = emailController.text.trim();
                final newPhone = phoneController.text.trim();

                if (newName != initialName) {
                  updatePayload['newName'] = newName;
                }
                if (newEmail != initialEmail) {
                  updatePayload['newEmail'] = newEmail;
                }
                if (newPhone != initialPhone) {
                  updatePayload['newPhone'] = newPhone;
                }

                if (updatePayload.isEmpty) {
                  // No changes were made
                  Navigator.of(ctx).pop();
                  return;
                }

                // Add userId to payload
                updatePayload['userId'] = user.$id;

                // Call the provider with the precise payload
                final success = await provider.updateUserDetailsByAdmin(
                  userId: updatePayload['userId'],
                  newName: updatePayload['newName'],
                  newEmail: updatePayload['newEmail'],
                  newPhone: updatePayload['newPhone'],
                );

                if (mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? "Update successful!" : "Update failed: ${provider.error}"),
                      backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
                    ),
                  );
                }
              },
              child: const Text("Save changes"),
            ),
          ],
        );
      },
    );
  }
  // --- END: MODIFIED EDIT DIALOG ---

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<AdminUserManagementProvider>(context);

    return Center( // Căn giữa nội dung
      child: Container(
        constraints: BoxConstraints(maxWidth: _maxContentWidth), // Áp dụng giới hạn chiều rộng
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("User Management", style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: 'Search for users by name',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                          : null,
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ],
              ),
            ),
            if (provider.isLoading && provider.users.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (provider.error != null && provider.users.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text("Error: ${provider.error}", style: TextStyle(color: theme.colorScheme.error)),
                  ),
                ),
              )
            else if (provider.users.isEmpty)
                const Expanded(child: Center(child: Text("No users found.")))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Text("Display ${provider.users.length} of ${provider.totalUsersCount} users", style: theme.textTheme.bodySmall),
                ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                itemCount: provider.users.length + (provider.hasMoreUsers ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == provider.users.length) {
                    return provider.isLoading
                        ? const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                        : const SizedBox.shrink();
                  }
                  final user = provider.users[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?', style: TextStyle(color: theme.colorScheme.onPrimaryContainer)),
                      ),
                      title: Text(user.name, style: theme.textTheme.titleMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(user.email, style: theme.textTheme.bodySmall?.copyWith(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: user.status,
                            onChanged: (newStatus) async {
                              final success = await provider.toggleUserStatus(user.$id, user.status);
                              if (mounted && !success) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text("Error: ${provider.error ?? 'Cannot change the user status'}"),
                                  backgroundColor: theme.colorScheme.error,
                                ));
                              }
                            },
                            activeColor: Colors.green,
                            inactiveThumbColor: Colors.red,
                          ),
                          IconButton(
                            icon: Icon(Icons.edit_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.8)),
                            onPressed: () => _showEditUserDialog(context, user),
                          ),
                        ],
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}