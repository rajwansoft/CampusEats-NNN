import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ==========================
// MENU ITEM MODEL
// ==========================
class MenuItem {
  String id;
  String name;
  String price;
  String subtitle;
  String description;
  String category;
  String foodType;
  bool available;
  String image;
  String vegColor;

  MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.subtitle,
    required this.description,
    required this.category,
    required this.foodType,
    required this.available,
    required this.image,
    required this.vegColor,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'subtitle': subtitle,
      'description': description,
      'category': category,
      'foodType': foodType,
      'available': available,
      'image': image,
      'vegColor': vegColor,
    };
  }

  factory MenuItem.fromMap(String id, Map<String, dynamic>? map) {
    if (map == null) {
      return MenuItem(
        id: id,
        name: '',
        price: '',
        subtitle: '',
        description: '',
        category: '',
        foodType: '',
        available: true,
        image: '',
        vegColor: 'red',
      );
    }
    return MenuItem(
      id: id,
      name: map['name']?.toString() ?? '',
      price: map['price']?.toString() ?? '',
      subtitle: map['subtitle']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      foodType: map['foodType']?.toString() ?? '',
      available: map['available'] ?? true,
      image: map['image']?.toString() ?? '',
      vegColor: map['vegColor']?.toString() ?? 'red',
    );
  }
}

// ==========================
// MENU SERVICE
// ==========================
class MenuService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _vendorId => FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference get _menuCollection =>
      _firestore.collection('vendors').doc(_vendorId).collection('menu');

  Stream<List<MenuItem>> getMenuItems() {
    return _menuCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        return MenuItem.fromMap(doc.id, data);
      }).toList();
    });
  }

  Future<void> addMenuItem(MenuItem item) async {
    await _menuCollection.add(item.toMap());
  }

  Future<void> updateMenuItem(String id, MenuItem item) async {
    await _menuCollection.doc(id).update(item.toMap());
  }

  Future<void> deleteMenuItem(String id) async {
    await _menuCollection.doc(id).delete();
  }

  Future<void> toggleAvailability(String id, bool available) async {
    await _menuCollection.doc(id).update({'available': available});
  }
}

// ==========================
// VENDOR MENU TAB
// ==========================
class VendorMenuTab extends StatefulWidget {
  const VendorMenuTab({super.key});

  @override
  State<VendorMenuTab> createState() => _VendorMenuTabState();
}

class _VendorMenuTabState extends State<VendorMenuTab> {
  int selectedCategory = 0;
  final MenuService _menuService = MenuService();
  String _searchQuery = '';

  // Text editing controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _subtitleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _selectedCategory = "Biryani";
  String _selectedFoodType = "Non-Veg";
  bool _isAvailable = true;
  bool _isEditing = false;
  String? _editingItemId;

  // Image variables
  String _selectedImagePath = '';
  bool _isImageFound = false;
  bool _isCheckingImage = false;
  String _imageStatusMessage = '';

  // Category options
  final List<String> _categoryOptions = [
    "Biryani",
    "Burgers",
    "Pizza",
    "Drinks",
    "Desserts",
    "Chinese"
  ];

  final List<String> _foodTypeOptions = ["Veg", "Non-Veg"];

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ==========================
  // SEARCH IMAGE IN ASSETS
  // ==========================
  void _searchImageInAssets(
      String foodName, Function setStateBottomSheet) async {
    if (foodName.isEmpty) {
      setStateBottomSheet(() {
        _imageStatusMessage = '⚠️ Please type a food name first';
        _isImageFound = false;
        _selectedImagePath = '';
      });
      return;
    }

    if (foodName.length < 2) {
      setStateBottomSheet(() {
        _imageStatusMessage = '⚠️ Please type at least 2 characters';
        _isImageFound = false;
        _selectedImagePath = '';
      });
      return;
    }

    setStateBottomSheet(() {
      _isCheckingImage = true;
      _imageStatusMessage = '🔍 Searching for "$foodName"...';
      _isImageFound = false;
      _selectedImagePath = '';
    });

    String cleanName = foodName.trim().toLowerCase();
    cleanName = cleanName.replaceAll(RegExp(r'[^a-z0-9\s]'), '');
    cleanName = cleanName.replaceAll(' ', '_');

    String imagePath = 'assets/images/$cleanName.png';

    try {
      final data = await rootBundle.load(imagePath);
      if (data.lengthInBytes > 0) {
        setStateBottomSheet(() {
          _selectedImagePath = imagePath;
          _isImageFound = true;
          _imageStatusMessage = '✅ Image found: $cleanName.png';
          _isCheckingImage = false;
        });
      } else {
        throw Exception('Empty file');
      }
    } catch (e) {
      setStateBottomSheet(() {
        _selectedImagePath = '';
        _isImageFound = false;
        _imageStatusMessage = '❌ No image found for "$foodName"';
        _isCheckingImage = false;
      });
    }
  }

