import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VendorDashboardTab extends StatefulWidget {
  const VendorDashboardTab({super.key});

  @override
  State<VendorDashboardTab> createState() => _VendorDashboardTabState();
}

class _VendorDashboardTabState extends State<VendorDashboardTab> {
  bool storeOpen = true;
  String selectedFilter = "All Orders";
  bool isLoading = true;

  // Dynamic data from Firebase
  String vendorName = "";
  String todayOrders = "0";
  String todayEarnings = "0";
  String rating = "0";
  String reviews = "0";
  int pendingOrdersCount = 0;
  List<Map<String, dynamic>> ordersList = [];
  String vendorId = "";

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadVendorData();
    _loadOrders();
  }

  Future<void> _loadVendorData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      User? currentUser = _auth.currentUser;

      if (currentUser != null) {
        vendorId = currentUser.uid;

        DocumentSnapshot vendorDoc =
            await _firestore.collection('vendors').doc(currentUser.uid).get();

        if (vendorDoc.exists && mounted) {
          final data = vendorDoc.data() as Map<String, dynamic>;

          setState(() {
            vendorName = data['shopName'] ??
                data['restaurantName'] ??
                data['fullName'] ??
                currentUser.displayName ??
                "Restaurant";
            todayOrders = data['todayOrders']?.toString() ?? "0";
            todayEarnings = data['todayEarning']?.toString() ?? "0";
            rating = data['rating']?.toString() ?? "0";
            reviews = data['reviews']?.toString() ?? "0";
            storeOpen = data['storeOpen'] ?? true;
            isLoading = false;
          });
        } else {
          DocumentSnapshot userDoc =
              await _firestore.collection('users').doc(currentUser.uid).get();

          if (userDoc.exists && mounted) {
            final data = userDoc.data() as Map<String, dynamic>;
            setState(() {
              vendorName = data['fullName'] ??
                  data['name'] ??
                  currentUser.displayName ??
                  "Restaurant";
              isLoading = false;
            });
          } else if (mounted) {
            setState(() {
              vendorName = currentUser.displayName ?? "Restaurant";
              isLoading = false;
            });
          }
        }
      } else if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error loading vendor data: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // ==========================
  // LOAD ORDERS (FIXED)
  // ==========================
  Future<void> _loadOrders() async {
    try {
      print('🔍 Loading orders for vendor: $vendorId');

      if (vendorId.isEmpty) {
        print('❌ Vendor ID is empty');
        if (mounted) {
          setState(() {
            ordersList = [];
            pendingOrdersCount = 0;
          });
        }
        return;
      }

      // Get all orders for this vendor
      QuerySnapshot ordersSnapshot = await _firestore
          .collection('orders')
          .where('vendorId', isEqualTo: vendorId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      print('📦 Orders found: ${ordersSnapshot.docs.length}');

      if (mounted) {
        List<Map<String, dynamic>> tempOrders = [];
        int pending = 0;

        for (var doc in ordersSnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data['status'] ?? "Pending";
          print('📄 Order: ${doc.id} - Status: $status');

          tempOrders.add({
            'id': doc.id,
            'orderId': data['orderId'] ?? '#${doc.id.substring(0, 6)}',
            'amount': data['totalAmount']?.toString() ?? "0",
            'customerName': data['customerName'] ?? "Customer",
            'address': data['deliveryAddress'] ?? "No address",
            'items': data['items'] ?? [],
            'status': status,
            'createdAt': data['createdAt'],
          });

          if (status == "Pending") {
            pending++;
          }
        }

        setState(() {
          ordersList = tempOrders;
          pendingOrdersCount = pending;
        });
      }
    } catch (e) {
      print('❌ Error loading orders: $e');
      if (mounted) {
        setState(() {
          ordersList = [];
          pendingOrdersCount = 0;
        });
      }
    }
  }

  // ==========================
  // GET FILTERED ORDERS (FIXED)
  // ==========================
  List<Map<String, dynamic>> get _filteredOrders {
    if (selectedFilter == "All Orders") {
      return ordersList;
    } else {
      return ordersList
          .where((order) => order['status'] == selectedFilter)
          .toList();
    }
  }

  // ==========================
  // GET STATUS COUNT
  // ==========================
  int _getStatusCount(String status) {
    if (status == "All Orders") {
      return ordersList.length;
    } else {
      return ordersList.where((order) => order['status'] == status).length;
    }
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showSnackBar("Order $newStatus");
      await _loadOrders();
      await _loadVendorData();
    } catch (e) {
      _showSnackBar("Failed to update order: $e");
    }
  }

  Future<void> _updateStoreStatus(bool value) async {
    setState(() {
      storeOpen = value;
    });

    try {
      DocumentSnapshot vendorDoc =
          await _firestore.collection('vendors').doc(vendorId).get();

      if (vendorDoc.exists) {
        await _firestore.collection('vendors').doc(vendorId).update({
          'storeOpen': value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('vendors').doc(vendorId).set({
          'storeOpen': value,
          'shopName': vendorName,
          'vendorId': vendorId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      _showSnackBar(value ? "✅ Store is now OPEN" : "❌ Store is now CLOSED");
    } catch (e) {
      print('❌ Error updating store status: $e');
      _showSnackBar("Failed to update store status");
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return "Good morning";
    } else if (hour < 17) {
      return "Good afternoon";
    } else {
      return "Good evening";
    }
  }

  String _getTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';

    final now = DateTime.now();
    final difference = now.difference(timestamp.toDate());

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} h ago';
    } else {
      return '${difference.inDays} d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final headerIconSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 36.0);
    final titleSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final subtitleSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final greetingSize = isSmallScreen ? 15.0 : (isTablet ? 17.0 : 19.0);
    final statIconSize = isSmallScreen ? 60.0 : (isTablet ? 70.0 : 80.0);
    final statValueSize = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 32.0);
    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 18.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final spacingLarge = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 32.0);

    const green = Color(0xFF0B7A39);
    const brown = Color(0xFFA35D34);

    final greeting = _getGreeting();
    final displayName = vendorName.isNotEmpty ? vendorName : "Restaurant";

    // ✅ Get filtered orders
    final filteredOrders = _filteredOrders;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: green,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Loading your dashboard...",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: subtitleSize,
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: () async {
                  await _loadOrders();
                  await _loadVendorData();
                },
                color: green,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: padding,
                    vertical: spacingSmall,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ==========================
                      // HEADER
                      // ==========================
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingSmall,
                          vertical: spacingSmall,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: headerIconSize,
                              height: headerIconSize,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [brown, brown.withOpacity(0.8)],
                                ),
                                borderRadius:
                                    BorderRadius.circular(headerIconSize / 1.8),
                              ),
                              child: Icon(
                                Icons.storefront,
                                color: Colors.white,
                                size: headerIconSize / 2,
                              ),
                            ),
                            SizedBox(width: spacingSmall),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "CampusEats",
                                    style: TextStyle(
                                      fontSize: titleSize,
                                      fontWeight: FontWeight.w700,
                                      color: green,
                                    ),
                                  ),
                                  Text(
                                    "Vendor Dashboard",
                                    style: TextStyle(
                                      fontSize: subtitleSize - 2,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Stack(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    _showSnackBar("Notifications");
                                  },
                                  icon: Icon(
                                    Icons.notifications_outlined,
                                    size: headerIconSize - 4,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                if (pendingOrdersCount > 0)
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Text(
                                        '$pendingOrdersCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingMedium),

                      // ==========================
                      // GREETING
                      // ==========================
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingSmall,
                          vertical: spacingSmall + 4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "$greeting 👋 $displayName",
                              style: TextStyle(
                                fontSize: greetingSize,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: spacingSmall - 4),
                            Text(
                              _getCurrentDate(),
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: subtitleSize - 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingMedium),

                      // ==========================
                      // STORE STATUS
                      // ==========================
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingMedium,
                          vertical: spacingSmall,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: storeOpen
                                ? [green, green.withOpacity(0.8)]
                                : [Colors.grey.shade600, Colors.grey.shade400],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              storeOpen
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                              color: Colors.white,
                              size: subtitleSize + 4,
                            ),
                            SizedBox(width: spacingSmall),
                            Text(
                              storeOpen ? "Store Open" : "Store Closed",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: subtitleSize + 2,
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: storeOpen,
                              activeColor: Colors.white,
                              activeTrackColor: green,
                              inactiveTrackColor: Colors.grey.shade300,
                              onChanged: (v) {
                                _updateStoreStatus(v);
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingLarge),

                      // ==========================
                      // STATS CARDS
                      // ==========================
                      Row(
                        children: [
                          Expanded(
                            child: _statCard(
                              icon: Icons.receipt_long_outlined,
                              iconBg: const Color(0xFFE8F5E9),
                              title: "Today's Orders",
                              value: todayOrders,
                              color: green,
                              statIconSize: statIconSize,
                              statValueSize: statValueSize,
                              subtitleSize: subtitleSize,
                            ),
                          ),
                          SizedBox(width: spacingSmall),
                          Expanded(
                            child: _statCard(
                              icon: Icons.account_balance_wallet_outlined,
                              iconBg: const Color(0xFFFFF3E0),
                              title: "Earnings",
                              value: "৳$todayEarnings",
                              color: Colors.orange.shade700,
                              statIconSize: statIconSize,
                              statValueSize: statValueSize,
                              subtitleSize: subtitleSize,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacingSmall),
                      Row(
                        children: [
                          Expanded(
                            child: _statCard(
                              icon: Icons.star_border,
                              iconBg: const Color(0xFFFFF8E1),
                              title: "Rating",
                              value: rating,
                              color: Colors.amber.shade700,
                              statIconSize: statIconSize,
                              statValueSize: statValueSize,
                              subtitleSize: subtitleSize,
                            ),
                          ),
                          SizedBox(width: spacingSmall),
                          Expanded(
                            child: _statCard(
                              icon: Icons.people_outline,
                              iconBg: const Color(0xFFE3F2FD),
                              title: "Reviews",
                              value: reviews,
                              color: Colors.blue.shade700,
                              statIconSize: statIconSize,
                              statValueSize: statValueSize,
                              subtitleSize: subtitleSize,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacingLarge),

                      // ==========================
                      // ACTION BUTTONS
                      // ==========================
                      Wrap(
                        spacing: spacingSmall,
                        runSpacing: spacingSmall,
                        children: [
                          _actionButton(
                            icon: Icons.add_circle_outline,
                            label: "Add Food",
                            color: brown,
                            onTap: () {
                              _showSnackBar("Add New Food - Coming Soon");
                            },
                            isSmallScreen: isSmallScreen,
                            subtitleSize: subtitleSize,
                            spacingSmall: spacingSmall,
                          ),
                          _actionButton(
                            icon: Icons.list_alt,
                            label: "All Orders",
                            color: Colors.blue.shade700,
                            onTap: () {
                              _showSnackBar("View All Orders");
                            },
                            isSmallScreen: isSmallScreen,
                            subtitleSize: subtitleSize,
                            spacingSmall: spacingSmall,
                          ),
                          _actionButton(
                            icon: Icons.bar_chart,
                            label: "Earnings",
                            color: Colors.orange.shade700,
                            onTap: () {
                              _showSnackBar("Earnings Report - Coming Soon");
                            },
                            isSmallScreen: isSmallScreen,
                            subtitleSize: subtitleSize,
                            spacingSmall: spacingSmall,
                          ),
                        ],
                      ),
                      SizedBox(height: spacingLarge),

                      // ==========================
                      // TABS
                      // ==========================
                      Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _tabButton(
                              label: "Orders",
                              isSelected: selectedFilter == "All Orders",
                              onTap: () {
                                setState(() {
                                  selectedFilter = "All Orders";
                                });
                              },
                              subtitleSize: subtitleSize,
                              brown: brown,
                            ),
                            _tabButton(
                              label: "Menu",
                              isSelected: selectedFilter == "Menu",
                              onTap: () {
                                setState(() {
                                  selectedFilter = "Menu";
                                });
                              },
                              subtitleSize: subtitleSize,
                              brown: brown,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingLarge),

                      // ==========================
                      // FILTER CHIPS (Dynamic Count)
                      // ==========================
                      if (selectedFilter != "Menu") ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _filterChip(
                                  "All Orders (${_getStatusCount("All Orders")})",
                                  selectedFilter == "All Orders",
                                  isSmallScreen,
                                  subtitleSize),
                              _filterChip(
                                  "Pending (${_getStatusCount("Pending")})",
                                  selectedFilter == "Pending",
                                  isSmallScreen,
                                  subtitleSize),
                              _filterChip(
                                  "Accepted (${_getStatusCount("Accepted")})",
                                  selectedFilter == "Accepted",
                                  isSmallScreen,
                                  subtitleSize),
                              _filterChip(
                                  "Ready (${_getStatusCount("Ready")})",
                                  selectedFilter == "Ready",
                                  isSmallScreen,
                                  subtitleSize),
                              _filterChip(
                                  "Completed (${_getStatusCount("Completed")})",
                                  selectedFilter == "Completed",
                                  isSmallScreen,
                                  subtitleSize),
                            ],
                          ),
                        ),
                        SizedBox(height: spacingLarge),

                        // ==========================
                        // ALERT BOX (New Orders)
                        // ==========================
                        if (pendingOrdersCount > 0)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: EdgeInsets.all(spacingMedium),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFFFF4EA),
                                  const Color(0xFFFFE8D6),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFFD7B5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.notifications_active_outlined,
                                    color: Colors.orange.shade700,
                                    size: subtitleSize + 6,
                                  ),
                                ),
                                SizedBox(width: spacingSmall),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "$pendingOrdersCount New Orders",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: subtitleSize + 2,
                                          color: Colors.orange.shade900,
                                        ),
                                      ),
                                      Text(
                                        "Click Accept to confirm orders",
                                        style: TextStyle(
                                          fontSize: subtitleSize - 2,
                                          color: Colors.orange.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (pendingOrdersCount > 0)
                          SizedBox(height: spacingLarge),

                        // ==========================
                        // ORDER CARDS (Filtered)
                        // ==========================
                        if (filteredOrders.isEmpty)
                          Container(
                            padding: EdgeInsets.all(spacingLarge * 2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "No ${selectedFilter == "All Orders" ? "" : selectedFilter.toLowerCase()} orders",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Orders will appear here",
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: subtitleSize,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...filteredOrders.map((order) => Padding(
                                padding: EdgeInsets.only(bottom: spacingMedium),
                                child: _orderCard(
                                  orderId: order['orderId'],
                                  amount: "৳${order['amount']}",
                                  customer: order['customerName'],
                                  address: order['address'],
                                  items: order['items'],
                                  status: order['status'],
                                  orderDocId: order['id'],
                                  time: _getTimeAgo(order['createdAt']),
                                  onAccept: () => _updateOrderStatus(
                                      order['id'], "Accepted"),
                                  onReject: () => _updateOrderStatus(
                                      order['id'], "Rejected"),
                                  isSmallScreen: isSmallScreen,
                                  subtitleSize: subtitleSize,
                                  spacingSmall: spacingSmall,
                                  spacingMedium: spacingMedium,
                                ),
                              )),
                      ],

                      // ==========================
                      // MENU MANAGEMENT CONTENT
                      // ==========================
                      if (selectedFilter == "Menu") ...[
                        SizedBox(height: spacingLarge),
                        Container(
                          padding: EdgeInsets.all(spacingLarge),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.restaurant_menu,
                                  size: statIconSize - 12,
                                  color: Colors.grey.shade400,
                                ),
                                SizedBox(height: spacingMedium),
                                Text(
                                  "Menu Management",
                                  style: TextStyle(
                                    fontSize: subtitleSize + 4,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: spacingSmall),
                                Text(
                                  "Your menu items will appear here",
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: subtitleSize,
                                  ),
                                ),
                                SizedBox(height: spacingMedium),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    _showSnackBar("Add New Food - Coming Soon");
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: brown,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                  ),
                                  label: Text(
                                    "Add New Item",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: subtitleSize,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: spacingLarge * 1.5),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ==========================
  // STAT CARD
  // ==========================
  Widget _statCard({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String value,
    required Color color,
    required double statIconSize,
    required double statValueSize,
    required double subtitleSize,
  }) {
    return Container(
      padding: EdgeInsets.all(subtitleSize + 2),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: statIconSize / 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: statValueSize,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: subtitleSize - 2,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================
  // ACTION BUTTON
  // ==========================
  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required bool isSmallScreen,
    required double subtitleSize,
    required double spacingSmall,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 16,
          vertical: isSmallScreen ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: subtitleSize + 2,
            ),
            SizedBox(width: spacingSmall - 4),
            Text(
              label,
              style: TextStyle(
                fontSize: subtitleSize - 1,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================
  // TAB BUTTON
  // ==========================
  Widget _tabButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required double subtitleSize,
    required Color brown,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.symmetric(
            vertical: subtitleSize - 2,
          ),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? brown : Colors.grey.shade600,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: subtitleSize,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================
  // FILTER CHIP (With Dynamic Count)
  // ==========================
  Widget _filterChip(
    String title,
    bool selected,
    bool isSmallScreen,
    double subtitleSize,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          // Extract the filter name from the title (remove count)
          if (title.contains("All Orders")) {
            selectedFilter = "All Orders";
          } else if (title.contains("Pending")) {
            selectedFilter = "Pending";
          } else if (title.contains("Accepted")) {
            selectedFilter = "Accepted";
          } else if (title.contains("Ready")) {
            selectedFilter = "Ready";
          } else if (title.contains("Completed")) {
            selectedFilter = "Completed";
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 16,
          vertical: isSmallScreen ? 6 : 8,
        ),
        margin: EdgeInsets.only(right: isSmallScreen ? 6 : 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0B7A39) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF0B7A39) : Colors.grey.shade300,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0B7A39).withOpacity(0.2),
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
            fontSize: subtitleSize - 1,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ==========================
  // ORDER CARD
  // ==========================
  Widget _orderCard({
    required String orderId,
    required String amount,
    required String customer,
    required String address,
    required List items,
    required String status,
    required String orderDocId,
    required String time,
    required VoidCallback onAccept,
    required VoidCallback onReject,
    required bool isSmallScreen,
    required double subtitleSize,
    required double spacingSmall,
    required double spacingMedium,
  }) {
    final bool isPending = status == "Pending";

    Color statusColor = Colors.grey;
    Color statusBgColor = Colors.grey.shade100;

    switch (status) {
      case 'Pending':
        statusColor = Colors.orange.shade700;
        statusBgColor = Colors.orange.shade50;
        break;
      case 'Accepted':
        statusColor = Colors.green.shade700;
        statusBgColor = Colors.green.shade50;
        break;
      case 'Ready':
        statusColor = Colors.blue.shade700;
        statusBgColor = Colors.blue.shade50;
        break;
      case 'Completed':
        statusColor = Colors.green.shade700;
        statusBgColor = Colors.green.shade50;
        break;
      default:
        statusColor = Colors.grey;
        statusBgColor = Colors.grey.shade100;
    }

    return Container(
      padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade100,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      orderId,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: subtitleSize + 2,
                      ),
                    ),
                    SizedBox(height: spacingSmall - 6),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: subtitleSize - 2,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacingSmall,
                  vertical: spacingSmall - 6,
                ),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: subtitleSize - 2,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: spacingMedium - 4),
          Row(
            children: [
              CircleAvatar(
                radius: subtitleSize,
                backgroundColor: Colors.grey.shade200,
                child: Text(
                  customer.isNotEmpty ? customer[0].toUpperCase() : 'C',
                  style: TextStyle(
                    fontSize: subtitleSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              SizedBox(width: spacingSmall),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: subtitleSize,
                      ),
                    ),
                    Text(
                      address,
                      style: TextStyle(
                        fontSize: subtitleSize - 2,
                        color: Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                amount,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: subtitleSize + 4,
                  color: Colors.green.shade700,
                ),
              ),
            ],
          ),
          SizedBox(height: spacingSmall),
          Wrap(
            spacing: spacingSmall - 4,
            runSpacing: spacingSmall - 4,
            children: items.map((e) {
              final String itemText =
                  e is Map ? "${e['quantity']}x ${e['name']}" : e.toString();
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacingSmall - 2,
                  vertical: spacingSmall - 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  itemText,
                  style: TextStyle(
                    fontSize: subtitleSize - 3,
                    color: Colors.grey.shade700,
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: spacingMedium),
          const Divider(height: 1),
          SizedBox(height: spacingMedium),
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: Size(0, isSmallScreen ? 40 : 45),
                    ),
                    child: Text(
                      "Reject",
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: subtitleSize - 1,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: spacingSmall),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B7A39),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: Size(0, isSmallScreen ? 40 : 45),
                    ),
                    child: Text(
                      "Accept",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: subtitleSize - 1,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else if (status == "Accepted")
            SizedBox(
              width: double.infinity,
              height: isSmallScreen ? 40 : 45,
              child: ElevatedButton(
                onPressed: () => _updateOrderStatus(orderDocId, "Ready"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  "Mark as Ready",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: subtitleSize - 1,
                  ),
                ),
              ),
            )
          else
            Container(
              padding: EdgeInsets.symmetric(vertical: spacingSmall),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      status == "Ready"
                          ? Icons.check_circle
                          : Icons.info_outline,
                      color: status == "Ready" ? Colors.green : Colors.grey,
                      size: subtitleSize + 2,
                    ),
                    SizedBox(width: spacingSmall - 4),
                    Text(
                      status == "Ready" ? "Ready for Pickup" : "Order $status",
                      style: TextStyle(
                        color: status == "Ready" ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.w600,
                        fontSize: subtitleSize,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getCurrentDate() {
    final DateTime now = DateTime.now();
    return "${_getDayName(now.weekday)}, ${now.day} ${_getMonthName(now.month)} ${now.year}";
  }

  String _getDayName(int weekday) {
    const days = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday"
    ];
    return days[weekday - 1];
  }

  String _getMonthName(int month) {
    const months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December"
    ];
    return months[month - 1];
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: message.contains('✅')
            ? Colors.green
            : message.contains('❌')
                ? Colors.red
                : const Color(0xFF0B7A39),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
