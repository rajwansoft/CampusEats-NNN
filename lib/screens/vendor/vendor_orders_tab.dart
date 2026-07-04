import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VendorOrdersTab extends StatefulWidget {
  const VendorOrdersTab({super.key});

  @override
  State<VendorOrdersTab> createState() => _VendorOrdersTabState();
}

class _VendorOrdersTabState extends State<VendorOrdersTab> {
  String selectedTab = "Pending";
  bool isAlertVisible = true;
  bool isLoading = true;

  // Data
  List<Map<String, dynamic>> _orders = [];
  int _totalOrders = 0;
  double _totalEarnings = 0.0;
  int _pendingCount = 0;
  int _acceptedCount = 0;
  int _readyCount = 0;
  int _completedCount = 0;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _vendorId = '';

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  // ==========================
  // LOAD ORDERS
  // ==========================
  Future<void> _loadOrders() async {
    setState(() {
      isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      _vendorId = user.uid;

      QuerySnapshot snapshot = await _firestore
          .collection('orders')
          .where('vendorId', isEqualTo: _vendorId)
          .get();

      print('📦 Total orders found: ${snapshot.docs.length}');

      List<Map<String, dynamic>> tempOrders = [];
      int total = 0;
      double earnings = 0.0;
      int pending = 0;
      int accepted = 0;
      int ready = 0;
      int completed = 0;

      List<QueryDocumentSnapshot> sortedDocs = List.from(snapshot.docs);
      sortedDocs.sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;
        final aTime = aData['createdAt'] as Timestamp?;
        final bTime = bData['createdAt'] as Timestamp?;
        return bTime?.compareTo(aTime ?? Timestamp.now()) ?? 0;
      });

      for (var doc in sortedDocs) {
        final data = doc.data() as Map<String, dynamic>;
        final status = data['status'] ?? 'Pending';
        final amount =
            double.tryParse(data['totalAmount']?.toString() ?? '0') ?? 0;

        tempOrders.add({
          'id': doc.id,
          'orderId': data['orderId'] ?? '#${doc.id.substring(0, 6)}',
          'amount': amount,
          'customerName': data['customerName'] ?? 'Customer',
          'customerPhone': data['customerPhone'] ?? '',
          'address': data['deliveryAddress'] ?? 'No address',
          'items': data['items'] ?? [],
          'status': status,
          'orderNote': data['orderNote'] ?? '',
          'createdAt': data['createdAt'],
          'paymentMethod': data['paymentMethod'] ?? 'Cash on Delivery',
        });

        total++;
        earnings += amount;

        if (status == 'Pending')
          pending++;
        else if (status == 'Accepted')
          accepted++;
        else if (status == 'Ready')
          ready++;
        else if (status == 'Completed') completed++;
      }

      setState(() {
        _orders = tempOrders;
        _totalOrders = total;
        _totalEarnings = earnings;
        _pendingCount = pending;
        _acceptedCount = accepted;
        _readyCount = ready;
        _completedCount = completed;
        isLoading = false;
      });

      print('✅ Orders loaded: ${tempOrders.length}');
    } catch (e) {
      print('❌ Error loading orders: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  // ==========================
  // UPDATE ORDER STATUS
  // ==========================
  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showSnackBar('✅ Order $newStatus');
      _loadOrders();
    } catch (e) {
      _showSnackBar('❌ Failed to update order: $e');
    }
  }

  // ==========================
  // GET FILTERED ORDERS
  // ==========================
  List<Map<String, dynamic>> get _filteredOrders {
    if (selectedTab == 'All') {
      return _orders;
    }
    return _orders.where((order) => order['status'] == selectedTab).toList();
  }

