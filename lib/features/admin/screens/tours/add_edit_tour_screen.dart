import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:final_project/models/appwrite_tour.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:final_project/models/appwrite_tour_availability.dart';
import 'package:final_project/features/admin/providers/admin_tour_provider.dart';

class AddEditTourScreen extends StatefulWidget {
  static const String routeName = '/admin-add-edit-tour';
  final AppwriteTour? tourToEdit;

  const AddEditTourScreen({super.key, this.tourToEdit});

  @override
  State<AddEditTourScreen> createState() => _AddEditTourScreenState();
}

class _AddEditTourScreenState extends State<AddEditTourScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _isInit = true;

  // Controllers
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();
  final _locationController = TextEditingController();
  final _meetingPointController = TextEditingController();
  final _imagesController = TextEditingController();

  // State
  String? _selectedCategoryId;
  List<AppwriteCategory> _categories = [];
  List<AppwriteTourAvailability> _availableDates = [];

  // === THÊM MỚI: State cho isVetted ===
  bool _isVetted = false;
  // === KẾT THÚC THÊM MỚI ===

  AppwriteTour? _editingTour;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is AppwriteTour) {
        _editingTour = args;
      } else {
        _editingTour = widget.tourToEdit;
      }

      if (_editingTour != null) {
        _nameController.text = _editingTour!.name;
        _descriptionController.text = _editingTour!.description;
        _priceController.text = _editingTour!.price.toString();
        _durationController.text = _editingTour!.duration;
        _locationController.text = _editingTour!.location;
        _meetingPointController.text = _editingTour!.meetingPoint ?? '';
        _imagesController.text = _editingTour!.images.join(', ');
        _selectedCategoryId = _editingTour!.categoryId;

        // === SỬA: Khởi tạo giá trị isVetted ===
        _isVetted = _editingTour!.isVetted;
        // === KẾT THÚC SỬA ===

        if (_editingTour!.availableDates.isNotEmpty) {
          _availableDates = List.from(_editingTour!.availableDates);
        } else {
          _availableDates.add(AppwriteTourAvailability(
            date: _editingTour!.departureDate.toIso8601String().split('T')[0],
            slots: _editingTour!.slotsPerDay,
            slotsBooked: 0,
          ));
        }
      }
      _loadCategories();
      _isInit = false;
    }
  }

  Future<void> _loadCategories() async {
    final adminTourProvider = Provider.of<AdminTourProvider>(context, listen: false);
    if (adminTourProvider.categories.isEmpty) {
      await adminTourProvider.fetchCategories();
    }
    if (mounted) {
      setState(() {
        _categories = adminTourProvider.categories;
        if (_editingTour != null && _selectedCategoryId == null) {
          _selectedCategoryId = _editingTour!.categoryId;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _locationController.dispose();
    _meetingPointController.dispose();
    _imagesController.dispose();
    super.dispose();
  }

  Future<void> _addDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      int? slots = await _showSlotsDialog();
      if (slots != null && slots > 0) {
        setState(() {
          String dateStr = DateFormat('yyyy-MM-dd').format(pickedDate);
          _availableDates.removeWhere((e) => e.date == dateStr);
          _availableDates.add(AppwriteTourAvailability(
            date: dateStr,
            slots: slots,
            slotsBooked: 0,
          ));
          _availableDates.sort((a, b) => a.date.compareTo(b.date));
        });
      }
    }
  }

  Future<int?> _showSlotsDialog() async {
    TextEditingController _slotController = TextEditingController(text: '10');
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Nhập số chỗ tối đa"),
        content: TextField(
          controller: _slotController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Số vé"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(_slotController.text)),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _removeDate(int index) {
    setState(() {
      _availableDates.removeAt(index);
    });
  }

  Future<void> _saveTour() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn danh mục'), backgroundColor: Colors.red));
        return;
      }
      if (_availableDates.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng thêm ít nhất 1 ngày khởi hành'), backgroundColor: Colors.red));
        return;
      }

      setState(() { _isSaving = true; });

      final firstAvailability = _availableDates.first;
      String departureDateIso;
      try {
        departureDateIso = DateTime.parse(firstAvailability.date).toIso8601String();
      } catch(e) {
        departureDateIso = DateTime.now().toIso8601String();
      }

      final tourData = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.tryParse(_priceController.text) ?? 0.0,
        'duration': _durationController.text,
        'location': _locationController.text,
        'meetingPoint': _meetingPointController.text.isNotEmpty ? _meetingPointController.text : null,
        'images': _imagesController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
        'categoryId': _selectedCategoryId,

        // === THÊM MỚI: Thêm trường isVetted vào dữ liệu gửi đi ===
        'isVetted': _isVetted,
        // === KẾT THÚC THÊM MỚI ===

        // QUAN TRỌNG: Encode List sang JSON String
        'availableDates': _availableDates.map((e) => jsonEncode(e.toMap())).toList(),
        // Tương thích ngược
        'departureDate': departureDateIso,
        'slotsPerDay': firstAvailability.slots,

        'reviews': _editingTour?.reviews ?? [],
        if (_editingTour == null) 'rating': 0.0,
      };

      final provider = Provider.of<AdminTourProvider>(context, listen: false);
      bool success;

      if (_editingTour != null) {
        success = await provider.adminUpdateTour(_editingTour!.id, tourData);
      } else {
        success = await provider.adminCreateTour(tourData);
      }

      if (mounted) {
        setState(() { _isSaving = false; });
        if (success) {
          Navigator.of(context).pop(true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: ${provider.productError ?? "Không xác định"}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_editingTour != null ? 'Sửa Tour' : 'Thêm Tour Mới')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextFormField(_nameController, 'Tên Tour', isRequired: true),
              _buildTextFormField(_descriptionController, 'Mô tả', maxLines: 4, isRequired: true),
              Row(
                children: [
                  Expanded(child: _buildTextFormField(_priceController, 'Giá (VNĐ)', isRequired: true, isNumber: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextFormField(_durationController, 'Thời lượng', isRequired: true)),
                ],
              ),
              _buildTextFormField(_locationController, 'Địa điểm', isRequired: true),
              _buildTextFormField(_meetingPointController, 'Điểm tập trung'),
              const SizedBox(height: 16),
              _buildCategoryDropdown(),
              const SizedBox(height: 16),

              // === THÊM MỚI: Switch cho isVetted ===
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: theme.dividerColor),
                ),
                child: SwitchListTile(
                  title: const Text("Đã thẩm định 5 bước (GoLoca Vetted)"),
                  subtitle: const Text("Hiển thị huy hiệu tin cậy cho tour này"),
                  value: _isVetted,
                  onChanged: (bool value) {
                    setState(() {
                      _isVetted = value;
                    });
                  },
                  secondary: Icon(
                    _isVetted ? Icons.verified_user : Icons.verified_user_outlined,
                    color: _isVetted ? Colors.green : Colors.grey,
                  ),
                ),
              ),
              // === KẾT THÚC THÊM MỚI ===

              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Lịch trình & Số chỗ", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ElevatedButton.icon(
                    onPressed: _addDate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Thêm ngày"),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_availableDates.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: Colors.red.shade200), borderRadius: BorderRadius.circular(8), color: Colors.red.shade50),
                  child: const Center(child: Text("Cần ít nhất 1 ngày khởi hành", style: TextStyle(color: Colors.red))),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _availableDates.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = _availableDates[index];
                    return ListTile(
                      tileColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      leading: const Icon(Icons.calendar_month, color: Colors.blue),
                      title: Text("Ngày: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(item.date))}"),
                      subtitle: Text("Tổng: ${item.slots} vé | Đã đặt: ${item.slotsBooked}"),
                      trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _removeDate(index)),
                    );
                  },
                ),
              const SizedBox(height: 24),
              _buildTextFormField(_imagesController, 'Link ảnh (cách nhau dấu phẩy)', isRequired: true, maxLines: 2),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveTour,
                  style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white),
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : Text(_editingTour != null ? 'CẬP NHẬT TOUR' : 'TẠO TOUR', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField(TextEditingController controller, String label, {bool isRequired = false, int maxLines = 1, bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) return 'Bắt buộc nhập';
          if (isNumber && value != null && double.tryParse(value) == null) return 'Phải là số';
          return null;
        },
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategoryId,
      decoration: const InputDecoration(labelText: 'Danh mục', border: OutlineInputBorder()),
      items: _categories.map((c) => DropdownMenuItem(value: c.categoryId, child: Text(c.name))).toList(),
      onChanged: (val) => setState(() => _selectedCategoryId = val),
    );
  }
}