  // ==========================
  // SHOW SEARCH DIALOG
  // ==========================
  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Search Menu"),
          content: TextField(
            autofocus: true,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: "Search by name or category",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        setState(() {
                          _searchQuery = '';
                        });
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                });
                Navigator.pop(context);
              },
              child: const Text("Clear"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Done"),
            ),
          ],
        );
      },
    );
  }

  // ==========================
  // STAT ITEM
  // ==========================
  Widget statItem(String title, String value, Color valueColor) {
    return Column(
      children: [
        Text(title,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 22, color: valueColor),
        ),
      ],
    );
  }

  // ==========================
  // CATEGORY CHIP
  // ==========================
  Widget categoryChip(String title, int index) {
    final selected = selectedCategory == index;
    return GestureDetector(
      onTap: () => setState(() => selectedCategory = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF66C58B) : const Color(0xffE8E8E8),
          borderRadius: BorderRadius.circular(24.0),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF66C58B).withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  // ==========================
  // MENU ITEM CARD
  // ==========================
  Widget menuItemCard(MenuItem item) {
    Color vegColor = Colors.red;
    if (item.vegColor == 'green')
      vegColor = Colors.green;
    else if (item.vegColor == 'grey') vegColor = Colors.grey;

    return GestureDetector(
      onTap: () {
        _showItemDetails(item);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border.all(
            color: item.available ? Colors.grey.shade100 : Colors.red.shade100,
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: item.image.startsWith('assets/')
                        ? Image.asset(
                            item.image,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 80,
                                height: 80,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.fastfood,
                                    color: Colors.grey, size: 32),
                              );
                            },
                          )
                        : Image.network(
                            item.image,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 80,
                                height: 80,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.fastfood,
                                    color: Colors.grey, size: 32),
                              );
                            },
                          ),
                  ),
                  Positioned(
                    left: 4,
                    top: 4,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: vegColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                  if (!item.available)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'OUT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: item.available
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "৳${item.price}",
                            style: TextStyle(
                              color: item.available
                                  ? const Color(0xFF0D6B3D)
                                  : Colors.grey,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: item.available
                                ? const Color(0xffDFF2E5)
                                : const Color(0xffE5E5E5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.category,
                            style: TextStyle(
                              fontSize: 11,
                              color: item.available
                                  ? const Color(0xFF0D6B3D)
                                  : Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: item.foodType == 'Veg'
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: item.foodType == 'Veg'
                                      ? Colors.green
                                      : Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.foodType,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: item.foodType == 'Veg'
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _openEditForm(item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: Colors.blue.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  "Edit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _showDeleteConfirmation(item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 16,
                                  color: Colors.red.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  "Delete",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Text(
                              item.available ? 'Available' : 'Unavailable',
                              style: TextStyle(
                                fontSize: 10,
                                color:
                                    item.available ? Colors.green : Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Switch(
                              value: item.available,
                              activeColor: const Color(0xFF66C58B),
                              onChanged: (value) async {
                                await _menuService.toggleAvailability(
                                    item.id, value);
                                _showSnackBar(value
                                    ? "${item.name} is now available"
                                    : "${item.name} is now unavailable");
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================
  // SHOW ITEM DETAILS
  // ==========================
  void _showItemDetails(MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: item.image.startsWith('assets/')
                      ? Image.asset(
                          item.image,
                          width: 200,
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 200,
                              height: 200,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.fastfood,
                                  color: Colors.grey, size: 64),
                            );
                          },
                        )
                      : Image.network(
                          item.image,
                          width: 200,
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 200,
                              height: 200,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.fastfood,
                                  color: Colors.grey, size: 64),
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "৳${item.price}",
                      style: const TextStyle(
                        color: Color(0xFF0D6B3D),
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                item.subtitle,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xffDFF2E5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0D6B3D),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: item.foodType == 'Veg'
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: item.foodType == 'Veg'
                                ? Colors.green
                                : Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.foodType,
                          style: TextStyle(
                            fontSize: 12,
                            color: item.foodType == 'Veg'
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: item.available
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.available ? 'Available' : 'Unavailable',
                      style: TextStyle(
                        fontSize: 12,
                        color: item.available ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                "Description",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.description,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D6B3D),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Close",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  // ==========================
  // OPEN EDIT FORM
  // ==========================
  void _openEditForm(MenuItem item) {
    _isEditing = true;
    _editingItemId = item.id;

    _nameController.text = item.name;
    _priceController.text = item.price;
    _subtitleController.text = item.subtitle;
    _descriptionController.text = item.description;
    _selectedCategory = item.category;
    _selectedFoodType = item.foodType;
    _isAvailable = item.available;
    _selectedImagePath = item.image;
    _isImageFound = item.image.startsWith('assets/');
    _imageStatusMessage =
        _isImageFound ? '✅ Image found: ${item.image.split('/').last}' : '';

    _showAddEditBottomSheet();
  }

  // ==========================
  // RESET FORM
  // ==========================
  void _resetForm() {
    _nameController.clear();
    _priceController.clear();
    _subtitleController.clear();
    _descriptionController.clear();
    _selectedCategory = "Biryani";
    _selectedFoodType = "Non-Veg";
    _isAvailable = true;
    _selectedImagePath = '';
    _isImageFound = false;
    _imageStatusMessage = '';
    _isCheckingImage = false;
  }

  // ==========================
  // BUILD FORM FIELD (Taka Sign Left Side)
  // ==========================
  Widget _buildFormField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? prefixText,
    int maxLines = 1,
    int? characterLimit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.grey.shade600),
            prefixText: prefixText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12.0)),
              borderSide: BorderSide(color: Color(0xFF0D6B3D), width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            counterText: characterLimit != null ? null : '',
          ),
          onChanged: (value) {
            setState(() {});
          },
        ),
        if (characterLimit != null)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                "${controller.text.length}/$characterLimit",
                style: TextStyle(
                  fontSize: 11,
                  color: controller.text.length > characterLimit
                      ? Colors.red
                      : Colors.grey.shade500,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================
  // SHOW ADD/EDIT BOTTOM SHEET
  // ==========================
  void _showAddEditBottomSheet({MenuItem? item}) {
    if (item != null) {
      _isEditing = true;
      _editingItemId = item.id;
      _nameController.text = item.name;
      _priceController.text = item.price;
      _subtitleController.text = item.subtitle;
      _descriptionController.text = item.description;
      _selectedCategory = item.category;
      _selectedFoodType = item.foodType;
      _isAvailable = item.available;
      _selectedImagePath = item.image;
      _isImageFound = item.image.startsWith('assets/');
      _imageStatusMessage =
          _isImageFound ? '✅ Image found: ${item.image.split('/').last}' : '';
    } else {
      _isEditing = false;
      _editingItemId = null;
      _resetForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return StatefulBuilder(
              builder: (context, setStateBottomSheet) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24.0),
                      topRight: Radius.circular(24.0),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Drag Handle
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D6B3D).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                _isEditing
                                    ? Icons.edit_outlined
                                    : Icons.add_outlined,
                                color: const Color(0xFF0D6B3D),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isEditing
                                        ? "Edit Food Item"
                                        : "Add New Food",
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0D6B3D),
                                    ),
                                  ),
                                  Text(
                                    _isEditing
                                        ? "Update your food item details"
                                        : "Add a new item to your menu",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.grey,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Form Fields
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Image Search Section
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(14),
                                  border:
                                      Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.image_search,
                                          color: const Color(0xFF0D6B3D),
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          "Search Image from Assets",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                            color: Color(0xFF0D6B3D),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextFormField(
                                            controller: _nameController,
                                            onChanged: (value) {
                                              setStateBottomSheet(() {});
                                            },
                                            decoration: InputDecoration(
                                              labelText: "Food Name *",
                                              labelStyle: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              floatingLabelStyle:
                                                  const TextStyle(
                                                color: Color(0xFF0D6B3D),
                                                fontWeight: FontWeight.w600,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12.0),
                                                borderSide: BorderSide(
                                                    color:
                                                        Colors.grey.shade300),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12.0),
                                                borderSide: BorderSide(
                                                    color:
                                                        Colors.grey.shade300),
                                              ),
                                              focusedBorder:
                                                  const OutlineInputBorder(
                                                borderRadius: BorderRadius.all(
                                                    Radius.circular(12.0)),
                                                borderSide: BorderSide(
                                                    color: Color(0xFF0D6B3D),
                                                    width: 2),
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 16),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        ElevatedButton(
                                          onPressed: () {
                                            _searchImageInAssets(
                                              _nameController.text.trim(),
                                              setStateBottomSheet,
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFF0D6B3D),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 18, vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12.0),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.search,
                                                color: Colors.white,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                "Search",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // Image Status
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: _imageStatusMessage.isEmpty
                                            ? Colors.grey.shade100
                                            : (_isCheckingImage
                                                ? Colors.blue.shade50
                                                : (_isImageFound
                                                    ? Colors.green.shade50
                                                    : Colors.red.shade50)),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: _imageStatusMessage.isEmpty
                                              ? Colors.grey.shade300
                                              : (_isCheckingImage
                                                  ? Colors.blue
                                                  : (_isImageFound
                                                      ? Colors.green
                                                      : Colors.red)),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          if (_imageStatusMessage.isEmpty)
                                            Icon(Icons.info_outline,
                                                color: Colors.grey.shade500,
                                                size: 18)
                                          else if (_isCheckingImage)
                                            const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            )
                                          else
                                            Icon(
                                              _isImageFound
                                                  ? Icons.check_circle
                                                  : Icons.error_outline,
                                              color: _isImageFound
                                                  ? Colors.green
                                                  : Colors.red,
                                              size: 18,
                                            ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _imageStatusMessage.isEmpty
                                                  ? "Type food name and click Search"
                                                  : _imageStatusMessage,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: _imageStatusMessage
                                                        .isEmpty
                                                    ? Colors.grey.shade600
                                                    : (_isCheckingImage
                                                        ? Colors.blue.shade800
                                                        : (_isImageFound
                                                            ? Colors
                                                                .green.shade800
                                                            : Colors
                                                                .red.shade800)),
                                              ),
                                            ),
                                          ),
                                          if (_isImageFound &&
                                              _selectedImagePath.isNotEmpty)
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border: Border.all(
                                                    color: Colors.green,
                                                    width: 1),
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: Image.asset(
                                                  _selectedImagePath,
                                                  width: 40,
                                                  height: 40,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error,
                                                      stackTrace) {
                                                    return Container(
                                                      width: 40,
                                                      height: 40,
                                                      color:
                                                          Colors.grey.shade200,
                                                      child: const Icon(
                                                          Icons
                                                              .image_not_supported,
                                                          size: 16),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Supported: PNG files from assets/images/",
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Price (Taka Sign Left Side) - FIXED: Changed icon to Icons.money
                              _buildFormField(
                                label: "Price *",
                                icon: Icons
                                    .money, // Changed from Icons.currency_rupee
                                controller: _priceController,
                                keyboardType: TextInputType.number,
                                prefixText: "৳ ",
                              ),
                              const SizedBox(height: 16),

                              // Subtitle
                              _buildFormField(
                                label: "Short Subtitle",
                                icon: Icons.short_text,
                                controller: _subtitleController,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),

                              // Description
                              _buildFormField(
                                label: "Full Description",
                                icon: Icons.description,
                                controller: _descriptionController,
                                maxLines: 3,
                                characterLimit: 200,
                              ),
                              const SizedBox(height: 16),

                              // Category Dropdown
                              Container(
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedCategory,
                                    isExpanded: true,
                                    icon: const Icon(Icons.keyboard_arrow_down),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    items: _categoryOptions.map((category) {
                                      return DropdownMenuItem(
                                        value: category,
                                        child: Text(category),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      setStateBottomSheet(() {
                                        _selectedCategory = value!;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Food Type
                              const Text(
                                "Food Type *",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: _foodTypeOptions.map((type) {
                                  final isSelected = _selectedFoodType == type;
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setStateBottomSheet(() {
                                          _selectedFoodType = type;
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 250),
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF66C58B)
                                              : Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isSelected
                                                ? const Color(0xFF0D6B3D)
                                                : Colors.grey.shade300,
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 12,
                                              height: 12,
                                              decoration: BoxDecoration(
                                                color: type == "Veg"
                                                    ? Colors.green
                                                    : Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              type,
                                              style: TextStyle(
                                                color: isSelected
                                                    ? Colors.white
                                                    : Colors.black87,
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                            if (isSelected)
                                              const Padding(
                                                padding:
                                                    EdgeInsets.only(left: 8),
                                                child: Icon(
                                                  Icons.check,
                                                  color: Colors.white,
                                                  size: 16,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),

                              // Availability Toggle
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          _isAvailable
                                              ? Icons.check_circle
                                              : Icons.cancel,
                                          color: _isAvailable
                                              ? Colors.green
                                              : Colors.red,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isAvailable
                                              ? "Available"
                                              : "Unavailable",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                            color: _isAvailable
                                                ? Colors.green
                                                : Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Switch(
                                      value: _isAvailable,
                                      activeColor: const Color(0xFF66C58B),
                                      onChanged: (value) {
                                        setStateBottomSheet(() {
                                          _isAvailable = value;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Action Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => Navigator.pop(context),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16),
                                        side: BorderSide(
                                            color: Colors.grey.shade400),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: const Text(
                                        "Cancel",
                                        style: TextStyle(fontSize: 16),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton(
                                      onPressed: () async {
                                        await _saveFoodItem();
                                        Navigator.pop(context);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFA15E35),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        elevation: 2,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            _isEditing
                                                ? Icons.update
                                                : Icons.add,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _isEditing
                                                ? "Update Item"
                                                : "Add Item",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ==========================
  // SAVE FOOD ITEM
  // ==========================
  Future<void> _saveFoodItem() async {
    final name = _nameController.text.trim();
    final price = _priceController.text.trim();
    final subtitle = _subtitleController.text.trim();
    final description = _descriptionController.text.trim();

    if (name.isEmpty || price.isEmpty) {
      _showSnackBar("Please fill all required fields");
      return;
    }

    final vegColor = _selectedFoodType == "Veg" ? "green" : "red";

    String imagePath = _isImageFound && _selectedImagePath.isNotEmpty
        ? _selectedImagePath
        : 'https://images.unsplash.com/photo-1563379091339-03246963d96a?w=400';

    final menuItem = MenuItem(
      id: _editingItemId ?? '',
      name: name,
      price: price,
      subtitle: subtitle.isEmpty ? "Delicious food item" : subtitle,
      description: description.isEmpty
          ? "A delicious food item from our kitchen"
          : description,
      category: _selectedCategory,
      foodType: _selectedFoodType,
      available: _isAvailable,
      image: imagePath,
      vegColor: vegColor,
    );

    if (_isEditing && _editingItemId != null) {
      await _menuService.updateMenuItem(_editingItemId!, menuItem);
      _showSnackBar("$name updated successfully");
    } else {
      await _menuService.addMenuItem(menuItem);
      _showSnackBar("$name added successfully");
    }

    _resetForm();
    _isEditing = false;
    _editingItemId = null;
  }

  // ==========================
  // DELETE CONFIRMATION
  // ==========================
  void _showDeleteConfirmation(MenuItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text("Delete Item"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Are you sure you want to delete"),
            Text(
              item.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              await _menuService.deleteMenuItem(item.id);
              Navigator.pop(context);
              _showSnackBar("${item.name} deleted successfully");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================
  // SHOW SNACKBAR
  // ==========================
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: message.contains('✅')
            ? Colors.green
            : message.contains('❌')
                ? Colors.red
                : const Color(0xFF0D6B3D),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==========================
  // BUILD
  // ==========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6F7),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          color: const Color(0xFF0D6B3D),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Menu Management",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0D6B3D),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _showSearchDialog,
                      icon: const Icon(Icons.search),
                    ),
                    IconButton(
                      onPressed: () {
                        _showSnackBar("Filter - Coming Soon");
                      },
                      icon: const Icon(Icons.tune),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<MenuItem>>(
                  stream: _menuService.getMenuItems(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                color: Colors.red, size: 60),
                            const SizedBox(height: 16),
                            const Text(
                              "Error loading menu",
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(snapshot.error.toString()),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => setState(() {}),
                              child: const Text("Retry"),
                            ),
                          ],
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text("Loading menu..."),
                          ],
                        ),
                      );
                    }

                    final items = snapshot.data ?? [];

                    final filteredItems = selectedCategory == 0
                        ? items
                        : items
                            .where((item) =>
                                item.category ==
                                _categoryOptions[selectedCategory - 1])
                            .toList();

                    final searchedItems = _searchQuery.isEmpty
                        ? filteredItems
                        : filteredItems
                            .where((item) =>
                                item.name
                                    .toLowerCase()
                                    .contains(_searchQuery.toLowerCase()) ||
                                item.category
                                    .toLowerCase()
                                    .contains(_searchQuery.toLowerCase()))
                            .toList();

                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: statItem(
                                      "Total", "${items.length}", Colors.black),
                                ),
                                Container(
                                    height: 35,
                                    width: 1,
                                    color: Colors.grey.shade300),
                                Expanded(
                                  child: statItem(
                                    "Available",
                                    "${items.where((item) => item.available == true).length}",
                                    const Color(0xFF0D6B3D),
                                  ),
                                ),
                                Container(
                                    height: 35,
                                    width: 1,
                                    color: Colors.grey.shade300),
                                Expanded(
                                  child: statItem(
                                    "Out of Stock",
                                    "${items.where((item) => item.available == false).length}",
                                    Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 42,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                categoryChip("All Items", 0),
                                const SizedBox(width: 10),
                                ..._categoryOptions
                                    .asMap()
                                    .entries
                                    .map((entry) {
                                  int index = entry.key + 1;
                                  String category = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: categoryChip(category, index),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (searchedItems.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    _searchQuery.isEmpty
                                        ? Icons.restaurant_menu
                                        : Icons.search_off,
                                    size: 64,
                                    color: Colors.grey.shade300,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchQuery.isEmpty
                                        ? "No items found"
                                        : "No results for '$_searchQuery'",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _searchQuery.isEmpty
                                        ? "Add your first menu item"
                                        : "Try searching with different keywords",
                                    style:
                                        TextStyle(color: Colors.grey.shade500),
                                  ),
                                  if (_searchQuery.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _searchQuery = '';
                                        });
                                      },
                                      child: const Text("Clear Search"),
                                    ),
                                  ],
                                  if (_searchQuery.isEmpty) ...[
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        _resetForm();
                                        _isEditing = false;
                                        _editingItemId = null;
                                        _selectedImagePath = '';
                                        _isImageFound = false;
                                        _imageStatusMessage = '';
                                        _showAddEditBottomSheet();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFA15E35),
                                      ),
                                      icon: const Icon(Icons.add,
                                          color: Colors.white),
                                      label: const Text(
                                        "Add First Item",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else
                            ...searchedItems.map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: menuItemCard(item),
                                )),
                          const SizedBox(height: 80),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFA15E35),
        onPressed: () {
          _resetForm();
          _isEditing = false;
          _editingItemId = null;
          _selectedImagePath = '';
          _isImageFound = false;
          _imageStatusMessage = '';
          _showAddEditBottomSheet();
        },
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}
