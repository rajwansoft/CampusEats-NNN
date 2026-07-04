import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'order_tracking_page.dart';

class StudentOrdersTab extends StatefulWidget {
  const StudentOrdersTab({super.key});

  @override
  State<StudentOrdersTab> createState() => _StudentOrdersTabState();
}

class _StudentOrdersTabState extends State<StudentOrdersTab> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _selectedTab = "Active";
  bool _isLoading = true;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      QuerySnapshot snapshot = await _firestore
          .collection('orders')
          .where('customerId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .get();

      List<Map<String, dynamic>> tempOrders = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final status = data['status'] ?? 'Pending';

        tempOrders.add({
          'id': doc.id,
          'orderId': data['orderId'] ?? '#${doc.id.substring(0, 6)}',
          'restaurantName':
              data['vendorName'] ?? data['restaurantName'] ?? 'Restaurant',
          'time': _getTimeAgo(data['createdAt'] as Timestamp?),
          'status': status,
          'statusColor': _getStatusColor(status),
          'statusBgColor': _getStatusBgColor(status),
          'items': _getItemsText(data['items'] ?? []),
          'total': data['totalAmount']?.toString() ?? '0',
          'imageUrl': _getFirstItemImage(data['items'] ?? []),
        });
      }

      setState(() {
        _orders = tempOrders;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading orders: $e');
      setState(() {
        _isLoading = false;
      });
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

  String _getItemsText(List<dynamic> items) {
    if (items.isEmpty) return 'No items';
    if (items.length == 1) {
      final item = items[0];
      return '${item['quantity'] ?? 1}x ${item['name'] ?? 'Item'}';
    }
    final firstItem = items[0];
    return '${items.length} items: ${firstItem['name'] ?? 'Item'}${items.length > 1 ? ' +${items.length - 1} more' : ''}';
  }

  String _getFirstItemImage(List<dynamic> items) {
    if (items.isEmpty) return '';
    final item = items[0];
    return item['image'] ??
        'https://images.unsplash.com/photo-1563379091339-03246963d29b?w=500';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return const Color(0xFFE67E22);
      case 'Accepted':
        return const Color(0xFF7A3CC7);
      case 'Ready':
        return const Color(0xFF27AE60);
      case 'Completed':
        return const Color(0xFF2196F3);
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'Pending':
        return const Color(0xFFFDEBD0);
      case 'Accepted':
        return const Color(0xFFEBDCFB);
      case 'Ready':
        return const Color(0xFFD5F5E3);
      case 'Completed':
        return const Color(0xFFD6EAF8);
      case 'Rejected':
        return Colors.red.shade50;
      default:
        return Colors.grey.shade100;
    }
  }

  List<Map<String, dynamic>> get _filteredOrders {
    if (_selectedTab == "Active") {
      return _orders
          .where((order) =>
              order['status'] != 'Completed' && order['status'] != 'Rejected')
          .toList();
    } else {
      return _orders
          .where((order) =>
              order['status'] == 'Completed' || order['status'] == 'Rejected')
          .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    final double horizontalPadding = isMobile ? 20 : (isTablet ? 40 : 60);
    final double cardWidth =
        isMobile ? double.infinity : (isTablet ? 600 : 800);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F8),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading your orders...'),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadOrders,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: isTablet
                            ? 800
                            : (isMobile ? double.infinity : 1000),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // HEADER
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                              vertical: 20,
                            ),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    "My Orders",
                                    style: TextStyle(
                                      fontSize:
                                          isMobile ? 26 : (isTablet ? 32 : 36),
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0D6B3F),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  width: isMobile ? 50 : (isTablet ? 60 : 70),
                                  height: isMobile ? 50 : (isTablet ? 60 : 70),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEAEAEA),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.person_outline,
                                    color: Colors.grey,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Divider(height: 1, thickness: 1),

                          // TABS
                          SizedBox(
                            height: isMobile ? 65 : 80,
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedTab = "Active";
                                      });
                                    },
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          "Active",
                                          style: TextStyle(
                                            fontSize: isMobile
                                                ? 18
                                                : (isTablet ? 20 : 22),
                                            fontWeight: FontWeight.w700,
                                            color: _selectedTab == "Active"
                                                ? const Color(0xFF7A573F)
                                                : Colors.grey,
                                          ),
                                        ),
                                        SizedBox(height: isMobile ? 15 : 20),
                                        Container(
                                          width: isMobile ? 120 : 150,
                                          height: isMobile ? 4 : 5,
                                          decoration: BoxDecoration(
                                            color: _selectedTab == "Active"
                                                ? Colors.deepOrange
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedTab = "Past";
                                      });
                                    },
                                    child: Center(
                                      child: Text(
                                        "Past",
                                        style: TextStyle(
                                          fontSize: isMobile
                                              ? 18
                                              : (isTablet ? 20 : 22),
                                          fontWeight: FontWeight.w600,
                                          color: _selectedTab == "Past"
                                              ? const Color(0xFF7A573F)
                                              : Colors.black54,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Divider(height: 1, thickness: 1),

                          const SizedBox(height: 35),

                          // TITLE
                          Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding),
                            child: Text(
                              _selectedTab == "Active"
                                  ? "Active Orders"
                                  : "Past Orders",
                              style: TextStyle(
                                fontSize: isMobile ? 22 : (isTablet ? 26 : 28),
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF3B3B3B),
                              ),
                            ),
                          ),

                          const SizedBox(height: 25),

                          // ORDER LIST
                          if (_filteredOrders.isEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              width: double.infinity,
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 80,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _selectedTab == "Active"
                                        ? "No active orders"
                                        : "No past orders",
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _selectedTab == "Active"
                                        ? "Your active orders will appear here"
                                        : "Your past orders will appear here",
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ..._filteredOrders.map((order) => Padding(
                                  padding: EdgeInsets.only(
                                      bottom: isMobile ? 20 : 25),
                                  child: _buildOrderCard(
                                    order: order,
                                    isMobile: isMobile,
                                    isTablet: isTablet,
                                    horizontalPadding: horizontalPadding,
                                    cardWidth: cardWidth,
                                  ),
                                )),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  // ==========================
  // BUILD ORDER CARD (FIXED)
  // ==========================
  Widget _buildOrderCard({
    required Map<String, dynamic> order,
    required bool isMobile,
    required bool isTablet,
    required double horizontalPadding,
    required double cardWidth,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: Container(
          width: cardWidth,
          padding: EdgeInsets.all(isMobile ? 20 : (isTablet ? 25 : 30)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(isMobile ? 22 : (isTablet ? 24 : 26)),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              // TOP SECTION
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(isMobile ? 15 : 18),
                    child: order['imageUrl'].isNotEmpty
                        ? Image.network(
                            order['imageUrl'],
                            width: isMobile ? 58 : (isTablet ? 70 : 80),
                            height: isMobile ? 58 : (isTablet ? 70 : 80),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: isMobile ? 58 : (isTablet ? 70 : 80),
                                height: isMobile ? 58 : (isTablet ? 70 : 80),
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.restaurant,
                                    size: 30, color: Colors.grey),
                              );
                            },
                          )
                        : Container(
                            width: isMobile ? 58 : (isTablet ? 70 : 80),
                            height: isMobile ? 58 : (isTablet ? 70 : 80),
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.restaurant,
                                size: 30, color: Colors.grey),
                          ),
                  ),
                  SizedBox(width: isMobile ? 15 : 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order['restaurantName'],
                          style: TextStyle(
                            fontSize: isMobile ? 18 : (isTablet ? 20 : 22),
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2C3E50),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: isMobile ? 4 : 6),
                        Text(
                          "Order ${order['orderId']} • ${order['time']}",
                          style: TextStyle(
                            fontSize: isMobile ? 12 : (isTablet ? 13 : 14),
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 12 : (isTablet ? 14 : 16),
                      vertical: isMobile ? 8 : (isTablet ? 10 : 12),
                    ),
                    decoration: BoxDecoration(
                      color: order['statusBgColor'],
                      borderRadius: BorderRadius.circular(isMobile ? 20 : 22),
                    ),
                    child: Text(
                      order['status'].toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isMobile ? 10 : (isTablet ? 11 : 12),
                        fontWeight: FontWeight.w600,
                        color: order['statusColor'],
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: isMobile ? 18 : 22),

              Divider(color: Colors.grey.shade200, height: 1),

              SizedBox(height: isMobile ? 14 : 18),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  order['items'],
                  style: TextStyle(
                    fontSize: isMobile ? 14 : (isTablet ? 15 : 16),
                    color: const Color(0xFF555555),
                  ),
                ),
              ),

              SizedBox(height: isMobile ? 10 : 12),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Total ৳${order['total']}",
                  style: TextStyle(
                    fontSize: isMobile ? 18 : (isTablet ? 20 : 22),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0D6B3F),
                  ),
                ),
              ),

              SizedBox(height: isMobile ? 15 : 18),

              Divider(color: Colors.grey.shade200, height: 1),

              SizedBox(height: isMobile ? 15 : 18),

              // TRACK BUTTON
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OrderTrackingPage(
                          orderId: order['orderId'],
                          restaurantName: order['restaurantName'],
                          orderStatus: order['status'],
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(isMobile ? 18 : 20),
                  child: Container(
                    height: isMobile ? 56 : (isTablet ? 64 : 70),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.deepOrange,
                        width: isMobile ? 2 : 2.5,
                      ),
                      borderRadius: BorderRadius.circular(isMobile ? 18 : 20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.gps_fixed,
                          color: Colors.deepOrange,
                          size: isMobile ? 22 : (isTablet ? 24 : 26),
                        ),
                        SizedBox(width: isMobile ? 8 : 10),
                        Text(
                          "Track Order",
                          style: TextStyle(
                            fontSize: isMobile ? 16 : (isTablet ? 18 : 20),
                            fontWeight: FontWeight.w700,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
