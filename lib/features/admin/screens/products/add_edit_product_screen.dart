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

  String? _currentMainImageSourceForDisplay; // Could be File ID or full URL
  List<String> _currentMoreImageSourcesForDisplay = []; // List of File IDs or URLs

  bool _isLoading = false;
  final double _maxFormWidth = 600.0; // Maximum width for the form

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

    _currentMainImageSourceForDisplay = product.imageUrl; // Could be File ID or URL
    _currentMoreImageSourcesForDisplay = List.from(product.moreImageUrls); // List of File IDs or URLs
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
              const SnackBar(content: Text('You can only add up to 5 additional images.'), backgroundColor: Colors.orange)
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
                SnackBar(content: Text('Reached the limit of 5 additional images. Only ${images.take(canAdd).length} images were added.'), backgroundColor: Colors.orange)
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
          const SnackBar(content: Text('Please select a category for the product.'), backgroundColor: Colors.orangeAccent)
      );
      return;
    }

    setState(() { _isLoading = true; });

    String? finalMainImageSource = _currentMainImageSourceForDisplay; // Keep the old URL/FileID

    // 1. Upload new main image (if any) and get File ID
    if (_pickedMainImageFile != null) {
      final uploadedFileId = await _productProvider.uploadProductImage(_pickedMainImageFile!);
      if (uploadedFileId == null) {
        setState(() { _isLoading = false; });
        if (!currentContext.mounted) return;
        ScaffoldMessenger.of(currentContext).showSnackBar(
            const SnackBar(content: Text('Error uploading main image. Please try again.'), backgroundColor: Colors.red)
        );
        return;
      }
      // If editing and the old image is a File ID (not a URL), delete the old image from Storage
      if (_isEditing &&
          _currentMainImageSourceForDisplay != null &&
          _currentMainImageSourceForDisplay!.isNotEmpty &&
          !(_currentMainImageSourceForDisplay!.startsWith('http://') || _currentMainImageSourceForDisplay!.startsWith('https://'))) {
        await _productProvider.deleteProductImage(_currentMainImageSourceForDisplay!);
      }
      finalMainImageSource = uploadedFileId; // Save the new File ID
    }

    // 2. Handle additional images
    List<String> finalMoreImageSources = List.from(_currentMoreImageSourcesForDisplay);
    List<String> newUploadedFileIds = [];

    for (XFile xfile in _pickedMoreImageFiles) {
      final uploadedFileId = await _productProvider.uploadProductImage(xfile);
      if (uploadedFileId != null) {
        newUploadedFileIds.add(uploadedFileId);
      } else {
        developer.log("Error uploading one additional image, skipping this image: ${xfile.name}", name: "AddEditProduct");
      }
    }
    finalMoreImageSources.addAll(newUploadedFileIds);
    finalMoreImageSources = finalMoreImageSources.toSet().toList();

    // Delete old additional images (if they are File IDs) that were removed by the user
    if (_isEditing && widget.productToEdit != null) {
      List<String> initialMoreSources = widget.productToEdit!.moreImageUrls;
      for(String oldSource in initialMoreSources) {
        if (!finalMoreImageSources.contains(oldSource) && !(oldSource.startsWith('http://') || oldSource.startsWith('https://'))) {
          // Only delete if oldSource is a File ID and is no longer in the final list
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
      'imageUrl': finalMainImageSource, // Could be File ID or full URL
      'moreImageUrls': finalMoreImageSources, // List of File IDs or URLs
      'rating': widget.productToEdit?.rating ?? 0.0,
      'variants': variantsList,
      'productGroupId': _productGroupIdController.text.trim().isNotEmpty ? _productGroupIdController.text.trim() : null,
      // 'isPromotional' will be automatically set by the service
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
            ? 'Product has been ${_isEditing ? "updated" : "added"} successfully!'
            : 'Error: ${_productProvider.productError ?? "Unable to save product"}'),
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
        title: Text(_isEditing ? 'Edit Product' : 'Add New Product', style: theme.appBarTheme.titleTextStyle),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            onPressed: _isLoading ? null : _saveProduct,
            tooltip: 'Save Product',
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center( // Center Form
        child: Container(
          constraints: BoxConstraints(maxWidth: _maxFormWidth), // Limit Form width
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextFormField(
                    controller: _appProductIdController,
                    decoration: const InputDecoration(labelText: 'Product Code (App ID) *', helperText: "Example: SP001, LAP002. Auto-generated if empty when adding new."),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Product code cannot be empty' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Product Name *'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Product name cannot be empty' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(labelText: 'Price (VND) *', prefixIcon: Icon(Icons.attach_money)),
                          keyboardType: const TextInputType.numberWithOptions(decimal: false),
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Price cannot be empty';
                            if (double.tryParse(value.trim()) == null) return 'Invalid price';
                            if (double.parse(value.trim()) < 0) return 'Price cannot be negative';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _inventoryController,
                          decoration: const InputDecoration(labelText: 'Stock *', prefixIcon: Icon(Icons.inventory_2_outlined)),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Stock quantity cannot be empty';
                            if (int.tryParse(value.trim()) == null) return 'Invalid quantity';
                            if (int.parse(value.trim()) < 0) return 'Quantity cannot be negative';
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
                          return Text("Error loading categories: ${catProvider.categoryError}");
                        }
                        if (catProvider.categories.isEmpty) {
                          return const Text("No categories available. Please add categories first.");
                        }
                        return DropdownButtonFormField<String>(
                          value: _selectedCategoryId,
                          decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                          hint: const Text('Select category'),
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
                          validator: (value) => (value == null || value.isEmpty) ? 'Please select a category' : null,
                        );
                      }
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _brandController,
                    decoration: const InputDecoration(labelText: 'Brand (optional)'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _productGroupIdController,
                    decoration: const InputDecoration(labelText: 'Product Group ID (optional)', helperText: "Used to group variants. Example: 'iphone_15_pro'"),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _variantsController,
                    decoration: const InputDecoration(labelText: 'Variants (optional)', helperText: "Enter variants, separated by commas. Example: Red, Blue, Large Yellow"),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _shortDescriptionController,
                    decoration: const InputDecoration(labelText: 'Short Description (optional)'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _detailedDescriptionController,
                    decoration: const InputDecoration(labelText: 'Detailed Description *', alignLabelWithHint: true),
                    maxLines: 5,
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Detailed description cannot be empty' : null,
                  ),
                  const SizedBox(height: 20),
                  Text("Main Product Image:", style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _pickedMainImageFile != null
                          ? _buildImagePreview(_pickedMainImageFile!.path, isMain: true) // XFile.path is URL on web
                          : _buildImagePreview(_currentMainImageSourceForDisplay, isMain: true),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.image_search, size: 18),
                        label: Text(_pickedMainImageFile != null || (_currentMainImageSourceForDisplay != null && _currentMainImageSourceForDisplay!.isNotEmpty) ? 'Change Image' : 'Select Main Image'),
                        onPressed: () => _pickImage(true),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  Text("Additional Images (up to 5):", style: theme.textTheme.titleSmall),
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
                          _buildImagePreview(xfile.path), // XFile.path is URL on web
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
                  Text("Display Settings:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  SwitchListTile(
                    title: const Text('New Product (Is New)'),
                    value: _isNew,
                    onChanged: (bool value) => setState(() => _isNew = value),
                    dense: true, contentPadding: EdgeInsets.zero,
                    activeColor: theme.colorScheme.primary,
                  ),
                  SwitchListTile(
                    title: const Text('Best Seller Product (Is Best Seller)'),
                    value: _isBestSeller,
                    onChanged: (bool value) => setState(() => _isBestSeller = value),
                    dense: true, contentPadding: EdgeInsets.zero,
                    activeColor: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text("Promotion:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  SwitchListTile(
                    title: const Text('Promotional Product'),
                    subtitle: const Text('Enable to configure discount percentage (up to 50%)'),
                    value: _isPromotionalProduct,
                    onChanged: (bool value) {
                      setState(() {
                        _isPromotionalProduct = value;
                        if (!_isPromotionalProduct) {
                          _discountPercentageController.text = '0';
                          _discountTagController.clear();
                        } else {
                          // If promotion is enabled and percentage is 0, may suggest input
                          if (_discountPercentageController.text == '0' || _discountPercentageController.text.isEmpty) {
                            // _discountPercentageController.text = ''; // Or leave blank for user input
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
                            labelText: 'Discount Percentage (%) *',
                            hintText: '0 - 50',
                            prefixIcon: Icon(Icons.percent_outlined, size: 20)
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: false),
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (value) {
                          if (!_isPromotionalProduct) return null;
                          if (value == null || value.trim().isEmpty) return 'Enter discount percentage';
                          final p = double.tryParse(value.trim());
                          if (p == null) return 'Invalid percentage';
                          if (p <= 0 || p > 50) return 'Discount must be greater than 0% and up to 50%';
                          return null;
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: TextFormField(
                        controller: _discountTagController,
                        decoration: const InputDecoration(
                          labelText: 'Discount Tag (displayed on product list)',
                          hintText: 'Example: 20% Off, Hot Deal (Max 15 characters)',
                        ),
                        maxLength: 15, // Limit characters for tag
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                  Center(
                    child: ElevatedButton.icon(
                      icon: _isLoading ? const SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_alt_outlined),
                      label: Text(_isEditing ? 'Save Changes' : 'Add Product'),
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