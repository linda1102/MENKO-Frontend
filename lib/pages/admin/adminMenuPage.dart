import 'package:flutter/material.dart';
import '../../config/app_colors.dart';

class AdminMenuPage extends StatefulWidget {
  const AdminMenuPage({super.key});

  @override
  State<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends State<AdminMenuPage> {
  final TextEditingController _searchController = TextEditingController();

  final Color backgroundColor = const Color(0xFFF8F9FB);
  final Color cardBorderColor = const Color(0xFFF0E9EA);
  final Color softMaroon = const Color(0xFFF9E7EB);

  String _selectedCategory = 'All Menu';

  final List<String> _categories = [
    'All Menu',
    'Ramen',
    'Topping',
    'Side Dish',
    'Drinks',
  ];

  final List<Map<String, dynamic>> _menus = [
    {
      'name': 'Tori Paitan Ramen',
      'category': 'Ramen',
      'price': 28000,
      'stock': 20,
      'available': true,
    },
    {
      'name': 'Shoyu Ramen',
      'category': 'Ramen',
      'price': 25000,
      'stock': 15,
      'available': true,
    },
    {
      'name': 'Miso Ramen',
      'category': 'Ramen',
      'price': 27000,
      'stock': 0,
      'available': false,
    },
    {
      'name': 'Tantanmen Ramen',
      'category': 'Ramen',
      'price': 30000,
      'stock': 12,
      'available': true,
    },
    {
      'name': 'Ajitama Egg',
      'category': 'Topping',
      'price': 5000,
      'stock': 30,
      'available': true,
    },
    {
      'name': 'Gyoza',
      'category': 'Side Dish',
      'price': 15000,
      'stock': 10,
      'available': true,
    },
    {
      'name': 'Ocha',
      'category': 'Drinks',
      'price': 5000,
      'stock': 25,
      'available': true,
    },
  ];

  List<Map<String, dynamic>> get _filteredMenus {
    return _menus.where((menu) {
      final matchesCategory = _selectedCategory == 'All Menu' ||
          menu['category'] == _selectedCategory;

      final matchesSearch = menu['name']
          .toString()
          .toLowerCase()
          .contains(_searchController.text.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  String _formatPrice(int price) {
    return 'Rp${price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  void _showMenuForm({Map<String, dynamic>? menu, int? index}) {
    final nameController = TextEditingController(
      text: menu?['name'] ?? '',
    );

    final priceController = TextEditingController(
      text: menu != null ? menu['price'].toString() : '',
    );

    final stockController = TextEditingController(
      text: menu != null ? menu['stock'].toString() : '',
    );

    String category = menu?['category'] ?? 'Ramen';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                menu == null ? 'Add New Menu' : 'Edit Menu',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF302826),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _formField(nameController, 'Menu Name'),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: category,
                      decoration: _inputDecoration('Category'),
                      items: _categories
                          .where((item) => item != 'All Menu')
                          .map((item) {
                        return DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            category = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    _formField(
                      priceController,
                      'Price',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 14),
                    _formField(
                      stockController,
                      'Stock',
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  onPressed: () {
                    if (nameController.text.isEmpty ||
                        priceController.text.isEmpty ||
                        stockController.text.isEmpty) {
                      return;
                    }

                    final newMenu = {
                      'name': nameController.text,
                      'category': category,
                      'price': int.tryParse(priceController.text) ?? 0,
                      'stock': int.tryParse(stockController.text) ?? 0,
                      'available':
                          (int.tryParse(stockController.text) ?? 0) > 0,
                    };

                    setState(() {
                      if (index != null) {
                        _menus[index] = newMenu;
                      } else {
                        _menus.add(newMenu);
                      }
                    });

                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: AppColors.textSecondary,
      ),
      filled: true,
      fillColor: backgroundColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _formField(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration(label),
    );
  }

  void _deleteMenu(int index) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Delete Menu'),
          content: const Text(
            'Are you sure you want to delete this menu?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _menus.removeAt(index);
                });

                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _categoryFilter() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;

          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            showCheckmark: false,
            selectedColor: AppColors.primary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF302826),
              fontSize: 12,
              fontWeight: isSelected
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
            side: BorderSide(
              color: isSelected
                  ? AppColors.primary
                  : cardBorderColor,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            onSelected: (_) {
              setState(() {
                _selectedCategory = category;
              });
            },
          );
        },
      ),
    );
  }

  Widget _menuCard(Map<String, dynamic> menu) {
    final index = _menus.indexOf(menu);
    final isAvailable = menu['available'] as bool;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cardBorderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              color: softMaroon,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.restaurant,
              color: AppColors.primary.withValues(alpha: 0.65),
              size: 30,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu['name'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF302826),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  menu['category'],
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatPrice(menu['price']),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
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
                        color: isAvailable
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isAvailable
                          ? 'Stock: ${menu['stock']}'
                          : 'Out of stock',
                      style: TextStyle(
                        fontSize: 11,
                        color: isAvailable
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert,
              color: Colors.grey,
            ),
            onSelected: (value) {
              if (value == 'edit') {
                _showMenuForm(
                  menu: menu,
                  index: index,
                );
              } else if (value == 'delete') {
                _deleteMenu(index);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Edit'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.red,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Delete',
                      style: TextStyle(color: Colors.red),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredMenus = _filteredMenus;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Menu Management',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF302826),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Manage your restaurant menu',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showMenuForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
                decoration: InputDecoration(
                  hintText: 'Search menu...',
                  hintStyle: const TextStyle(fontSize: 13),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: cardBorderColor,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: cardBorderColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.only(left: 20),
              child: _categoryFilter(),
            ),

            const SizedBox(height: 18),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text(
                    'Menu List',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF302826),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filteredMenus.length} items',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: filteredMenus.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 45,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          const Text('Menu not found'),
                        ],
                      ),
                    )
                  : ListView.builder(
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
          ],
        ),
      ),
    );
  }
}