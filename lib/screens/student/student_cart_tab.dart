import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ==========================
// CART ITEM MODEL
// ==========================
class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;
  final bool isVeg;
  final String image;
  final String restaurantId;
  final String restaurantName;
  final DateTime addedAt;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
    required this.isVeg,
    required this.image,
    required this.restaurantId,
    required this.restaurantName,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'isVeg': isVeg,
      'image': image,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'addedAt': addedAt,
    };
  }

  factory CartItem.fromMap(String id, Map<String, dynamic> map) {
    return CartItem(
      id: id,
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: (map['quantity'] ?? 1).toInt(),
      isVeg: map['isVeg'] ?? true,
      image: map['image'] ?? '',
      restaurantId: map['restaurantId'] ?? '',
      restaurantName: map['restaurantName'] ?? '',
      addedAt: (map['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

// ==========================
// CART SERVICE
// ==========================
class CartService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser?.uid ?? '';

  CollectionReference get _cartCollection =>
      _firestore.collection('users').doc(_userId).collection('cart');

  Stream<List<CartItem>> getCartItems() {
    return _cartCollection
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return CartItem.fromMap(doc.id, data);
      }).toList();
    });
  }

  Future<void> addToCart(CartItem item) async {
    await _cartCollection.doc(item.id).set(item.toMap());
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

  Future<void> updateQuantity(String itemId, int quantity) async {
    await _cartCollection.doc(itemId).update({'quantity': quantity});
  }
}

// ==========================
// STUDENT CART TAB
// ==========================
class StudentCartTab extends StatefulWidget {
  const StudentCartTab({super.key});

  @override
  State<StudentCartTab> createState() => _StudentCartTabState();
}

