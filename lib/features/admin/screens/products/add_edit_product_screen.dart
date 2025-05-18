// lib/features/admin/screens/products/add_edit_product_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/models/appwrite_product.dart';
import 'package:final_project/models/appwrite_category.dart';
import 'package:final_project/features/admin/providers/admin_product_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer' as developer;
import 'package:flutter/services.dart';

class AddEditProductScreen extends StatefulWidget {
  static const String routeName = '/admin/add-edit-product';
  final AppwriteProduct? productToEdit;

  const AddEditProductScreen({super.key, this.productToEdit});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  late AdminProductProvider _productProvider;

  final _appProductIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _inventoryController = TextEditingController();
  final _shortDescriptionController = TextEditingController();
  final _detailedDescriptionController = TextEditingController();
  final _brandController = TextEditingController();
  final _discountPercentageController = TextEditingController();
  final _discountTagController = TextEditingController();
  final _variantsController = TextEditingController();
  final _productGroupIdController = TextEditingController();

  String? _selectedCategoryId;
  bool _isPromotionalProduct = false;
  bool _isNew = false;
  bool _isBestSeller = false;

  XFile? _pickedMainImageFile;
  List<XFile> _pickedMoreImageFiles = [];

  String? _currentMainImageSourceForDisplay; // Có thể là File ID hoặc URL đầy đủ
  List<String> _currentMoreImageSourcesForDisplay = []; // List các File ID hoặc URL

  bool _isLoading = false;
  final double _maxFormWidth = 600.0; // Chiều rộng tối đa cho form

  @override
  void initState() {
    super.initState();
    _productProvider = Provider.of<AdminProductProvider>(context, listen: false);
    if (widget.productToEdit != null) {
      _isEditing = true;
      _loadProductData(widget.productToEdit!);
    } else {
      _appProductIdController.text = "SP${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}";
      _isNew = true;
      _isPromotionalProduct = false;
      _discountPercentageController.text = "0";
    }
    if (_productProvider.categories.isEmpty && !_productProvider.isLoadingCategories) {
      _productProvider.fetchCategories();
    }
  }

  void _loadProductData(AppwriteProduct product) {
    _appProductIdController.text = product.appProductId;
    _nameController.text = product.name;
    _priceController.text = product.price.toStringAsFixed(0);
    _inventoryController.text = product.inventory.toString();
    _shortDescriptionController.text = product.shortDescription ?? '';
    _detailedDescriptionController.text = product.detailedDescription;
    _brandController.text = product.brand ?? '';
    _selectedCategoryId = product.categoryId;
    _isPromotionalProduct = product.isPromotional;
    _discountPercentageController.text = product.discountPercentage.toStringAsFixed(0);
    _discountTagController.text = product.discountTag ?? '';
    _isNew = product.isNew;
    _isBestSeller = product.isBestSeller;
    _variantsController.text = product.variants.join(', ');
    _productGroupIdController.text = product.productGroupId ?? '';

    _currentMainImageSourceForDisplay = product.imageUrl; // Đây có thể là File ID hoặc URL
    _currentMoreImageSourcesForDisplay = List.from(product.moreImageUrls); // List File ID hoặc URL
  }