  // ==========================
  // GET STATUS COUNT
  // ==========================
  String _getStatusCount(String status) {
    if (status == 'All') return '(${_orders.length})';
    if (status == 'Pending') return '(${_pendingCount})';
    if (status == 'Accepted') return '(${_acceptedCount})';
    if (status == 'Ready') return '(${_readyCount})';
    if (status == 'Completed') return '(${_completedCount})';
    return '';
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
                : const Color(0xFF0A7A3B),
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

    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 18.0);
    final headerTitleSize = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 24.0);
    final iconSize = isSmallScreen ? 22.0 : (isTablet ? 24.0 : 28.0);
    final alertTitleSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final alertSubtitleSize = isSmallScreen ? 11.0 : (isTablet ? 12.0 : 13.0);
    final summaryTextSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final tabButtonTextSize = isSmallScreen ? 10.0 : (isTablet ? 12.0 : 14.0);
    final cardTitleSize = isSmallScreen ? 16.0 : (isTablet ? 17.0 : 18.0);
    final cardSubtitleSize = isSmallScreen ? 12.0 : (isTablet ? 13.0 : 14.0);
    final amountSize = isSmallScreen ? 16.0 : (isTablet ? 17.0 : 18.0);
    final buttonHeight = isSmallScreen ? 48.0 : (isTablet ? 50.0 : 52.0);
    final buttonFontSize = isSmallScreen ? 14.0 : (isTablet ? 15.0 : 16.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 24.0);
    final spacingXLarge = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 36.0);

    const green = Color(0xFF0A7A3B);
    const brown = Color(0xFFA35D34);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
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
                      "Loading orders...",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadOrders,
                color: green,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HEADER
                      Row(
                        children: [
                          Text(
                            "Manage Orders",
                            style: TextStyle(
                              fontSize: headerTitleSize,
                              fontWeight: FontWeight.w700,
                              color: green,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _loadOrders,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.refresh,
                                color: green,
                                size: iconSize - 4,
                              ),
                            ),
                          ),
                          SizedBox(width: spacingSmall),
                          Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.notifications_none,
                                  color: green,
                                  size: iconSize - 2,
                                ),
                              ),
                              if (_pendingCount > 0)
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    child: Text(
                                      '$_pendingCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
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
                      SizedBox(height: spacingLarge),

                      // ALERT CARD
                      if (isAlertVisible && _pendingCount > 0)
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
                            borderRadius: BorderRadius.circular(16),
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
                                  color: const Color(0xFF915431),
                                  size: iconSize - 4,
                                ),
                              ),
                              SizedBox(width: spacingSmall),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "$_pendingCount New Orders!",
                                      style: TextStyle(
                                        fontSize: alertTitleSize,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF915431),
                                      ),
                                    ),
                                    SizedBox(height: spacingSmall - 4),
                                    Text(
                                      "Click 'Accept' to confirm orders",
                                      style: TextStyle(
                                        fontSize: alertSubtitleSize,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    isAlertVisible = false;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.close,
                                    color: const Color(0xFF9D8A7E),
                                    size: iconSize - 8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isAlertVisible && _pendingCount > 0)
                        SizedBox(height: spacingLarge),

                      // SUMMARY CARD
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingMedium,
                          vertical: spacingMedium - 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _summaryItem(
                              label: "Orders",
                              value: "$_totalOrders",
                              color: green,
                              icon: Icons.receipt_long_outlined,
                              summaryTextSize: summaryTextSize,
                              spacingSmall: spacingSmall,
                            ),
                            _summaryItem(
                              label: "Earnings",
                              value: "৳${_totalEarnings.toStringAsFixed(0)}",
                              color: Colors.orange.shade700,
                              icon: Icons.account_balance_wallet_outlined,
                              summaryTextSize: summaryTextSize,
                              spacingSmall: spacingSmall,
                            ),
                            _summaryItem(
                              label: "Pending",
                              value: "$_pendingCount",
                              color: Colors.red.shade400,
                              icon: Icons.pending_actions,
                              summaryTextSize: summaryTextSize,
                              spacingSmall: spacingSmall,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingLarge),

                      // FILTER BUTTONS
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _tabButton(
                              text: "All\n${_getStatusCount('All')}",
                              isSelected: selectedTab == "All",
                              onTap: () {
                                setState(() {
                                  selectedTab = "All";
                                });
                              },
                              tabButtonTextSize: tabButtonTextSize,
                              isPending: false,
                            ),
                            SizedBox(width: spacingSmall),
                            _tabButton(
                              text: "● Pending\n${_getStatusCount('Pending')}",
                              isSelected: selectedTab == "Pending",
                              onTap: () {
                                setState(() {
                                  selectedTab = "Pending";
                                });
                              },
                              tabButtonTextSize: tabButtonTextSize,
                              isPending: true,
                            ),
                            SizedBox(width: spacingSmall),
                            _tabButton(
                              text: "Accepted\n${_getStatusCount('Accepted')}",
                              isSelected: selectedTab == "Accepted",
                              onTap: () {
                                setState(() {
                                  selectedTab = "Accepted";
                                });
                              },
                              tabButtonTextSize: tabButtonTextSize,
                              isPending: false,
                            ),
                            SizedBox(width: spacingSmall),
                            _tabButton(
                              text: "Ready\n${_getStatusCount('Ready')}",
                              isSelected: selectedTab == "Ready",
                              onTap: () {
                                setState(() {
                                  selectedTab = "Ready";
                                });
                              },
                              tabButtonTextSize: tabButtonTextSize,
                              isPending: false,
                            ),
                            SizedBox(width: spacingSmall),
                            _tabButton(
                              text:
                                  "Completed\n${_getStatusCount('Completed')}",
                              isSelected: selectedTab == "Completed",
                              onTap: () {
                                setState(() {
                                  selectedTab = "Completed";
                                });
                              },
                              tabButtonTextSize: tabButtonTextSize,
                              isPending: false,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: spacingLarge),

                      // ORDER LIST
                      if (_filteredOrders.isEmpty)
                        Container(
                          padding: EdgeInsets.all(spacingXLarge),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "No ${selectedTab == 'All' ? '' : selectedTab.toLowerCase()} orders",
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
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ..._filteredOrders.map((order) => Padding(
                              padding: EdgeInsets.only(bottom: spacingMedium),
                              child: _buildOrderCard(
                                order: order,
                                green: green,
                                brown: brown,
                                cardTitleSize: cardTitleSize,
                                cardSubtitleSize: cardSubtitleSize,
                                amountSize: amountSize,
                                buttonHeight: buttonHeight,
                                buttonFontSize: buttonFontSize,
                                spacingSmall: spacingSmall,
                                spacingMedium: spacingMedium,
                                spacingLarge: spacingLarge,
                                onAccept: () {
                                  _updateOrderStatus(order['id'], 'Accepted');
                                },
                                onReject: () {
                                  _updateOrderStatus(order['id'], 'Rejected');
                                },
                                onReady: () {
                                  _updateOrderStatus(order['id'], 'Ready');
                                },
                              ),
                            )),

                      SizedBox(height: spacingXLarge),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ==========================
  // SUMMARY ITEM
  // ==========================
  Widget _summaryItem({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    required double summaryTextSize,
    required double spacingSmall,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: summaryTextSize + 2,
        ),
        SizedBox(height: spacingSmall - 6),
        Text(
          value,
          style: TextStyle(
            fontSize: summaryTextSize + 2,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: summaryTextSize - 2,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  // ==========================
  // TAB BUTTON
  // ==========================
  Widget _tabButton({
    required String text,
    required bool isSelected,
    required VoidCallback onTap,
    required double tabButtonTextSize,
    required bool isPending,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
          horizontal: tabButtonTextSize + 4,
          vertical: tabButtonTextSize - 2,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? isPending
                  ? const Color(0xFFFF6B35)
                  : const Color(0xFF0A7A3B)
              : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected
                ? isPending
                    ? const Color(0xFFFF6B35)
                    : const Color(0xFF0A7A3B)
                : Colors.grey.shade300,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: (isPending
                            ? const Color(0xFFFF6B35)
                            : const Color(0xFF0A7A3B))
                        .withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: tabButtonTextSize,
          ),
        ),
      ),
    );
  }

  // ==========================
  // ORDER CARD (Fully Improved)
  // ==========================
  Widget _buildOrderCard({
    required Map<String, dynamic> order,
    required Color green,
    required Color brown,
    required double cardTitleSize,
    required double cardSubtitleSize,
    required double amountSize,
    required double buttonHeight,
    required double buttonFontSize,
    required double spacingSmall,
    required double spacingMedium,
    required double spacingLarge,
    required VoidCallback onAccept,
    required VoidCallback onReject,
    required VoidCallback onReady,
  }) {
    final status = order['status'] ?? 'Pending';
    final isPending = status == 'Pending';
    final isAccepted = status == 'Accepted';
    final isReady = status == 'Ready';
    final isCompleted = status == 'Completed';

    Color statusColor = Colors.grey;
    Color statusBgColor = Colors.grey.shade100;
    IconData statusIcon = Icons.pending;

    switch (status) {
      case 'Pending':
        statusColor = Colors.orange.shade700;
        statusBgColor = Colors.orange.shade50;
        statusIcon = Icons.pending_outlined;
        break;
      case 'Accepted':
        statusColor = Colors.green.shade700;
        statusBgColor = Colors.green.shade50;
        statusIcon = Icons.check_circle_outline;
        break;
      case 'Ready':
        statusColor = Colors.blue.shade700;
        statusBgColor = Colors.blue.shade50;
        statusIcon = Icons.restaurant_menu;
        break;
      case 'Completed':
        statusColor = Colors.green.shade700;
        statusBgColor = Colors.green.shade50;
        statusIcon = Icons.check_circle;
        break;
      default:
        statusColor = Colors.grey;
        statusBgColor = Colors.grey.shade100;
        statusIcon = Icons.pending;
    }

    final items = order['items'] as List? ?? [];
    final showItems = items.length > 3 ? items.sublist(0, 3) : items;
    final remainingItems = items.length - 3;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Status Bar
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order ID & Status
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_outlined,
                                size: cardSubtitleSize - 2,
                                color: Colors.grey.shade500,
                              ),
                              SizedBox(width: spacingSmall - 4),
                              Text(
                                "Order ${order['orderId']}",
                                style: TextStyle(
                                  fontSize: cardTitleSize,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: spacingSmall - 6),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: cardSubtitleSize - 4,
                                color: Colors.grey.shade400,
                              ),
                              SizedBox(width: spacingSmall - 6),
                              Text(
                                _getTimeAgo(order['createdAt'] as Timestamp?),
                                style: TextStyle(
                                  fontSize: cardSubtitleSize - 2,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              SizedBox(width: spacingSmall),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: spacingSmall),
                              Text(
                                order['paymentMethod'] ?? 'COD',
                                style: TextStyle(
                                  fontSize: cardSubtitleSize - 3,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Amount
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacingSmall,
                        vertical: spacingSmall - 4,
                      ),
                      decoration: BoxDecoration(
                        color: isPending
                            ? Colors.orange.shade50
                            : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "৳${order['amount'].toStringAsFixed(0)}",
                        style: TextStyle(
                          color: isPending
                              ? Colors.orange.shade700
                              : Colors.green.shade700,
                          fontSize: amountSize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacingMedium),

                // Customer Info
                Container(
                  padding: EdgeInsets.all(spacingSmall),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: cardSubtitleSize + 4,
                        backgroundColor: brown.withOpacity(0.2),
                        child: Icon(
                          Icons.person_outline,
                          color: brown,
                          size: cardSubtitleSize + 4,
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order['customerName'],
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: cardSubtitleSize,
                              ),
                            ),
                            SizedBox(height: spacingSmall - 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: cardSubtitleSize - 4,
                                  color: Colors.grey.shade400,
                                ),
                                SizedBox(width: spacingSmall - 6),
                                Expanded(
                                  child: Text(
                                    order['address'],
                                    style: TextStyle(
                                      fontSize: cardSubtitleSize - 3,
                                      color: Colors.grey.shade500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (order['customerPhone'].isNotEmpty) ...[
                              SizedBox(height: spacingSmall - 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.phone_outlined,
                                    size: cardSubtitleSize - 4,
                                    color: Colors.grey.shade400,
                                  ),
                                  SizedBox(width: spacingSmall - 6),
                                  Text(
                                    order['customerPhone'],
                                    style: TextStyle(
                                      fontSize: cardSubtitleSize - 3,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Status Badge
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingSmall - 2,
                          vertical: spacingSmall - 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusIcon,
                              color: statusColor,
                              size: cardSubtitleSize - 2,
                            ),
                            SizedBox(width: spacingSmall - 6),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: cardSubtitleSize - 3,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: spacingMedium),

                // Items
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "ITEMS",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: cardSubtitleSize - 3,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: spacingSmall - 4),
                    Wrap(
                      spacing: spacingSmall,
                      runSpacing: spacingSmall - 4,
                      children: [
                        ...showItems.map((item) {
                          final name = item['name'] ?? 'Item';
                          final qty = item['quantity'] ?? 1;
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: spacingSmall - 2,
                              vertical: spacingSmall - 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: spacingSmall - 6),
                                Text(
                                  "${qty}x $name",
                                  style: TextStyle(
                                    fontSize: cardSubtitleSize - 3,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        if (remainingItems > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: spacingSmall - 2,
                              vertical: spacingSmall - 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "+$remainingItems more",
                              style: TextStyle(
                                fontSize: cardSubtitleSize - 3,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                // Order Note
                if (order['orderNote'] != null &&
                    order['orderNote'].isNotEmpty) ...[
                  SizedBox(height: spacingSmall),
                  Container(
                    padding: EdgeInsets.all(spacingSmall),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notes,
                          size: cardSubtitleSize - 2,
                          color: Colors.orange.shade700,
                        ),
                        SizedBox(width: spacingSmall - 4),
                        Expanded(
                          child: Text(
                            '"${order['orderNote']}"',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: cardSubtitleSize - 3,
                              color: Colors.orange.shade800,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                SizedBox(height: spacingLarge),

                // Action Buttons
                if (isPending)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onReject,
                          style: OutlinedButton.styleFrom(
                            side:
                                const BorderSide(color: Colors.red, width: 1.5),
                            minimumSize: Size(0, buttonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.close,
                                color: Colors.red,
                                size: buttonFontSize + 2,
                              ),
                              SizedBox(width: spacingSmall - 4),
                              Text(
                                "Reject",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: buttonFontSize,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: spacingMedium),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onAccept,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0B7A39),
                            minimumSize: Size(0, buttonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check,
                                color: Colors.white,
                                size: buttonFontSize + 2,
                              ),
                              SizedBox(width: spacingSmall - 4),
                              Text(
                                "Accept",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: buttonFontSize,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                if (isAccepted)
                  SizedBox(
                    width: double.infinity,
                    height: buttonHeight,
                    child: ElevatedButton(
                      onPressed: onReady,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Colors.white,
                            size: buttonFontSize + 2,
                          ),
                          SizedBox(width: spacingSmall - 4),
                          Text(
                            "Mark as Ready",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: buttonFontSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (isReady || isCompleted)
                  Container(
                    padding: EdgeInsets.symmetric(vertical: spacingSmall),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isCompleted
                                ? Icons.check_circle
                                : Icons.restaurant_menu,
                            color: isCompleted
                                ? Colors.green
                                : Colors.blue.shade700,
                            size: 22,
                          ),
                          SizedBox(width: spacingSmall - 4),
                          Text(
                            isCompleted
                                ? "Order Completed"
                                : "Ready for Pickup",
                            style: TextStyle(
                              color: isCompleted
                                  ? Colors.green
                                  : Colors.blue.shade700,
                              fontWeight: FontWeight.w600,
                              fontSize: cardSubtitleSize,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';

    final now = DateTime.now();
    final difference = now.difference(timestamp.toDate());

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
