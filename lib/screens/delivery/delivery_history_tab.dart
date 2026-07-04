import 'package:flutter/material.dart';

class DeliveryHistoryTab extends StatefulWidget {
  const DeliveryHistoryTab({super.key});

  @override
  State<DeliveryHistoryTab> createState() => _DeliveryHistoryTabState();
}

class _DeliveryHistoryTabState extends State<DeliveryHistoryTab> {
  String selectedFilter = "This Month";

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 20.0);
    final appBarTitleSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final headerTitleSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final chipPaddingH = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 20.0);
    final chipPaddingV = isSmallScreen ? 6.0 : (isTablet ? 8.0 : 10.0);
    final chipFontSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final statValueSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final statLabelSize = isSmallScreen ? 12.0 : (isTablet ? 13.0 : 14.0);
    final earningCardHeight = isSmallScreen ? 90.0 : (isTablet ? 100.0 : 110.0);
    final earningTitleSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final earningAmountSize = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final earningSubtitleSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final balanceCardPadding = isSmallScreen ? 16.0 : (isTablet ? 20.0 : 22.0);
    final balanceAmountSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 36.0);
    final withdrawPadding = isSmallScreen ? 16.0 : (isTablet ? 20.0 : 24.0);
    final withdrawVertical = isSmallScreen ? 10.0 : (isTablet ? 12.0 : 14.0);
    final orderIdSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final orderAmountSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final orderTimeSize = isSmallScreen ? 11.0 : (isTablet ? 12.0 : 13.0);
    final sectionTitleSize = isSmallScreen ? 18.0 : (isTablet ? 19.0 : 20.0);

    // Spacing variables
    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);
    final spacingXLarge = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 36.0);

    return Scaffold(
      backgroundColor: const Color(0xffF5F6F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          "Delivery History",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: appBarTitleSize,
          ),
        ),
        centerTitle: true,
        actions: [
          GestureDetector(
            onTap: () {
              _showSnackBar(context, "Settings - Coming Soon");
            },
            child: Padding(
              padding: EdgeInsets.only(right: spacingMedium),
              child: Icon(
                Icons.settings_outlined,
                color: const Color(0xff0E7A3D),
                size: appBarTitleSize + 2,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Total Earnings",
                  style: TextStyle(
                    fontSize: headerTitleSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: chipPaddingH,
                    vertical: chipPaddingV,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    selectedFilter,
                    style: TextStyle(
                      color: const Color(0xff0E7A3D),
                      fontWeight: FontWeight.w500,
                      fontSize: chipFontSize - 2,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: spacingMedium),

            earningCard(
              title: "Today's Earnings",
              amount: "৳150",
              subtitle: "5 deliveries",
              color: const Color(0xffFFB088),
              earningCardHeight: earningCardHeight,
              earningTitleSize: earningTitleSize,
              earningAmountSize: earningAmountSize,
              earningSubtitleSize: earningSubtitleSize,
              spacingSmall: spacingSmall,
            ),
            SizedBox(height: spacingMedium),

            earningCard(
              title: "This Week's Earnings",
              amount: "৳1,250",
              subtitle: "42 deliveries",
              color: const Color(0xff76D39A),
              earningCardHeight: earningCardHeight,
              earningTitleSize: earningTitleSize,
              earningAmountSize: earningAmountSize,
              earningSubtitleSize: earningSubtitleSize,
              spacingSmall: spacingSmall,
            ),
            SizedBox(height: spacingMedium),

            earningCard(
              title: "Total Earnings",
              amount: "৳5,280",
              subtitle: "All Time",
              color: const Color(0xff63D1BE),
              earningCardHeight: earningCardHeight,
              earningTitleSize: earningTitleSize,
              earningAmountSize: earningAmountSize,
              earningSubtitleSize: earningSubtitleSize,
              spacingSmall: spacingSmall,
            ),
            SizedBox(height: spacingLarge),

            /// BALANCE CARD
            Container(
              padding: EdgeInsets.all(balanceCardPadding),
              decoration: BoxDecoration(
                color: const Color(0xff9B5B35),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Available Balance",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: headerTitleSize,
                          ),
                        ),
                        SizedBox(height: spacingSmall),
                        Text(
                          "৳1,250",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: balanceAmountSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _showSnackBar(context, "Withdraw - Coming Soon");
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: withdrawPadding,
                        vertical: withdrawVertical,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        "Withdraw",
                        style: TextStyle(
                          color: const Color(0xff9B5B35),
                          fontWeight: FontWeight.w600,
                          fontSize: chipFontSize,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: spacingLarge),

            /// STATS
            Row(
              children: [
                statBox(
                  "4.8 ⭐",
                  "Avg Rating",
                  statValueSize: statValueSize,
                  statLabelSize: statLabelSize,
                ),
                SizedBox(width: spacingSmall),
                statBox(
                  "85",
                  "Deliveries",
                  statValueSize: statValueSize,
                  statLabelSize: statLabelSize,
                ),
                SizedBox(width: spacingSmall),
                statBox(
                  "98%",
                  "Completion",
                  statValueSize: statValueSize,
                  statLabelSize: statLabelSize,
                ),
              ],
            ),
            SizedBox(height: spacingLarge),

            /// FILTERS
            Row(
              children: [
                filterChip(
                    "All Time", chipPaddingH, chipPaddingV, chipFontSize),
                SizedBox(width: spacingSmall),
                filterChip(
                    "This Month", chipPaddingH, chipPaddingV, chipFontSize),
                SizedBox(width: spacingSmall),
                filterChip(
                    "This Week", chipPaddingH, chipPaddingV, chipFontSize),
              ],
            ),
            SizedBox(height: spacingXLarge),

            Text(
              "Recent Activity",
              style: TextStyle(
                fontSize: sectionTitleSize,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: spacingMedium),

            orderCard(
              orderId: "#CMP-1042",
              time: "Today, 7:45 PM",
              amount: "৳30",
              pickup: "Biryani House",
              drop: "Shaheed Hall, Room 201",
              items: "2 items",
              distance: "1.2 km",
              orderIdSize: orderIdSize,
              orderAmountSize: orderAmountSize,
              orderTimeSize: orderTimeSize,
              spacingSmall: spacingSmall,
              spacingMedium: spacingMedium,
              spacingLarge: spacingLarge,
            ),
            SizedBox(height: spacingMedium),

            orderCard(
              orderId: "#CMP-0998",
              time: "Yesterday, 1:15 PM",
              amount: "৳45",
              pickup: "Campus Cafe",
              drop: "Library Study Zone 3",
              items: "3 items",
              distance: "0.8 km",
              orderIdSize: orderIdSize,
              orderAmountSize: orderAmountSize,
              orderTimeSize: orderTimeSize,
              spacingSmall: spacingSmall,
              spacingMedium: spacingMedium,
              spacingLarge: spacingLarge,
            ),
            SizedBox(height: spacingMedium),

            orderCard(
              orderId: "#CMP-0912",
              time: "2 days ago",
              amount: "৳25",
              pickup: "Burger Point",
              drop: "Faculty Housing Bldg B",
              items: "1 item",
              distance: "1.5 km",
              orderIdSize: orderIdSize,
              orderAmountSize: orderAmountSize,
              orderTimeSize: orderTimeSize,
              spacingSmall: spacingSmall,
              spacingMedium: spacingMedium,
              spacingLarge: spacingLarge,
            ),
            SizedBox(height: spacingXLarge),
          ],
        ),
      ),
    );
  }

  Widget filterChip(String title, double chipPaddingH, double chipPaddingV,
      double chipFontSize) {
    bool active = selectedFilter == title;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = title;
        });
        _showSnackBar(context, "Filter: $title");
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: chipPaddingH,
          vertical: chipPaddingV,
        ),
        decoration: BoxDecoration(
          color: active ? const Color(0xff0E7A3D) : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: Colors.grey.shade300,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: active ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: chipFontSize - 2,
          ),
        ),
      ),
    );
  }

  Widget statBox(String value, String label,
      {required double statValueSize, required double statLabelSize}) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: statLabelSize + 4,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: const Color(0xff0E7A3D),
                fontSize: statValueSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: statLabelSize - 6),
            Text(
              label,
              style: TextStyle(fontSize: statLabelSize),
            ),
          ],
        ),
      ),
    );
  }

  Widget earningCard({
    required String title,
    required String amount,
    required String subtitle,
    required Color color,
    required double earningCardHeight,
    required double earningTitleSize,
    required double earningAmountSize,
    required double earningSubtitleSize,
    required double spacingSmall,
  }) {
    return GestureDetector(
      onTap: () {
        _showSnackBar(context, "$title - Details");
      },
      child: Container(
        height: earningCardHeight,
        padding: EdgeInsets.all(spacingSmall + 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: earningTitleSize),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  amount,
                  style: TextStyle(
                    fontSize: earningAmountSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: earningSubtitleSize),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget orderCard({
    required String orderId,
    required String time,
    required String amount,
    required String pickup,
    required String drop,
    required String items,
    required String distance,
    required double orderIdSize,
    required double orderAmountSize,
    required double orderTimeSize,
    required double spacingSmall,
    required double spacingMedium,
    required double spacingLarge,
  }) {
    return GestureDetector(
      onTap: () {
        _showSnackBar(context, "Order $orderId Details");
      },
      child: Container(
        padding: EdgeInsets.all(spacingMedium),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  "Order $orderId",
                  style: TextStyle(
                    color: const Color(0xff0E7A3D),
                    fontSize: orderIdSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  amount,
                  style: TextStyle(
                    color: const Color(0xff0E7A3D),
                    fontSize: orderAmountSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Text(
              time,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: orderTimeSize,
              ),
            ),
            SizedBox(height: spacingSmall),
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber, size: orderTimeSize + 2),
                Icon(Icons.star, color: Colors.amber, size: orderTimeSize + 2),
                Icon(Icons.star, color: Colors.amber, size: orderTimeSize + 2),
                Icon(Icons.star, color: Colors.amber, size: orderTimeSize + 2),
                Icon(Icons.star, color: Colors.amber, size: orderTimeSize + 2),
              ],
            ),
            Divider(height: spacingLarge),
            Text(
              "🟢  $pickup",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: orderTimeSize + 1,
              ),
            ),
            SizedBox(height: spacingSmall),
            Text(
              "🟤  $drop",
              style: TextStyle(fontSize: orderTimeSize + 1),
            ),
            Divider(height: spacingLarge),
            Row(
              children: [
                Text(
                  items,
                  style: TextStyle(fontSize: orderTimeSize + 1),
                ),
                SizedBox(width: spacingMedium),
                Text(
                  distance,
                  style: TextStyle(fontSize: orderTimeSize + 1),
                ),
                const Spacer(),
                Text(
                  "Details >",
                  style: TextStyle(
                    color: const Color(0xff0E7A3D),
                    fontWeight: FontWeight.w600,
                    fontSize: orderTimeSize + 1,
                  ),
                ),
              ],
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
        backgroundColor: const Color(0xff0E7A3D),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
