import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/restaurant_service.dart';

// ==========================
// CART SERVICE
// ==========================
class CartService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser?.uid ?? '';

  CollectionReference get _cartCollection =>
      _firestore.collection('users').doc(_userId).collection('cart');

  Future<void> addToCart({
    required String itemId,
    required String name,
    required double price,
    required String image,
    required bool isVeg,
    required String restaurantId,
    required String restaurantName,
  }) async {
    final docRef = _cartCollection.doc(itemId);
    final doc = await docRef.get();

    if (doc.exists) {
      // Update quantity if item already exists
      final currentQty = (doc.data() as Map<String, dynamic>)['quantity'] ?? 1;
      await docRef.update({'quantity': currentQty + 1});
    } else {
      // Add new item
      await docRef.set({
        'id': itemId,
        'name': name,
        'price': price,
        'quantity': 1,
        'isVeg': isVeg,
        'image': image,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> removeFromCart(String itemId) async {
    await _cartCollection.doc(itemId).delete();
  }

  Future<void> clearCart() async {
    final snapshot = await _cartCollection.get();
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }
}

// ==========================
// FOOD DETAILS PAGE
// ==========================
class FoodDetailsPage extends StatefulWidget {
  final String vendorId;
  final String vendorName;
  final String vendorImage;
  final String vendorRating;
  final String vendorLocation;

  const FoodDetailsPage({
    super.key,
    required this.vendorId,
    required this.vendorName,
    required this.vendorImage,
    required this.vendorRating,
    required this.vendorLocation,
  });

  @override
  State<FoodDetailsPage> createState() => _FoodDetailsPageState();
}

class _FoodDetailsPageState extends State<FoodDetailsPage> {
  final RestaurantService _restaurantService = RestaurantService();
  final CartService _cartService = CartService();
  List<Map<String, dynamic>> _menuItems = [];
  bool _isLoading = true;
  String _error = '';

  int _selectedTabIndex = 0;
  List<String> _tabs = ["All"];

  // Local cart for UI
  int _cartCount = 0;
  double _cartTotal = 0.0;
  List<Map<String, dynamic>> _cartItems = [];

  @override
  void initState() {
    super.initState();
    _loadMenuItems();
    _loadCartItems();
  }

  void _loadMenuItems() {
    _restaurantService.getVendorMenu(widget.vendorId).listen(
      (items) {
        setState(() {
          _menuItems = items;
          _isLoading = false;
          _updateTabsFromItems(items);
        });
      },
      onError: (error) {
        setState(() {
          _isLoading = false;
          _error = error.toString();
        });
      },
    );
  }

  void _loadCartItems() {
    // Just initialize local cart
    setState(() {
      _cartItems = [];
      _cartCount = 0;
      _cartTotal = 0.0;
    });
  }

  void _updateTabsFromItems(List<Map<String, dynamic>> items) {
    Set<String> categories = {};
    for (var item in items) {
      if (item['category'] != null && item['category'].toString().isNotEmpty) {
        categories.add(item['category'].toString());
      }
    }
    List<String> newTabs = ["All"];
    newTabs.addAll(categories.toList());
    if (newTabs.length != _tabs.length) {
      setState(() {
        _tabs = newTabs;
        if (_selectedTabIndex >= _tabs.length) {
          _selectedTabIndex = 0;
        }
      });
    }
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_selectedTabIndex == 0 || _tabs.isEmpty) {
      return _menuItems;
    }
    String selectedCategory = _tabs[_selectedTabIndex];
    return _menuItems
        .where((item) => item['category'] == selectedCategory)
        .toList();
  }

  void _addToCart(Map<String, dynamic> item) async {
    final price = double.parse(item['price']?.toString() ?? '0');
    final isVeg = item['foodType'] == 'Veg' || item['vegColor'] == 'green';

    // Show loading
    _showSnackBar("Adding to cart...");

    try {
      await _cartService.addToCart(
        itemId: '${widget.vendorId}_${item['name']}'.replaceAll(' ', '_'),
        name: item['name'] ?? 'Unknown',
        price: price,
        image: item['image'] ?? '',
        isVeg: isVeg,
        restaurantId: widget.vendorId,
        restaurantName: widget.vendorName,
      );

      setState(() {
        _cartItems.add(item);
        _cartCount++;
        _cartTotal += price;
      });

      _showSnackBar("✅ Added to Cart: ${item['name']}");
    } catch (e) {
      _showSnackBar("❌ Error adding to cart");
      print('Error adding to cart: $e');
    }
  }

  void _clearCart() async {
    try {
      await _cartService.clearCart();
      setState(() {
        _cartItems.clear();
        _cartCount = 0;
        _cartTotal = 0.0;
      });
      _showSnackBar("🛒 Cart cleared");
    } catch (e) {
      _showSnackBar("❌ Error clearing cart");
    }
  }

  void _viewCart() {
    if (_cartItems.isEmpty) {
      _showSnackBar("Your cart is empty");
      return;
    }
    _showSnackBar(
        "🛒 ${_cartItems.length} items • Total: ৳${_cartTotal.toStringAsFixed(0)}");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ==========================
              // SLIVER APPBAR
              // ==========================
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: Colors.orange,
                leading: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const CircleAvatar(
                    backgroundColor: Colors.black26,
                    child: Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () {
                        _showSnackBar("Share - Coming Soon");
                      },
                      child: const CircleAvatar(
                        backgroundColor: Colors.black26,
                        child: Icon(Icons.share, color: Colors.white),
                      ),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      widget.vendorImage.isNotEmpty
                          ? Image.network(
                              widget.vendorImage,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.orange.shade300,
                                  child: const Icon(
                                    Icons.restaurant,
                                    size: 80,
                                    color: Colors.white54,
                                  ),
                                );
                              },
                            )
                          : Container(
                              color: Colors.orange.shade300,
                              child: const Icon(
                                Icons.restaurant,
                                size: 80,
                                color: Colors.white54,
                              ),
                            ),
                      Container(
                        color: Colors.black.withOpacity(.3),
                      ),
                    ],
                  ),
                ),
              ),

              // ==========================
              // CONTENT
              // ==========================
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),

                      // Vendor Info
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.vendorName,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    "OPEN",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(widget.vendorLocation),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Icon(Icons.star, color: Colors.amber),
                                const SizedBox(width: 4),
                                Text(
                                  widget.vendorRating,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(" (2,340 ratings)"),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    "20% OFF\nAbove ৳500",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.deepOrange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              "Biryani, Chinese, Fast Food",
                              style: TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: const [
                                InfoTile(
                                  icon: Icons.access_time,
                                  title: "25-30 min",
                                ),
                                InfoTile(
                                  icon: Icons.location_on_outlined,
                                  title: "500m",
                                ),
                                InfoTile(
                                  icon: Icons.currency_rupee,
                                  title: "Min ৳150",
                                ),
                                InfoTile(
                                  icon: Icons.delivery_dining,
                                  title: "Free",
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tabs (Dynamic from Firebase)
                      if (_tabs.length > 1)
                        SizedBox(
                          height: 50,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _tabs.length,
                            itemBuilder: (context, index) {
                              final isSelected = _selectedTabIndex == index;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedTabIndex = index;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.deepOrange
                                        : Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _tabs[index],
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.black87,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 20),

                      // Section Title with Item Count
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedTabIndex == 0
                                  ? "All Items"
                                  : "${_tabs[_selectedTabIndex]} Items",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "${_filteredItems.length} items",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Food Items List (Dynamic from Firebase)
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text("Loading menu..."),
                            ],
                          ),
                        )
                      else if (_error.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(Icons.error_outline,
                                  color: Colors.red, size: 60),
                              const SizedBox(height: 16),
                              Text(
                                "Error loading menu",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(_error),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  setState(() {
                                    _isLoading = true;
                                    _error = '';
                                    _loadMenuItems();
                                  });
                                },
                                child: const Text("Retry"),
                              ),
                            ],
                          ),
                        )
                      else if (_filteredItems.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(Icons.restaurant_menu,
                                  size: 64, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                "No items in this category",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Check back later for new items",
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ListView.builder(
                          itemCount: _filteredItems.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            final item = _filteredItems[index];
                            return _foodItemCard(item);
                          },
                        ),

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ==========================
          // BOTTOM CART BAR (Dynamic)
          // ==========================
          if (_cartItems.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                height: 60,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.1),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "৳${_cartTotal.toStringAsFixed(0)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          "$_cartCount items • PLUS DELIVERY FEE",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _clearCart,
                          icon: Icon(Icons.delete_outline,
                              color: Colors.red.shade300, size: 20),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          tooltip: "Clear Cart",
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            _viewCart();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          child: Text(
                            "View Cart ($_cartCount) →",
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================
  // FOOD ITEM CARD
  // ==========================
  Widget _foodItemCard(Map<String, dynamic> item) {
    final name = item['name'] ?? 'Unknown';
    final price = item['price']?.toString() ?? '0';
    final subtitle = item['subtitle'] ?? '';
    final description = item['description'] ?? '';
    final image = item['image'] ?? '';
    final vegColor = item['vegColor'] ?? 'red';
    final foodType = item['foodType'] ?? 'Non-Veg';

    Color vegIndicatorColor = Colors.red;
    if (vegColor == 'green') {
      vegIndicatorColor = Colors.green;
    } else if (vegColor == 'grey') {
      vegIndicatorColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: image.isNotEmpty
                    ? (image.startsWith('assets/')
                        ? Image.asset(
                            image,
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 70,
                                height: 70,
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.fastfood,
                                  color: Colors.grey,
                                  size: 30,
                                ),
                              );
                            },
                          )
                        : Image.network(
                            image,
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 70,
                                height: 70,
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.fastfood,
                                  color: Colors.grey,
                                  size: 30,
                                ),
                              );
                            },
                          ))
                    : Container(
                        width: 70,
                        height: 70,
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.fastfood,
                          color: Colors.grey,
                          size: 30,
                        ),
                      ),
              ),
              // Veg/Non-Veg Indicator
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: vegIndicatorColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
              ),
              // Food Type Label
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    foodType,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle.isNotEmpty ? subtitle : description,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text(
                      "৳",
                      style: TextStyle(
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      price,
                      style: const TextStyle(
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              _addToCart(item);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade50,
              foregroundColor: Colors.green,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              minimumSize: const Size(50, 32),
            ),
            child: const Text("ADD"),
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
        backgroundColor: Colors.deepOrange,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ==========================
// INFO TILE WIDGET
// ==========================
class InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;

  const InfoTile({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey),
        const SizedBox(height: 4),
        Text(title),
      ],
    );
  }
}
