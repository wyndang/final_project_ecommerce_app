// final_project/lib/features/admin/screens/user_management_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/features/admin/providers/admin_user_management_provider.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminUserManagementProvider>(context, listen: false)
          .fetchUsers(refresh: true);
    });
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
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300 && // Ngưỡng để load thêm
        provider.hasMoreUsers &&
        !provider.isLoading) { // Chỉ load khi không có tác vụ loading nào khác
      provider.fetchUsers(searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim());
    }
  }

  void _performSearch() {
    Provider.of<AdminUserManagementProvider>(context, listen: false)
        .fetchUsers(searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(), refresh: true);
  }

  Future<void> _showEditUserDialog(BuildContext context, aw_models.User user) async {
    final provider = Provider.of<AdminUserManagementProvider>(context, listen: false);
    final nameController = TextEditingController(text: user.name);
    final emailController = TextEditingController(text: user.email);
    final phoneController = TextEditingController(text: user.phone);
    // Thêm controller cho labels nếu bạn muốn sửa labels
    // final labelsController = TextEditingController(text: user.labels.join(', '));
    final formKey = GlobalKey<FormState>();

    final Map<String, dynamic>? updatedDetails = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Sửa thông tin: ${user.name.isNotEmpty ? user.name : user.email}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Tên đầy đủ'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Tên không được để trống' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'Email không được trống';
                        if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(value.trim())) {
                          return 'Email không hợp lệ';
                        }
                        return null;
                      }
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: 'Số điện thoại (VD: +84xxxxxxxxx)'),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty && !RegExp(r'^\+?[0-9]{10,15}$').hasMatch(value.trim())) {
                          return 'Số điện thoại không hợp lệ';
                        }
                        return null;
                      }
                  ),
                  // TODO: Thêm trường nhập Labels nếu cần
                  // TextFormField(
                  //   controller: labelsController,
                  //   decoration: const InputDecoration(labelText: 'Labels (cách nhau bởi dấu phẩy)'),
                  // ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Hủy'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Lưu'),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop({
                    'name': nameController.text.trim(),
                    'email': emailController.text.trim(),
                    'phone': phoneController.text.trim().isNotEmpty ? phoneController.text.trim() : null,
                    // 'labels': labelsController.text.split(',').map((l) => l.trim()).where((l) => l.isNotEmpty).toList(),
                  });
                }
              },
            ),
          ],
        );
      },
    );

    if (updatedDetails != null && mounted) {
      bool success = await provider.updateUserDetailsByAdmin(
        userId: user.$id,
        newName: updatedDetails['name'] as String?,
        newEmail: updatedDetails['email'] as String?,
        newPhone: updatedDetails['phone'] as String?,
        // newLabels: updatedDetails['labels'] as List<String>?,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Cập nhật thông tin thành công!' : 'Cập nhật thất bại: ${provider.error ?? 'Lỗi không xác định'}'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AdminUserManagementProvider>(
      builder: (context, provider, child) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Tìm kiếm người dùng (theo tên, email, ID)',
                  hintText: 'Nhập từ khóa...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.clear), onPressed: (){
                    _searchController.clear();
                    _performSearch();
                  })
                      : null,
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onSubmitted: (_) => _performSearch(),
              ),
            ),
            if (provider.isLoading && provider.users.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (provider.error != null && provider.users.isEmpty)
              Expanded(
                child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                          const SizedBox(height: 8),
                          Text("Lỗi: ${provider.error}", style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: () => provider.fetchUsers(refresh: true, searchQuery: _searchController.text.trim().isEmpty ? null : _searchController.text.trim()),
                            child: const Text("Thử lại"),
                          )
                        ],
                      ),
                    )
                ),
              )
            else if (provider.users.isEmpty)
                const Expanded(child: Center(child: Text("Không tìm thấy người dùng nào.")))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Hiển thị ${provider.users.length} của ${provider.totalUsersCount}",
                          style: theme.textTheme.bodySmall),
                      // Bạn có thể thêm các nút phân trang nếu không dùng infinite scroll
                    ],
                  ),
                ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                itemCount: provider.users.length + (provider.hasMoreUsers && provider.isLoading ? 1 : 0), // Hiển thị loading ở cuối nếu đang load more
                itemBuilder: (context, index) {
                  if (index == provider.users.length) {
                    return provider.isLoading // Chỉ hiển thị loading nếu đang fetchMore và có hasMore
                        ? const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2,)),
                    )
                        : const SizedBox.shrink();
                  }
                  final user = provider.users[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          user.name.isNotEmpty ? user.name[0].toUpperCase() : (user.email.isNotEmpty ? user.email[0].toUpperCase() : 'U'),
                          style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(user.name.isNotEmpty ? user.name : '(Chưa có tên)', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.email, style: theme.textTheme.bodySmall),
                          Text("ID: ${user.$id}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey[600])),
                          Text("Ngày tạo: ${DateFormat('dd/MM/yyyy HH:mm', 'vi_VN').format(DateTime.parse(user.$createdAt))}", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text("Trạng thái: ", style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: user.status ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  user.status ? 'Hoạt động' : 'Bị khóa',
                                  style: TextStyle(color: user.status ? Colors.green.shade700 : Colors.red.shade700, fontSize: 9.5, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                          if(user.labels.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3.0),
                              child: Wrap(
                                spacing: 4.0,
                                runSpacing: 2.0,
                                children: user.labels.map((label) => Chip(
                                  label: Text(label, style: const TextStyle(fontSize: 9)),
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                                  labelPadding: const EdgeInsets.symmetric(horizontal: 2.0),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: theme.colorScheme.secondaryContainer.withOpacity(0.7),
                                  side: BorderSide.none,
                                )).toList(),
                              ),
                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit_outlined, color: theme.colorScheme.secondary, size: 20),
                            tooltip: "Sửa thông tin",
                            onPressed: () => _showEditUserDialog(context, user),
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(),
                          ),
                          Switch(
                            value: user.status,
                            onChanged: (bool value) async {
                              await provider.toggleUserStatus(user.$id, user.status);
                            },
                            activeColor: Colors.green.shade600,
                            inactiveThumbColor: Colors.red.shade600,
                            activeTrackColor: Colors.green.withOpacity(0.4),
                            inactiveTrackColor: Colors.red.withOpacity(0.4),
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ],
                      ),
                      // isThreeLine: true, // Tự động điều chỉnh dựa trên nội dung
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}