  @override
  void dispose() {
    _appProductIdController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _inventoryController.dispose();
    _shortDescriptionController.dispose();
    _detailedDescriptionController.dispose();
    _brandController.dispose();
    _discountPercentageController.dispose();
    _discountTagController.dispose();
    _variantsController.dispose();
    _productGroupIdController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isMainImage) async {
    final ImagePicker picker = ImagePicker();
    if (isMainImage) {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1024, maxHeight: 1024);
      if (image != null) {
        setState(() {
          _pickedMainImageFile = image;
          _currentMainImageSourceForDisplay = null;
        });
      }
    } else {
      final currentTotalMoreImages = _currentMoreImageSourcesForDisplay.length + _pickedMoreImageFiles.length;
      if (currentTotalMoreImages >= 5) {
        if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Bạn chỉ có thể thêm tối đa 5 ảnh phụ.'), backgroundColor: Colors.orange)
          );
        }
        return;
      }
      final List<XFile> images = await picker.pickMultiImage(imageQuality: 70, maxWidth: 1024, maxHeight: 1024);
      if (images.isNotEmpty) {
        setState(() {
          int canAdd = 5 - currentTotalMoreImages;
          _pickedMoreImageFiles.addAll(images.take(canAdd));
          if (images.length > canAdd && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Đã đạt giới hạn 5 ảnh phụ. Chỉ ${images.take(canAdd).length} ảnh được thêm.'), backgroundColor: Colors.orange)
            );
          }
        });
      }
    }
  }

  void _removeMoreImage(dynamic imageSource) {
    setState(() {
      if (imageSource is XFile) {
        _pickedMoreImageFiles.remove(imageSource);
      } else if (imageSource is String) {
        _currentMoreImageSourcesForDisplay.remove(imageSource);
      }
    });
  }

  Future<void> _saveProduct() async {
    final currentContext = context;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      if (!currentContext.mounted) return;
      ScaffoldMessenger.of(currentContext).showSnackBar(
          const SnackBar(content: Text('Vui lòng chọn danh mục cho sản phẩm.'), backgroundColor: Colors.orangeAccent)
      );
      return;
    }

    setState(() { _isLoading = true; });

    String? finalMainImageSource = _currentMainImageSourceForDisplay; // Giữ lại URL/FileID cũ

    // 1. Upload ảnh chính mới (nếu có) và lấy File ID
    if (_pickedMainImageFile != null) {
      final uploadedFileId = await _productProvider.uploadProductImage(_pickedMainImageFile!);
      if (uploadedFileId == null) {
        setState(() { _isLoading = false; });
        if (!currentContext.mounted) return;
        ScaffoldMessenger.of(currentContext).showSnackBar(
            const SnackBar(content: Text('Lỗi tải ảnh chính lên. Vui lòng thử lại.'), backgroundColor: Colors.red)
        );
        return;
      }
      // Nếu đang sửa và ảnh cũ là File ID (không phải URL), thì xóa ảnh cũ khỏi Storage
      if (_isEditing &&
          _currentMainImageSourceForDisplay != null &&
          _currentMainImageSourceForDisplay!.isNotEmpty &&
          !(_currentMainImageSourceForDisplay!.startsWith('http://') || _currentMainImageSourceForDisplay!.startsWith('https://'))) {
        await _productProvider.deleteProductImage(_currentMainImageSourceForDisplay!);
      }
      finalMainImageSource = uploadedFileId; // Lưu File ID mới
    }

    // 2. Xử lý ảnh phụ
    List<String> finalMoreImageSources = List.from(_currentMoreImageSourcesForDisplay);
    List<String> newUploadedFileIds = [];

    for (XFile xfile in _pickedMoreImageFiles) {
      final uploadedFileId = await _productProvider.uploadProductImage(xfile);
      if (uploadedFileId != null) {
        newUploadedFileIds.add(uploadedFileId);
      } else {
        developer.log("Lỗi tải 1 ảnh phụ, bỏ qua ảnh này: ${xfile.name}", name: "AddEditProduct");
      }
    }
    finalMoreImageSources.addAll(newUploadedFileIds);
    finalMoreImageSources = finalMoreImageSources.toSet().toList();

    // Xóa các ảnh phụ cũ (nếu là File ID) đã bị người dùng loại bỏ
    if (_isEditing && widget.productToEdit != null) {
      List<String> initialMoreSources = widget.productToEdit!.moreImageUrls;
      for(String oldSource in initialMoreSources) {
        if (!finalMoreImageSources.contains(oldSource) && !(oldSource.startsWith('http://') || oldSource.startsWith('https://'))) {
          // Chỉ xóa nếu oldSource là File ID và không còn trong danh sách cuối cùng
          await _productProvider.deleteProductImage(oldSource);
        }
      }
    }

    final double discountPercent = _isPromotionalProduct ? (double.tryParse(_discountPercentageController.text.trim()) ?? 0.0) : 0.0;
    final List<String> variantsList = _variantsController.text.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty).toList();

    final productData = {
      'app_productId': _appProductIdController.text.trim(),
      'name': _nameController.text.trim(),
      'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
      'inventory': int.tryParse(_inventoryController.text.trim()) ?? 0,
      'shortDescription': _shortDescriptionController.text.trim().isNotEmpty ? _shortDescriptionController.text.trim() : null,
      'detailedDescription': _detailedDescriptionController.text.trim(),
      'brand': _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : null,
      'categoryId': _selectedCategoryId!,
      'discountPercentage': discountPercent.clamp(0, 50).toDouble(),
      'discountTag': (discountPercent > 0 && _discountTagController.text.trim().isNotEmpty) ? _discountTagController.text.trim() : null,
      'isNew': _isNew,
      'isBestSeller': _isBestSeller,
      'imageUrl': finalMainImageSource, // Có thể là File ID hoặc URL đầy đủ
      'moreImageUrls': finalMoreImageSources, // List các File ID hoặc URL
      'rating': widget.productToEdit?.rating ?? 0.0,
      'variants': variantsList,
      'productGroupId': _productGroupIdController.text.trim().isNotEmpty ? _productGroupIdController.text.trim() : null,
      // 'isPromotional' sẽ được service tự động set
    };

    bool success;
    if (_isEditing) {
      success = await _productProvider.updateProduct(widget.productToEdit!.id, productData);
    } else {
      success = await _productProvider.addProduct(productData);
    }

    if (!currentContext.mounted) return;
    setState(() { _isLoading = false; });

    ScaffoldMessenger.of(currentContext).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Sản phẩm đã được ${ _isEditing ? "cập nhật" : "thêm"} thành công!'
            : 'Lỗi: ${_productProvider.productError ?? "Không thể lưu sản phẩm"}'),
        backgroundColor: success ? Colors.green : Theme.of(currentContext).colorScheme.error,
      ),
    );
    if (success) {
      Navigator.of(currentContext).pop(true);
    }
  }

  Widget _buildImagePreview(String? imageSourceOrFileId, {bool isMain = false}) {
    final theme = Theme.of(context);
    Widget imageWidget = Center(child: Icon(isMain ? Icons.add_a_photo_outlined : Icons.add_photo_alternate_outlined, color: Colors.grey[600], size: isMain ? 40 : 30));

    if (imageSourceOrFileId != null && imageSourceOrFileId.isNotEmpty) {
      bool isFullUrl = imageSourceOrFileId.startsWith('http://') || imageSourceOrFileId.startsWith('https://');
      String displayUrl = isFullUrl ? imageSourceOrFileId : _productProvider.getProductImageViewUrl(imageSourceOrFileId);

      imageWidget = Image.network(
        displayUrl,
        fit: BoxFit.cover,
        loadingBuilder: (ctx, child, progress) => progress == null ? child : const Center(child: SizedBox(width:20, height:20,child:CircularProgressIndicator(strokeWidth: 2))),
        errorBuilder: (c, e, s) => Center(child: Tooltip(message: e.toString(), child: Icon(Icons.broken_image, color: Colors.grey[700], size: isMain ? 35: 25))),
      );
    }

    return Container(
      width: isMain ? 100 : 80,
      height: isMain ? 100 : 80,
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(8),
        color: theme.cardTheme.color?.withOpacity(0.5) ?? theme.colorScheme.surfaceVariant.withOpacity(0.3),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: imageWidget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa Sản Phẩm' : 'Thêm Sản Phẩm Mới', style: theme.appBarTheme.titleTextStyle),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            onPressed: _isLoading ? null : _saveProduct,
            tooltip: 'Lưu Sản Phẩm',
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center( // Center Form
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxFormWidth), // Giới hạn chiều rộng Form
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextFormField(
                    controller: _appProductIdController,
                    decoration: const InputDecoration(labelText: 'Mã Sản Phẩm (App ID) *', helperText: "Ví dụ: SP001, LAP002. Tự sinh nếu trống khi thêm mới."),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Mã sản phẩm không được trống' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Tên Sản Phẩm *'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Tên sản phẩm không được trống' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(labelText: 'Giá (VNĐ) *', prefixIcon: Icon(Icons.attach_money)),
                          keyboardType: const TextInputType.numberWithOptions(decimal: false),
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Giá không được trống';
                            if (double.tryParse(value.trim()) == null) return 'Giá không hợp lệ';
                            if (double.parse(value.trim()) < 0) return 'Giá không thể âm';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _inventoryController,
                          decoration: const InputDecoration(labelText: 'Tồn Kho *', prefixIcon: Icon(Icons.inventory_2_outlined)),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Số lượng tồn kho không được trống';
                            if (int.tryParse(value.trim()) == null) return 'Số lượng không hợp lệ';
                            if (int.parse(value.trim()) < 0) return 'Số lượng không thể âm';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Consumer<AdminProductProvider>(
                      builder: (context, catProvider, _) {
                        if (catProvider.isLoadingCategories && catProvider.categories.isEmpty) {
                          return const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                        }
                        if (catProvider.categoryError != null && catProvider.categories.isEmpty) {
                          return Text("Lỗi tải danh mục: ${catProvider.categoryError}");
                        }
                        if (catProvider.categories.isEmpty) {
                          return const Text("Chưa có danh mục nào. Vui lòng thêm danh mục trước.");
                        }
                        return DropdownButtonFormField<String>(
                          value: _selectedCategoryId,
                          decoration: const InputDecoration(labelText: 'Danh Mục *', border: OutlineInputBorder()),
                          hint: const Text('Chọn danh mục'),
                          items: catProvider.categories.map((AppwriteCategory category) {
                            return DropdownMenuItem<String>(
                              value: category.categoryId,
                              child: Text(category.name, style: const TextStyle(fontSize: 14)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedCategoryId = value;
                            });
                          },
                          validator: (value) => (value == null || value.isEmpty) ? 'Vui lòng chọn danh mục' : null,
                        );
                      }
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _brandController,
                    decoration: const InputDecoration(labelText: 'Thương Hiệu (tùy chọn)'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _productGroupIdController,
                    decoration: const InputDecoration(labelText: 'Mã Nhóm Sản Phẩm (Product Group ID - tùy chọn)', helperText: "Dùng để nhóm các biến thể. Ví dụ: 'iphone_15_pro'"),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _variantsController,
                    decoration: const InputDecoration(labelText: 'Các Biến Thể (tùy chọn)', helperText: "Nhập các biến thể, cách nhau bởi dấu phẩy. Ví dụ: Đỏ, Xanh, Vàng Lớn"),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _shortDescriptionController,
                    decoration: const InputDecoration(labelText: 'Mô Tả Ngắn (tùy chọn)'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _detailedDescriptionController,
                    decoration: const InputDecoration(labelText: 'Mô Tả Chi Tiết *', alignLabelWithHint: true),
                    maxLines: 5,
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Mô tả chi tiết không được trống' : null,
                  ),
                  const SizedBox(height: 20),
                  Text("Ảnh Chính Sản Phẩm:", style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _pickedMainImageFile != null
                          ? _buildImagePreview(_pickedMainImageFile!.path, isMain: true) // XFile.path là URL trên web
                          : _buildImagePreview(_currentMainImageSourceForDisplay, isMain: true),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.image_search, size: 18),
                        label: Text(_pickedMainImageFile != null || (_currentMainImageSourceForDisplay != null && _currentMainImageSourceForDisplay!.isNotEmpty) ? 'Thay Ảnh' : 'Chọn Ảnh Chính'),
                        onPressed: () => _pickImage(true),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  Text("Ảnh Phụ (tối đa 5):", style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10.0,
                    runSpacing: 10.0,
                    children: [
                      ..._currentMoreImageSourcesForDisplay.map((source) => Stack(
                        alignment: Alignment.topRight,
                        children: [
                          _buildImagePreview(source),
                          InkWell(onTap: () => _removeMoreImage(source), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 14))),
                        ],
                      )),
                      ..._pickedMoreImageFiles.map((xfile) => Stack(
                        alignment: Alignment.topRight,
                        children: [
                          _buildImagePreview(xfile.path), // XFile.path là URL trên web
                          InkWell(onTap: () => _removeMoreImage(xfile), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 14))),
                        ],
                      )),
                      if ((_currentMoreImageSourcesForDisplay.length + _pickedMoreImageFiles.length) < 5)
                        InkWell(
                          onTap: () => _pickImage(false),
                          child: Container(
                            width: 80, height: 80,
                            decoration: BoxDecoration(
                                border: Border.all(color: theme.dividerColor.withOpacity(0.5), style: BorderStyle.solid, width: 1),
                                borderRadius: BorderRadius.circular(4),
                                color: theme.cardColor.withOpacity(0.3)
                            ),
                            child: Icon(Icons.add_photo_alternate_outlined, color: theme.iconTheme.color?.withOpacity(0.6), size: 30),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  Text("Cài đặt hiển thị:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  SwitchListTile(
                    title: const Text('Sản phẩm mới (Is New)'),
                    value: _isNew,
                    onChanged: (bool value) => setState(() => _isNew = value),
                    dense: true, contentPadding: EdgeInsets.zero,
                    activeColor: theme.colorScheme.primary,
                  ),
                  SwitchListTile(
                    title: const Text('Sản phẩm bán chạy (Is Best Seller)'),
                    value: _isBestSeller,
                    onChanged: (bool value) => setState(() => _isBestSeller = value),
                    dense: true, contentPadding: EdgeInsets.zero,
                    activeColor: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text("Khuyến Mãi:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  SwitchListTile(
                    title: const Text('Sản phẩm khuyến mãi'),
                    subtitle: const Text('Bật để cấu hình % giảm giá (tối đa 50%)'),
                    value: _isPromotionalProduct,
                    onChanged: (bool value) {
                      setState(() {
                        _isPromotionalProduct = value;
                        if (!_isPromotionalProduct) {
                          _discountPercentageController.text = '0';
                          _discountTagController.clear();
                        } else {
                          // Nếu bật KM và % đang là 0, có thể gợi ý nhập
                          if (_discountPercentageController.text == '0' || _discountPercentageController.text.isEmpty) {
                            // _discountPercentageController.text = ''; // Hoặc để trống cho user nhập
                          }
                        }
                      });
                    },
                    dense: true, contentPadding: EdgeInsets.zero,
                    activeColor: theme.colorScheme.primary,
                  ),
                  if (_isPromotionalProduct) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: TextFormField(
                        controller: _discountPercentageController,
                        decoration: const InputDecoration(
                            labelText: 'Phần Trăm Giảm Giá (%) *',
                            hintText: '0 - 50',
                            prefixIcon: Icon(Icons.percent_outlined, size: 20)
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: false),
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (value) {
                          if (!_isPromotionalProduct) return null;
                          if (value == null || value.trim().isEmpty) return 'Nhập % giảm giá';
                          final p = double.tryParse(value.trim());
                          if (p == null) return 'Phần trăm không hợp lệ';
                          if (p <= 0 || p > 50) return 'Giảm giá từ trên 0% đến 50%';
                          return null;
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: TextFormField(
                        controller: _discountTagController,
                        decoration: const InputDecoration(
                          labelText: 'Nhãn Giảm Giá (hiển thị ngoài danh sách SP)',
                          hintText: 'Ví dụ: Giảm 20%, Deal Hot (Tối đa 15 ký tự)',
                        ),
                        maxLength: 15, // Giới hạn ký tự cho tag
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                  Center(
                    child: ElevatedButton.icon(
                      icon: _isLoading ? const SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_alt_outlined),
                      label: Text(_isEditing ? 'Lưu Thay Đổi' : 'Thêm Sản Phẩm'),
                      onPressed: _isLoading ? null : _saveProduct,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}