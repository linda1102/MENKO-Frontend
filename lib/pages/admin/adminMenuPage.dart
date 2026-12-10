
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';

const _ink = Color(0xFF252329);
const _muted = Color(0xFF89868B);
const _line = Color(0xFFEDEBED);
const _surface = Color(0xFFF8F8F9);
const _green = Color(0xFF399B65);
const _red = Color(0xFFD94B55);

class AdminMenuPage extends StatefulWidget {
  const AdminMenuPage({super.key});

  @override
  State<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends State<AdminMenuPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _menus = [];
  List<Map<String, dynamic>> _categories = [];

  int? _selectedCategoryId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.get('/categories'),
        ApiService.get('/products'),
      ]);

      final categoryResponse = results[0];
      final productResponse = results[1];

      final categoryData = categoryResponse is Map
          ? categoryResponse['data']
          : null;

      final productData = productResponse is Map
          ? productResponse['data']
          : null;

      if (categoryData is! List || productData is! List) {
        throw Exception('Invalid product or category data format.');
      }

      final categories = categoryData
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      final menus = productData
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _menus = menus;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = _cleanError(error);
      });
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  List<Map<String, dynamic>> get _filteredMenus {
    final query = _searchController.text.trim().toLowerCase();

    return _menus.where((menu) {
      final categoryId = _toInt(menu['categoryId']);
      final matchesCategory =
          _selectedCategoryId == null ||
          categoryId == _selectedCategoryId;

      final matchesSearch = (menu['name'] ?? '')
          .toString()
          .toLowerCase()
          .contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  String _getCategoryName(dynamic categoryId) {
    final id = _toInt(categoryId);

    final category = _categories.firstWhere(
      (item) => _toInt(item['id']) == id,
      orElse: () => {'name': 'Unknown Category'},
    );

    return category['name'].toString();
  }

  String _formatPrice(dynamic price) {
    final value = _toInt(price).toString();

    final formatted = value.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp $formatted';
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: isError ? _red : _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint, {
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        fontSize: 12,
        color: Colors.grey.shade500,
      ),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: AppColors.primary, width: 1.3),
      ),
    );
  }

  Widget _formLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
    );
  }

  Widget _imagePlaceholder({double iconSize = 34}) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.07),
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_rounded,
        color: AppColors.primary,
        size: iconSize,
      ),
    );
  }

  Widget _imagePreview({
    File? selectedImage,
    String? imageUrl,
    double? width,
    double? height,
    double iconSize = 34,
  }) {
    if (selectedImage != null) {
      return Image.file(
        selectedImage,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imagePlaceholder(
          iconSize: iconSize,
        ),
      );
    }

    if (imageUrl != null && imageUrl.trim().isNotEmpty) {
      return Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imagePlaceholder(
          iconSize: iconSize,
        ),
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: _imagePlaceholder(iconSize: iconSize),
    );
  }

  void _showMenuForm({Map<String, dynamic>? menu}) {
    if (_categories.isEmpty) {
      _showMessage(
        'No categories available. Please add a category first.',
        isError: true,
      );
      return;
    }

    final nameController = TextEditingController(
      text: menu?['name']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: menu?['description']?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: menu?['price']?.toString() ?? '',
    );

    final stockController = TextEditingController(
      text: menu?['stock']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();
    final picker = ImagePicker();

    int? categoryId = menu == null
        ? _toInt(_categories.first['id'])
        : _toInt(menu['categoryId']);

    bool isAvailable = menu?['isAvailable'] == null
        ? true
        : menu!['isAvailable'] == true;

    bool isSaving = false;
    File? selectedImage;
    String? imageUrl = menu?['imageUrl']?.toString();

    Future<void> pickImage(StateSetter setDialogState) async {
      try {
        final pickedFile = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
          maxWidth: 1200,
        );

        if (pickedFile == null) return;

        setDialogState(() {
          selectedImage = File(pickedFile.path);
        });
      } catch (error) {
        _showMessage(
          'Unable to select image: ${_cleanError(error)}',
          isError: true,
        );
      }
    }

    showDialog(
      context: context,
      barrierDismissible: !isSaving,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> saveProduct() async {
              if (isSaving) return;

              if (!(formKey.currentState?.validate() ?? false)) {
                return;
              }

              if (categoryId == null ||
                  !_categories.any(
                    (item) => _toInt(item['id']) == categoryId,
                  )) {
                _showMessage('Please select a valid category.', isError: true);
                return;
              }

              setDialogState(() => isSaving = true);

              try {
                // Upload a new image first, if selected.
                if (selectedImage != null) {
                  final uploadResponse = await ApiService.uploadImage(
                    '/products/upload-image',
                    selectedImage!,
                  );

                  final uploadData = uploadResponse is Map
                      ? uploadResponse['data']
                      : null;

                  final uploadedUrl = uploadData is Map
                      ? uploadData['imageUrl']?.toString()
                      : null;

                  if (uploadedUrl == null || uploadedUrl.trim().isEmpty) {
                    throw Exception(
                      'Image upload did not return a valid image URL.',
                    );
                  }

                  imageUrl = uploadedUrl;
                }

                final requestData = <String, dynamic>{
                  'name': nameController.text.trim(),
                  'description': descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                  'categoryId': categoryId,
                  'price': int.parse(priceController.text.trim()),
                  'stock': int.parse(stockController.text.trim()),
                  'isAvailable': isAvailable,
                  'imageUrl': imageUrl,
                };

                if (menu == null) {
                  await ApiService.post('/products', requestData);
                } else {
                  await ApiService.put(
                    '/products/${menu['id']}',
                    requestData,
                  );
                }

                if (!mounted || !dialogContext.mounted) return;

                Navigator.pop(dialogContext);

                _showMessage(
                  menu == null
                      ? 'Product added successfully.'
                      : 'Product updated successfully.',
                );

                await _loadData();
              } catch (error) {
                setDialogState(() => isSaving = false);

                _showMessage(
                  _cleanError(error),
                  isError: true,
                );
              }
            }

            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 22,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(21),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    menu == null
                                        ? 'Add New Product'
                                        : 'Edit Product',
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: _ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Enter the product information below.',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: isSaving
                                  ? null
                                  : () => Navigator.pop(dialogContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        _formLabel('Product Image'),
                        const SizedBox(height: 8),

                        GestureDetector(
                          onTap: isSaving
                              ? null
                              : () => pickImage(setDialogState),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              width: double.infinity,
                              height: 165,
                              color: _surface,
                              child: _imagePreview(
                                selectedImage: selectedImage,
                                imageUrl: imageUrl,
                                width: double.infinity,
                                height: 165,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 9),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () => pickImage(setDialogState),
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: Text(
                              selectedImage == null
                                  ? 'Choose Image'
                                  : 'Change Image',
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 19),

                        _formLabel('Product Name'),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputDecoration(
                            'Enter product name',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Product name is required.';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        _formLabel('Description'),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: _inputDecoration(
                            'Enter product description',
                          ),
                        ),

                        const SizedBox(height: 15),

                        _formLabel('Category'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<int>(
                          value: categoryId,
                          isExpanded: true,
                          decoration: _inputDecoration('Select category'),
                          items: _categories.map((category) {
                            return DropdownMenuItem<int>(
                              value: _toInt(category['id']),
                              child: Text(
                                category['name'].toString(),
                                style: GoogleFonts.poppins(fontSize: 12),
                              ),
                            );
                          }).toList(),
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    categoryId = value;
                                  });
                                },
                          validator: (value) {
                            if (value == null) {
                              return 'Please select a category.';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _formLabel('Price (IDR)'),
                                  const SizedBox(height: 7),
                                  TextFormField(
                                    controller: priceController,
                                    keyboardType: TextInputType.number,
                                    decoration: _inputDecoration('Example: 28000'),
                                    validator: (value) {
                                      final price = int.tryParse(
                                        value?.trim() ?? '',
                                      );
                                      if (price == null || price <= 0) {
                                        return 'Enter a valid price.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _formLabel('Stock'),
                                  const SizedBox(height: 7),
                                  TextFormField(
                                    controller: stockController,
                                    keyboardType: TextInputType.number,
                                    decoration: _inputDecoration('Example: 20'),
                                    validator: (value) {
                                      final stock = int.tryParse(
                                        value?.trim() ?? '',
                                      );
                                      if (stock == null || stock < 0) {
                                        return 'Enter valid stock.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _line),
                          ),
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Product Availability',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _ink,
                              ),
                            ),
                            subtitle: Text(
                              isAvailable
                                  ? 'Available for customer orders'
                                  : 'Not available for customer orders',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: _muted,
                              ),
                            ),
                            value: isAvailable,
                            activeColor: AppColors.primary,
                            onChanged: isSaving
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      isAvailable = value;
                                    });
                                  },
                          ),
                        ),

                        const SizedBox(height: 21),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSaving
                                    ? null
                                    : () => Navigator.pop(dialogContext),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _ink,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  side: BorderSide(color: _line),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'Cancel',
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isSaving ? null : saveProduct,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        menu == null
                                            ? 'Save Product'
                                            : 'Save Changes',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      nameController.dispose();
      descriptionController.dispose();
      priceController.dispose();
      stockController.dispose();
    });
  }

  void _deleteMenu(Map<String, dynamic> menu) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isDeleting = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
              title: Text(
                'Delete Product?',
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              content: Text(
                'Are you sure you want to delete ${menu['name']}?',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: _muted,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.poppins(color: _muted),
                  ),
                ),
                ElevatedButton(
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);

                          try {
                            await ApiService.delete(
                              '/products/${menu['id']}',
                            );

                            if (!mounted || !dialogContext.mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage('Product deleted successfully.');
                            await _loadData();
                          } catch (error) {
                            setDialogState(() => isDeleting = false);

                            _showMessage(
                              _cleanError(error),
                              isError: true,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: isDeleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Delete',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _categoryFilter() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : _categories[index - 1];

          final categoryId = category == null
              ? null
              : _toInt(category['id']);

          final categoryName = isAll
              ? 'All'
              : category!['name'].toString();

          final isSelected = _selectedCategoryId == categoryId;

          return ChoiceChip(
            label: Text(categoryName),
            selected: isSelected,
            showCheckmark: false,
            selectedColor: AppColors.primary,
            backgroundColor: Colors.white,
            labelStyle: GoogleFonts.poppins(
              color: isSelected ? Colors.white : _ink,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: isSelected ? AppColors.primary : _line,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategoryId = categoryId;
              });
            },
          );
        },
      ),
    );
  }

  Widget _menuCard(Map<String, dynamic> menu) {
    final stock = _toInt(menu['stock']);
    final price = _toInt(menu['price']);
    final categoryId = _toInt(menu['categoryId']);

    final isAvailable = menu['isAvailable'] == true;
    final hasStock = stock > 0;
    final canOrder = isAvailable && hasStock;

    final imageUrl = menu['imageUrl']?.toString();

    final status = !isAvailable
        ? 'Unavailable'
        : !hasStock
            ? 'Out of Stock'
            : 'Stock: $stock';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.018),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 82,
              height: 82,
              child: _imagePreview(
                imageUrl: imageUrl,
                width: 82,
                height: 82,
                iconSize: 27,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu['name']?.toString() ?? 'Unnamed Product',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getCategoryName(categoryId),
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatPrice(price),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: canOrder ? _green : _red,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        status,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: canOrder ? _green : _red,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: _muted,
              size: 21,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (value) {
              if (value == 'edit') {
                _showMenuForm(menu: menu);
              } else if (value == 'delete') {
                _deleteMenu(menu);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    const Icon(Icons.edit_outlined, size: 18),
                    const SizedBox(width: 9),
                    Text(
                      'Edit Product',
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: _red,
                    ),
                    const SizedBox(width: 9),
                    Text(
                      'Delete Product',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: _red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 45,
              color: _muted,
            ),
            const SizedBox(height: 12),
            Text(
              'Unable to Load Products',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _ink,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              _errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: _muted,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                'Try Again',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 45,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            'No Products Found',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try another search or category.',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredMenus = _filteredMenus;

    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 17),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage Menu',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage your products and inventory.',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _showMenuForm(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'Add Product',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.poppins(fontSize: 12),
                decoration: _inputDecoration(
                  'Search products...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                ).copyWith(
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.only(left: 20),
              child: _categoryFilter(),
            ),

            const SizedBox(height: 19),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'Product List',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filteredMenus.length} products',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _errorMessage != null
                      ? _errorState()
                      : filteredMenus.isEmpty
                          ? _emptyState()
                          : RefreshIndicator(
                              onRefresh: _loadData,
                              color: AppColors.primary,
                              child: ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  20,
                                ),
                                itemCount: filteredMenus.length,
                                itemBuilder: (context, index) {
                                  return _menuCard(filteredMenus[index]);
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