class _StudentCartTabState extends State<StudentCartTab> {
  final CartService _cartService = CartService();
  String _deliveryAddress = "Shaheed Hall, Room 201";
  String _orderNote = '';
  String _paymentMethod = "Cash on Delivery";
  bool _isPlacingOrder = false;

  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // ==========================
  // CALCULATE TOTALS
  // ==========================
  double _calculateSubtotal(List<CartItem> items) {
    return items.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  double _calculateTotal(List<CartItem> items) {
    const deliveryFee = 30.0;
    const packagingFee = 10.0;
    return _calculateSubtotal(items) + deliveryFee + packagingFee;
  }

  int _totalItems(List<CartItem> items) {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  // ==========================
  // PLACE ORDER (FIXED - Stay on Same Page)
  // ==========================
  Future<void> _placeOrder(List<CartItem> items) async {
    if (_isPlacingOrder) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showSnackBar(context, 'Please login first');
        return;
      }

      if (items.isEmpty) {
        _showSnackBar(context, 'Your cart is empty');
        return;
      }

      final vendorId = items.first.restaurantId;
      if (vendorId.isEmpty) {
        _showSnackBar(context, 'No vendor found in cart');
        return;
      }

      setState(() {
        _isPlacingOrder = true;
      });

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Placing your order...'),
                ],
              ),
            ),
          ),
        ),
      );

      // Get user data
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDoc.data() as Map<String, dynamic>? ?? {};
      final total = _calculateTotal(items);

      // Create order
      await FirebaseFirestore.instance.collection('orders').add({
        'vendorId': vendorId,
        'customerId': user.uid,
        'customerName': userData['fullName'] ?? 'Customer',
        'customerPhone': userData['phone'] ?? '',
        'deliveryAddress': _deliveryAddress,
        'totalAmount': total.toStringAsFixed(0),
        'status': 'Pending',
        'paymentMethod': _paymentMethod,
        'orderNote': _orderNote,
        'items': items
            .map((item) => ({
                  'name': item.name,
                  'quantity': item.quantity,
                  'price': item.price,
                  'image': item.image,
                }))
            .toList(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Order placed successfully!');

      // Clear cart
      await _cartService.clearCart();

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
      }

      setState(() {
        _isPlacingOrder = false;
      });

      // ✅ Show success message
      _showSnackBar(context, '✅ Order placed successfully!');

      // ✅ Stay on same page - No navigation
      // Cart will be empty automatically via StreamBuilder
    } catch (e) {
      print('❌ Error placing order: $e');
      if (mounted) {
        Navigator.pop(context);
      }
      setState(() {
        _isPlacingOrder = false;
      });
      _showSnackBar(context, '❌ Failed to place order: $e');
    }
  }

  // ==========================
  // DIALOGS
  // ==========================
  void _showClearCartDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("Clear Cart"),
          content: const Text(
              "Are you sure you want to remove all items from your cart?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                await _cartService.clearCart();
                if (mounted) {
                  Navigator.pop(dialogContext);
                }
                _showSnackBar(context, "Cart Cleared");
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text("Clear"),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteItemDialog(
      BuildContext context, String itemId, String itemName) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("Remove Item"),
          content:
              Text("Are you sure you want to remove $itemName from your cart?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                await _cartService.removeFromCart(itemId);
                if (mounted) {
                  Navigator.pop(dialogContext);
                }
                _showSnackBar(context, "$itemName removed from cart");
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text("Remove"),
            ),
          ],
        );
      },
    );
  }

  void _showAddressChangeDialog(BuildContext context) {
    final TextEditingController addressController =
        TextEditingController(text: _deliveryAddress);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Change Delivery Address"),
          content: TextField(
            controller: addressController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: "Enter your delivery address",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _deliveryAddress = addressController.text.trim();
                });
                Navigator.pop(context);
                _showSnackBar(context, "Address updated");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xffFF5A1F),
              ),
              child: const Text("Update"),
            ),
          ],
        );
      },
    );
  }

  // ==========================
  // SHOW SNACKBAR
  // ==========================
  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            message.contains('✅') ? Colors.green : const Color(0xffFF5A1F),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 20.0);
    final appBarTitleSize = isSmallScreen ? 26.0 : (isTablet ? 30.0 : 34.0);
    final appBarActionSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final addressCardPadding = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final addressIconSize = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 30.0);
    final addressTitleSize = isSmallScreen ? 10.0 : (isTablet ? 11.0 : 12.0);
    final addressTextSize = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final changeButtonSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final restaurantNameSize = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final restaurantInfoSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final itemImageSize = isSmallScreen ? 70.0 : (isTablet ? 80.0 : 90.0);
    final itemTitleSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final itemPriceSize = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 24.0);
    final sectionTitleSize = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 24.0);
    final billTitleSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final totalPaySize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 34.0);
    final buttonHeight = isSmallScreen ? 50.0 : (isTablet ? 55.0 : 60.0);
    final buttonFontSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);

    return Scaffold(
      backgroundColor: const Color(0xffF7F7F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Text(
          "My Cart",
          style: TextStyle(
            color: Colors.black,
            fontSize: appBarTitleSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: () => _showClearCartDialog(context),
            child: Padding(
              padding: EdgeInsets.only(right: padding),
              child: Center(
                child: Text(
                  "Clear Cart",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: appBarActionSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<CartItem>>(
        stream: _cartService.getCartItems(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 60),
                  const SizedBox(height: 16),
                  Text(
                    "Error loading cart",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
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
                  Text("Loading your cart..."),
                ],
              ),
            );
          }

          final items = snapshot.data ?? [];
          final subtotal = _calculateSubtotal(items);
          final total = _calculateTotal(items);
          final totalItemCount = _totalItems(items);

          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Address Card
                Container(
                  padding: EdgeInsets.all(addressCardPadding),
                  decoration: BoxDecoration(
                    color: const Color(0xffFFF6E8),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.orange.shade100),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: const Color(0xff8B4513),
                        size: addressIconSize,
                      ),
                      SizedBox(width: spacingMedium),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "DELIVERING TO:",
                              style: TextStyle(
                                color: const Color(0xff8B4513),
                                letterSpacing: 1,
                                fontWeight: FontWeight.w500,
                                fontSize: addressTitleSize,
                              ),
                            ),
                            SizedBox(height: spacingSmall),
                            Text(
                              _deliveryAddress,
                              style: TextStyle(
                                fontSize: addressTextSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _showAddressChangeDialog(context),
                        child: Text(
                          "Change",
                          style: TextStyle(
                            color: const Color(0xffFF5A1F),
                            fontSize: changeButtonSize,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: spacingLarge),

                /// Restaurant Info (if items exist)
                if (items.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items.first.restaurantName,
                              style: TextStyle(
                                fontSize: restaurantNameSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: spacingSmall),
                            Row(
                              children: [
                                Icon(Icons.navigation_outlined,
                                    size: restaurantInfoSize - 2),
                                SizedBox(width: spacingSmall - 4),
                                Text(
                                  "500m from campus",
                                  style:
                                      TextStyle(fontSize: restaurantInfoSize),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: items.first.image.isNotEmpty
                            ? Image.network(
                                items.first.image,
                                width: itemImageSize - 20,
                                height: itemImageSize - 20,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: itemImageSize - 20,
                                    height: itemImageSize - 20,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.fastfood,
                                        color: Colors.grey),
                                  );
                                },
                              )
                            : Container(
                                width: itemImageSize - 20,
                                height: itemImageSize - 20,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.fastfood,
                                    color: Colors.grey),
                              ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingLarge),

                  /// Cart Items
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _cartItemCard(
                          item: item,
                          isSmallScreen: isSmallScreen,
                          itemImageSize: itemImageSize,
                          itemTitleSize: itemTitleSize,
                          itemPriceSize: itemPriceSize,
                          spacingSmall: spacingSmall,
                          onAdd: () async {
                            await _cartService.updateQuantity(
                                item.id, item.quantity + 1);
                          },
                          onRemove: () async {
                            if (item.quantity > 1) {
                              await _cartService.updateQuantity(
                                  item.id, item.quantity - 1);
                            }
                          },
                          onDelete: () {
                            _showDeleteItemDialog(context, item.id, item.name);
                          },
                        ),
                      )),

                  SizedBox(height: spacingLarge),

                  /// Coupon
                  GestureDetector(
                    onTap: () {
                      _showSnackBar(context, "Apply Coupon - Coming Soon");
                    },
                    child: Container(
                      padding: EdgeInsets.all(spacingMedium),
                      decoration: BoxDecoration(
                        color: const Color(0xffEAF8F2),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.teal, width: 2),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.local_offer_outlined,
                              color: Colors.teal, size: sectionTitleSize),
                          SizedBox(width: spacingMedium),
                          Expanded(
                            child: Text(
                              "Apply Coupon / Voucher",
                              style: TextStyle(
                                fontSize: sectionTitleSize - 2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right, size: sectionTitleSize),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: spacingLarge),

                  /// Order Notes
                  Text(
                    "Order Notes",
                    style: TextStyle(
                      fontSize: sectionTitleSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: spacingMedium),
                  TextField(
                    controller: _noteController,
                    maxLines: 3,
                    onChanged: (value) {
                      _orderNote = value;
                    },
                    decoration: InputDecoration(
                      hintText: "e.g. Please make it extra spicy!",
                      hintStyle: TextStyle(fontSize: restaurantInfoSize - 2),
                      filled: true,
                      fillColor: const Color(0xffF0F2F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.all(spacingMedium),
                    ),
                  ),
                  SizedBox(height: spacingLarge * 1.5),

                  /// Bill Details
                  Text(
                    "BILL DETAILS",
                    style: TextStyle(
                      color: Colors.grey,
                      letterSpacing: 2,
                      fontSize: billTitleSize,
                    ),
                  ),
                  SizedBox(height: spacingLarge),

                  _billRow(
                    "Subtotal ($totalItemCount items)",
                    "৳${subtotal.toStringAsFixed(0)}",
                    billTitleSize,
                  ),
                  _billRow("Delivery fee", "৳30", billTitleSize),
                  _billRow("Packaging fee", "৳10", billTitleSize),
                  Divider(height: spacingLarge * 1.5),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Total to Pay",
                        style: TextStyle(
                          fontSize: billTitleSize + 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        "৳${total.toStringAsFixed(0)}",
                        style: TextStyle(
                          color: const Color(0xffFF5A1F),
                          fontSize: totalPaySize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingLarge),

                  /// Payment Method
                  Text(
                    "Payment Method",
                    style: TextStyle(
                      fontSize: sectionTitleSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: spacingMedium),

                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _paymentMethod = "Cash on Delivery";
                      });
                      _showSnackBar(context, "Cash on Delivery Selected");
                    },
                    child: Container(
                      padding: EdgeInsets.all(spacingMedium),
                      decoration: BoxDecoration(
                        color: _paymentMethod == "Cash on Delivery"
                            ? Colors.orange.shade50
                            : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _paymentMethod == "Cash on Delivery"
                              ? Colors.deepOrange
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.payments_outlined,
                            size: sectionTitleSize + 6,
                            color: Colors.brown,
                          ),
                          SizedBox(width: spacingMedium),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Cash on Delivery",
                                  style: TextStyle(
                                    fontSize: sectionTitleSize - 2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  "Pay with cash when food arrives",
                                  style: TextStyle(
                                      fontSize: restaurantInfoSize - 2),
                                ),
                              ],
                            ),
                          ),
                          Radio(
                            value: "Cash on Delivery",
                            groupValue: _paymentMethod,
                            onChanged: (value) {
                              setState(() {
                                _paymentMethod = value.toString();
                              });
                            },
                            activeColor: const Color(0xffFF5A1F),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: spacingLarge * 2),
                ],

                /// Empty Cart
                if (items.isEmpty)
                  Center(
                    child: Padding(
                      padding: EdgeInsets.all(spacingLarge * 2),
                      child: Column(
                        children: [
                          Icon(Icons.shopping_cart_outlined,
                              size: itemImageSize + 10, color: Colors.grey),
                          SizedBox(height: spacingMedium),
                          Text(
                            "Your cart is empty",
                            style: TextStyle(
                                fontSize: restaurantNameSize,
                                fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: spacingSmall),
                          Text(
                            "Add items from restaurants to get started",
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: restaurantInfoSize - 2,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: StreamBuilder<List<CartItem>>(
        stream: _cartService.getCartItems(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const SizedBox.shrink();
          }

          final items = snapshot.data!;
          final total = _calculateTotal(items);

          return Container(
            padding: EdgeInsets.all(padding),
            color: Colors.white,
            child: SizedBox(
              height: buttonHeight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isPlacingOrder ? Colors.grey : const Color(0xffFF5A1F),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: _isPlacingOrder ? null : () => _placeOrder(items),
                child: _isPlacingOrder
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        "Place Order • ৳${total.toStringAsFixed(0)}",
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================
  // CART ITEM CARD
  // ==========================
  Widget _cartItemCard({
    required CartItem item,
    required bool isSmallScreen,
    required double itemImageSize,
    required double itemTitleSize,
    required double itemPriceSize,
    required double spacingSmall,
    required VoidCallback onAdd,
    required VoidCallback onRemove,
    required VoidCallback onDelete,
  }) {
    return Container(
      padding: EdgeInsets.all(spacingSmall + 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: item.image.isNotEmpty
                ? Image.network(
                    item.image,
                    width: itemImageSize,
                    height: itemImageSize,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: itemImageSize,
                        height: itemImageSize,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.fastfood,
                            size: 40, color: Colors.grey),
                      );
                    },
                  )
                : Container(
                    width: itemImageSize,
                    height: itemImageSize,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.fastfood,
                        size: 40, color: Colors.grey),
                  ),
          ),
          SizedBox(width: spacingSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: itemTitleSize,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: spacingSmall - 4),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: spacingSmall - 2,
                      color: item.isVeg ? Colors.green : Colors.red,
                    ),
                    SizedBox(width: spacingSmall - 4),
                    Text(
                      item.isVeg ? "Veg" : "Non-veg",
                      style: TextStyle(fontSize: itemTitleSize - 6),
                    ),
                  ],
                ),
                SizedBox(height: spacingSmall - 4),
                Text(
                  "৳${item.price.toStringAsFixed(0)}",
                  style: TextStyle(
                    fontSize: itemPriceSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, size: itemTitleSize - 4),
                color: Colors.red.shade300,
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onRemove,
                      icon: Icon(
                        Icons.remove,
                        color: Colors.green,
                        size: itemTitleSize - 6,
                      ),
                    ),
                    Text(
                      item.quantity.toString(),
                      style: TextStyle(fontSize: itemTitleSize - 2),
                    ),
                    IconButton(
                      onPressed: onAdd,
                      icon: Icon(
                        Icons.add_circle,
                        color: const Color(0xffFF5A1F),
                        size: itemTitleSize - 2,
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

  // ==========================
  // BILL ROW
  // ==========================
  Widget _billRow(String title, String value, double billTitleSize) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: billTitleSize - 2),
          ),
          Text(
            value,
            style: TextStyle(fontSize: billTitleSize - 2),
          ),
        ],
      ),
    );
  }
}
