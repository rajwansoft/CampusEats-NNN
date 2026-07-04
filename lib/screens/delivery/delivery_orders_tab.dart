import 'package:flutter/material.dart';

class DeliveryOrdersTab extends StatelessWidget {
  const DeliveryOrdersTab({super.key});

  final Color primaryGreen = const Color(0xFF0F7A3A);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final padding = isSmallScreen ? 16.0 : (isTablet ? 20.0 : 24.0);
    final headerTitleSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final sosButtonSize = isSmallScreen ? 40.0 : (isTablet ? 45.0 : 50.0);
    final stepIconSize = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final stepRadius = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final stepLabelSize = isSmallScreen ? 11.0 : (isTablet ? 12.0 : 13.0);
    final orderIdSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final feeSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final restaurantNameSize = isSmallScreen ? 16.0 : (isTablet ? 17.0 : 18.0);
    final customerNameSize = isSmallScreen ? 16.0 : (isTablet ? 17.0 : 18.0);
    final sectionTitleSize = isSmallScreen ? 18.0 : (isTablet ? 19.0 : 20.0);
    final itemSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final mapHeight = isSmallScreen ? 250.0 : (isTablet ? 300.0 : 350.0);
    final buttonHeight = isSmallScreen ? 55.0 : (isTablet ? 60.0 : 65.0);
    final buttonFontSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final bottomButtonFontSize =
        isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);

    return Scaffold(
      backgroundColor: const Color(0xffF5F5F5),
      bottomNavigationBar: Container(
        padding: EdgeInsets.all(padding),
        color: Colors.white,
        child: SizedBox(
          height: buttonHeight,
          child: ElevatedButton(
            onPressed: () {
              _showSnackBar(context, "Picked Up Order");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: Colors.white, size: bottomButtonFontSize + 2),
                    SizedBox(width: spacingSmall),
                    Text(
                      "Picked Up Order",
                      style: TextStyle(
                        fontSize: bottomButtonFontSize,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacingSmall - 4),
                Text(
                  "Tap after you receive the food from restaurant",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: bottomButtonFontSize - 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Column(
            children: [
              /// HEADER (No back button)
              Row(
                children: [
                  const SizedBox(width: 40), // Balance for center alignment
                  Expanded(
                    child: Text(
                      "Active Delivery",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: headerTitleSize,
                        fontWeight: FontWeight.bold,
                        color: primaryGreen,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _showSnackBar(context, "SOS - Emergency Contact");
                    },
                    child: Container(
                      height: sosButtonSize,
                      width: sosButtonSize,
                      decoration: const BoxDecoration(
                        color: Color(0xffFFE3DD),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          "SOS",
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: sosButtonSize - 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacingMedium),

              /// STEP CARD
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: spacingMedium, vertical: spacingMedium),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _step(
                      active: true,
                      icon: Icons.location_on_outlined,
                      label: "Picked Up",
                      stepRadius: stepRadius,
                      stepIconSize: stepIconSize,
                      stepLabelSize: stepLabelSize,
                    ),
                    Expanded(
                      child: Divider(
                        thickness: 2,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    _step(
                      active: false,
                      icon: Icons.delivery_dining,
                      label: "On Way",
                      stepRadius: stepRadius,
                      stepIconSize: stepIconSize,
                      stepLabelSize: stepLabelSize,
                    ),
                    Expanded(
                      child: Divider(
                        thickness: 2,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    _step(
                      active: false,
                      icon: Icons.home_outlined,
                      label: "Delivered",
                      stepRadius: stepRadius,
                      stepIconSize: stepIconSize,
                      stepLabelSize: stepLabelSize,
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacingMedium),

              /// ORDER CARD
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.all(spacingMedium),
                      child: Row(
                        children: [
                          Text(
                            "#CMP-1042",
                            style: TextStyle(
                              fontSize: orderIdSize,
                              letterSpacing: 1,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            "৳ 30",
                            style: TextStyle(
                              color: primaryGreen,
                              fontSize: feeSize,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Colors.grey.shade300),
                    Padding(
                      padding: EdgeInsets.all(spacingMedium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// PICKUP & DELIVERY INFO
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Container(
                                    height: 10,
                                    width: 10,
                                    decoration: BoxDecoration(
                                      color: primaryGreen,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Container(
                                    width: 2,
                                    height: spacingLarge * 2.5,
                                    color: Colors.grey.shade300,
                                  ),
                                  Container(
                                    height: 10,
                                    width: 10,
                                    decoration: const BoxDecoration(
                                      color: Colors.brown,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(width: spacingMedium),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "PICKUP",
                                      style: TextStyle(
                                        color: primaryGreen,
                                        fontWeight: FontWeight.bold,
                                        fontSize: stepLabelSize,
                                      ),
                                    ),
                                    SizedBox(height: spacingSmall),
                                    Text(
                                      "Biryani House",
                                      style: TextStyle(
                                        fontSize: restaurantNameSize,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      "500m from campus, Near Gate 1",
                                      style: TextStyle(fontSize: stepLabelSize),
                                    ),
                                    SizedBox(height: spacingMedium),
                                    Text(
                                      "DELIVER TO",
                                      style: TextStyle(
                                        color: Colors.brown,
                                        fontWeight: FontWeight.bold,
                                        fontSize: stepLabelSize,
                                      ),
                                    ),
                                    SizedBox(height: spacingSmall),
                                    Text(
                                      "Rahim Uddin",
                                      style: TextStyle(
                                        fontSize: customerNameSize,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      "Shaheed Hall, Room 201, 2nd Floor",
                                      style: TextStyle(fontSize: stepLabelSize),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: spacingLarge),

                          /// NOTE
                          Container(
                            padding: EdgeInsets.all(spacingSmall),
                            decoration: BoxDecoration(
                              color: const Color(0xffFFF4EF),
                              borderRadius: BorderRadius.circular(12),
                              border: const Border(
                                left: BorderSide(
                                  color: Colors.brown,
                                  width: 4,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.brown,
                                    size: stepLabelSize + 4),
                                SizedBox(width: spacingSmall),
                                Expanded(
                                  child: Text(
                                    '"Ring doorbell before entering. Room 201, 2nd floor."',
                                    style: TextStyle(
                                      color: Colors.brown,
                                      fontStyle: FontStyle.italic,
                                      fontSize: stepLabelSize,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: spacingLarge),

                          Text(
                            "Order Items (2)",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: sectionTitleSize,
                            ),
                          ),
                          SizedBox(height: spacingMedium),
                          Text(
                            "Chicken Biryani × 2",
                            style: TextStyle(fontSize: itemSize),
                          ),
                          SizedBox(height: spacingSmall),
                          Text(
                            "Cold Drink × 1",
                            style: TextStyle(fontSize: itemSize),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacingMedium),

              /// MAP CARD
              Container(
                height: mapHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Colors.grey.shade200,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: mapHeight / 4,
                      color: Colors.grey.shade400,
                    ),
                    SizedBox(height: spacingMedium),
                    Text(
                      "Map View",
                      style: TextStyle(
                        fontSize: buttonFontSize,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: spacingMedium),
                    ElevatedButton.icon(
                      onPressed: () {
                        _showSnackBar(context, "Navigation Started");
                      },
                      icon: Icon(Icons.navigation, size: buttonFontSize),
                      label: Text(
                        "Navigate",
                        style: TextStyle(fontSize: buttonFontSize - 2),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingLarge,
                          vertical: spacingSmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacingMedium),

              /// CALL & MESSAGE BUTTONS
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showSnackBar(context, "Calling Restaurant");
                      },
                      icon: Icon(Icons.call, size: buttonFontSize),
                      label: Text(
                        "Call",
                        style: TextStyle(fontSize: buttonFontSize - 2),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding:
                            EdgeInsets.symmetric(vertical: spacingMedium - 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: spacingMedium),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showSnackBar(context, "Message to Customer");
                      },
                      icon: Icon(Icons.message, size: buttonFontSize),
                      label: Text(
                        "Message",
                        style: TextStyle(fontSize: buttonFontSize - 2),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding:
                            EdgeInsets.symmetric(vertical: spacingMedium - 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacingMedium),

              /// CANCEL DELIVERY
              TextButton(
                onPressed: () {
                  _showCancelDialog(context);
                },
                child: Text(
                  "Cancel Delivery",
                  style: TextStyle(
                    color: Colors.red,
                    decoration: TextDecoration.underline,
                    fontSize: stepLabelSize + 2,
                  ),
                ),
              ),
              SizedBox(height: spacingLarge * 1.5),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step({
    required bool active,
    required IconData icon,
    required String label,
    required double stepRadius,
    required double stepIconSize,
    required double stepLabelSize,
  }) {
    return Column(
      children: [
        CircleAvatar(
          radius: stepRadius,
          backgroundColor:
              active ? const Color(0xffFFC7A5) : const Color(0xffE8E8E8),
          child: Icon(
            icon,
            color: active ? Colors.brown : Colors.grey.shade700,
            size: stepIconSize,
          ),
        ),
        SizedBox(height: stepLabelSize - 4),
        Text(
          label,
          style: TextStyle(
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
            fontSize: stepLabelSize,
          ),
        ),
      ],
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primaryGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Cancel Delivery"),
          content: const Text("Are you sure you want to cancel this delivery?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showSnackBar(context, "Delivery Cancelled");
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text("Yes, Cancel"),
            ),
          ],
        );
      },
    );
  }
}
