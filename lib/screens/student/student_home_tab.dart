import 'package:flutter/material.dart';
import 'food_details_page.dart';
import '../../services/restaurant_service.dart';

class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  final RestaurantService _restaurantService = RestaurantService();
  String selectedCategory = "All";
  List<String> _categories = ['All'];
  String _searchQuery = '';

  // Cart
  int _cartCount = 0;
  double _cartTotal = 0.0;
  List<Map<String, dynamic>> _cartItems = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  void _loadCategories() {
    _restaurantService.getCategories().listen((categories) {
      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    });
  }

  // ==========================
  // CART FUNCTIONS (FIXED - Type Safety)
  // ==========================
  void _addToCart(Map<String, dynamic> item, String restaurantName) {
    setState(() {
      int existingIndex = _cartItems.indexWhere((cartItem) =>
          cartItem['name'] == item['name'] &&
          cartItem['restaurant'] == restaurantName);

      if (existingIndex != -1) {
        int currentQty = (_cartItems[existingIndex]['quantity'] ?? 1).toInt();
        _cartItems[existingIndex]['quantity'] = currentQty + 1;
      } else {
        _cartItems.add({
          'name': item['name'],
          'price': double.parse(item['price']?.toString() ?? '0'),
          'restaurant': restaurantName,
          'quantity': 1,
        });
      }
      _cartCount++;
      _cartTotal += double.parse(item['price']?.toString() ?? '0');
    });
    _showSnackBar(context, '✅ Added to Cart: ${item['name']}');
  }

  void _removeFromCart(int index) {
    setState(() {
      int quantity = (_cartItems[index]['quantity'] ?? 1).toInt();
      double price = (_cartItems[index]['price'] ?? 0).toDouble();

      _cartTotal -= price * quantity;
      _cartCount -= quantity;
      _cartItems.removeAt(index);
    });
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
      _cartCount = 0;
      _cartTotal = 0.0;
    });
    _showSnackBar(context, '🛒 Cart cleared');
  }

  void _showCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your Cart',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_cartItems.length} items • Total: ৳${_cartTotal.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: _cartItems.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_cart_outlined,
                                    size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 16),
                                Text(
                                  'Your cart is empty',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Add items from restaurants',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _cartItems.length,
                            itemBuilder: (context, index) {
                              final item = _cartItems[index];
                              int quantity = (item['quantity'] ?? 1).toInt();
                              double price = (item['price'] ?? 0).toDouble();
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['name'] ?? '',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                            '${item['restaurant'] ?? ''} • ${quantity}x',
                                            style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            '৳${(price * quantity).toStringAsFixed(0)}',
                                            style: TextStyle(
                                              color: Colors.deepOrange,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _removeFromCart(index);
                                        });
                                      },
                                      icon: Icon(Icons.delete_outline,
                                          color: Colors.red.shade300),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (_cartItems.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total: ৳${_cartTotal.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: _clearCart,
                                    child: const Text('Clear All'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.red,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _showOrderConfirmation(context);
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xff9d5d37),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Place Order',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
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
            );
          },
        );
      },
    );
  }

  // ==========================
  // ORDER CONFIRMATION
  // ==========================
  void _showOrderConfirmation(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              const SizedBox(width: 8),
              const Text('Confirm Order'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You are about to place an order for ${_cartItems.length} items',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                'Total Amount: ৳${_cartTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepOrange,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Items:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              ..._cartItems.map((item) {
                int qty = (item['quantity'] ?? 1).toInt();
                return Text(
                  '• ${item['name']} (${qty}x)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                );
              }),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
                _clearCart();
                _showSnackBar(context, '✅ Order placed successfully!');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff9d5d37),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Place Order',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================
  // QUICK ORDER FUNCTION
  // ==========================
  void _quickOrder(BuildContext context, Map<String, dynamic> restaurant) {
    List<Map<String, dynamic>> quickItems = [
      {'name': 'Chicken Biryani', 'price': '250'},
      {'name': 'Mutton Biryani', 'price': '350'},
      {'name': 'Veg Biryani', 'price': '180'},
      {'name': 'Chicken Burger', 'price': '150'},
      {'name': 'Soft Drinks', 'price': '40'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            List<int> quantities = List.filled(quickItems.length, 1);

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.green.shade100,
                          child: Text(
                            restaurant['name'][0],
                            style: TextStyle(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurant['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                restaurant['location'],
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: quickItems.length,
                      itemBuilder: (context, index) {
                        final item = quickItems[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['name'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '৳${item['price'] ?? '0'}',
                                      style: TextStyle(
                                        color: Colors.deepOrange,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        if (quantities[index] > 1) {
                                          quantities[index]--;
                                        }
                                      });
                                    },
                                    icon:
                                        const Icon(Icons.remove_circle_outline),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${quantities[index]}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        quantities[index]++;
                                      });
                                    },
                                    icon: const Icon(Icons.add_circle_outline),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    color: Colors.green,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          for (int i = 0; i < quickItems.length; i++) {
                            if (quantities[i] > 0) {
                              for (int j = 0; j < quantities[i]; j++) {
                                _addToCart(quickItems[i], restaurant['name']);
                              }
                            }
                          }
                          _showSnackBar(context,
                              '✅ ${quickItems.length} items added to cart!');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff9d5d37),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Add to Cart',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 20.0);
    final locationIconSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final locationTextSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final logoSize = isSmallScreen ? 22.0 : (isTablet ? 24.0 : 26.0);
    final searchBarHeight = isSmallScreen ? 50.0 : (isTablet ? 55.0 : 60.0);
    final bannerHeight = isSmallScreen ? 100.0 : (isTablet ? 110.0 : 120.0);
    final bannerTitleSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final bannerSubtitleSize = isSmallScreen ? 10.0 : (isTablet ? 11.0 : 12.0);
    final sectionTitleSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final chipPaddingH = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final chipPaddingV = isSmallScreen ? 6.0 : (isTablet ? 7.0 : 8.0);
    final chipFontSize = isSmallScreen ? 12.0 : (isTablet ? 13.0 : 14.0);
    final cardImageHeight = isSmallScreen ? 140.0 : (isTablet ? 155.0 : 170.0);
    final restaurantNameSize = isSmallScreen ? 18.0 : (isTablet ? 19.0 : 20.0);
    final restaurantInfoSize = isSmallScreen ? 11.0 : (isTablet ? 12.0 : 13.0);
    final buttonHeight = isSmallScreen ? 40.0 : (isTablet ? 45.0 : 48.0);
    final buttonFontSize = isSmallScreen ? 12.0 : (isTablet ? 13.0 : 14.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 24.0);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _loadCategories();
            });
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: Colors.green, size: locationIconSize),
                    SizedBox(width: spacingSmall),
                    Expanded(
                      child: Text(
                        "Deliver to University Campus Area",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: locationTextSize,
                        ),
                      ),
                    ),
                    Stack(
                      children: [
                        IconButton(
                          onPressed: _showCart,
                          icon: const Icon(Icons.shopping_cart_outlined),
                          color: Colors.green[800],
                          iconSize: locationIconSize + 4,
                        ),
                        if (_cartCount > 0)
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              child: Text(
                                '$_cartCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      "CampusEats",
                      style: TextStyle(
                        fontSize: logoSize,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacingMedium),
                Container(
                  height: searchBarHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      icon: Icon(Icons.search,
                          color: Colors.grey[600], size: locationIconSize),
                      hintText: "Search for food or restaurants",
                      hintStyle: TextStyle(
                          color: Colors.grey[400], fontSize: locationTextSize),
                    ),
                  ),
                ),
                SizedBox(height: spacingMedium),
                Container(
                  height: bannerHeight,
                  padding: EdgeInsets.all(spacingMedium),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xff1b7f4b),
                        Colors.green.shade400,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: spacingSmall,
                                vertical: spacingSmall - 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                "Limited Offer",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: bannerSubtitleSize,
                                ),
                              ),
                            ),
                            SizedBox(height: spacingSmall - 2),
                            Text(
                              "Flat 20% OFF",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: bannerTitleSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "On orders above ৳500",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: bannerSubtitleSize,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: ElevatedButton(
                          onPressed: () {
                            _showSnackBar(context, "Claim Now - Coming Soon");
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.green[800],
                            minimumSize: Size(
                                isSmallScreen ? 80 : 100, buttonHeight - 5),
                            padding:
                                EdgeInsets.symmetric(horizontal: spacingSmall),
                          ),
                          child: Text(
                            "Claim Now",
                            style: TextStyle(
                              fontSize: bannerSubtitleSize + 1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: spacingLarge),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Quick Categories",
                      style: TextStyle(
                        fontSize: sectionTitleSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        _showSnackBar(context, "All Categories");
                      },
                      child: Text(
                        "See all",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: locationTextSize,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacingMedium),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((category) {
                      return _categoryChip(
                        category,
                        selectedCategory == category,
                        chipPaddingH,
                        chipPaddingV,
                        chipFontSize,
                      );
                    }).toList(),
                  ),
                ),
                SizedBox(height: spacingLarge),
                Text(
                  "Restaurants near you",
                  style: TextStyle(
                    fontSize: sectionTitleSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: spacingMedium),
                _buildRestaurants(
                  cardImageHeight: cardImageHeight,
                  restaurantNameSize: restaurantNameSize,
                  restaurantInfoSize: restaurantInfoSize,
                  buttonHeight: buttonHeight,
                  buttonFontSize: buttonFontSize,
                  spacingSmall: spacingSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryChip(String text, bool selected, double chipPaddingH,
      double chipPaddingV, double chipFontSize) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategory = text;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: EdgeInsets.symmetric(
            horizontal: chipPaddingH, vertical: chipPaddingV),
        decoration: BoxDecoration(
          color: selected ? Colors.green[800] : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            fontSize: chipFontSize,
          ),
        ),
      ),
    );
  }

  Widget _buildRestaurants({
    required double cardImageHeight,
    required double restaurantNameSize,
    required double restaurantInfoSize,
    required double buttonHeight,
    required double buttonFontSize,
    required double spacingSmall,
  }) {
    Stream<List<Map<String, dynamic>>> stream;

    if (selectedCategory == "All") {
      stream = _restaurantService.getVendors();
    } else {
      stream = _restaurantService.getVendorsByCategory(selectedCategory);
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 60),
                const SizedBox(height: 16),
                Text(
                  "Error loading restaurants",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(snapshot.error.toString()),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {});
                  },
                  child: const Text("Retry"),
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("Loading restaurants..."),
                ],
              ),
            ),
          );
        }

        final restaurants = snapshot.data ?? [];

        final filteredRestaurants = _searchQuery.isEmpty
            ? restaurants
            : restaurants
                .where((r) =>
                    r['name'].toLowerCase().contains(_searchQuery) ||
                    r['category'].toLowerCase().contains(_searchQuery))
                .toList();

        if (filteredRestaurants.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.restaurant, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isEmpty
                        ? "No restaurants available"
                        : "No results found for '$_searchQuery'",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                      child: const Text("Clear Search"),
                    ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: filteredRestaurants.map((restaurant) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _restaurantCard(
                restaurant: restaurant,
                cardImageHeight: cardImageHeight,
                restaurantNameSize: restaurantNameSize,
                restaurantInfoSize: restaurantInfoSize,
                buttonHeight: buttonHeight,
                buttonFontSize: buttonFontSize,
                spacingSmall: spacingSmall,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ==========================
  // RESTAURANT CARD (FIXED)
  // ==========================
  Widget _restaurantCard({
    required Map<String, dynamic> restaurant,
    required double cardImageHeight,
    required double restaurantNameSize,
    required double restaurantInfoSize,
    required double buttonHeight,
    required double buttonFontSize,
    required double spacingSmall,
  }) {
    final name = restaurant['name'];
    final location = restaurant['location'];
    final category = restaurant['category'];
    final rating = restaurant['rating'];
    final reviews = restaurant['reviews'];
    final imageColor = restaurant['imageColor'];
    final image = restaurant['image'] ?? '';
    final isOpen = restaurant['isOpen'] ?? true;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FoodDetailsPage(
              vendorId: restaurant['id'] ?? '',
              vendorName: name,
              vendorImage: image,
              vendorRating: rating,
              vendorLocation: location,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isOpen ? Colors.transparent : Colors.red.shade100,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: cardImageHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Color(imageColor),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                image: image.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(image),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: Stack(
                children: [
                  if (image.isEmpty)
                    Center(
                      child: Icon(
                        Icons.fastfood,
                        size: cardImageHeight / 2.5,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOpen ? Colors.green : Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isOpen ? "OPEN" : "CLOSED",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacingSmall,
                        vertical: spacingSmall - 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star,
                              size: restaurantInfoSize + 2,
                              color: Colors.amber),
                          SizedBox(width: 4),
                          Text(
                            rating,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: restaurantInfoSize,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(spacingSmall + 2),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: restaurantNameSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        location,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: restaurantInfoSize - 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingSmall - 2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(
                          category,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: restaurantInfoSize - 1,
                          ),
                        ),
                        SizedBox(width: spacingSmall - 2),
                        Text(
                          "• $reviews reviews",
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: restaurantInfoSize - 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacingSmall),
                  SizedBox(height: spacingSmall),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FoodDetailsPage(
                                  vendorId: restaurant['id'] ?? '',
                                  vendorName: name,
                                  vendorImage: image,
                                  vendorRating: rating,
                                  vendorLocation: location,
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            minimumSize: Size(0, buttonHeight),
                          ),
                          child: Text(
                            "View Menu",
                            style: TextStyle(fontSize: buttonFontSize),
                          ),
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isOpen
                              ? () {
                                  _quickOrder(context, restaurant);
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff9d5d37),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            minimumSize: Size(0, buttonHeight),
                          ),
                          child: Text(
                            "Quick Order",
                            style: TextStyle(
                              fontSize: buttonFontSize,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green[800],
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
