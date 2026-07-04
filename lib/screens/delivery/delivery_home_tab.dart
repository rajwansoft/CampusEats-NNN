import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryHomeTab extends StatefulWidget {
  const DeliveryHomeTab({super.key});

  @override
  State<DeliveryHomeTab> createState() => _DeliveryHomeTabState();
}

class _DeliveryHomeTabState extends State<DeliveryHomeTab> {
  String selectedFilter = "All Orders";
  bool isListView = true;
  bool isLoading = true;

  // Dynamic user data
  String userName = "";
  String todayEarning = "0";
  String todayDeliveries = "0";
  String userId = "";

  // Delivery data
  final List<Map<String, dynamic>> deliveries = [
    {
      'id': '#CMP-1042',
      'status': 'Ready 5 min ago',
      'restaurant': 'Biryani House',
      'location': '500m away • Pickup in 5-7 min',
      'destination': 'Shaheed Hall, Room 201',
      'customer': 'Rahim Uddin',
      'fee': '30',
    },
    {
      'id': '#CMP-1055',
      'status': 'Preparing (2 min left)',
      'restaurant': 'Campus Cafe',
      'location': '200m away • Pickup in 2 min',
      'destination': 'Central Library, Desk 42',
      'customer': 'Student',
      'fee': '20',
    },
    {
      'id': '#CMP-1068',
      'status': 'Ready 2 min ago',
      'restaurant': 'Food Village',
      'location': '1.2km away • Pickup in 10 min',
      'destination': 'Bangabandhu Hall, Room 105',
      'customer': 'Karim Hasan',
      'fee': '45',
    },
  ];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      User? currentUser = _auth.currentUser;

      if (currentUser != null) {
        userId = currentUser.uid;

        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(currentUser.uid).get();

        if (userDoc.exists && mounted) {
          final data = userDoc.data() as Map<String, dynamic>;

          setState(() {
            userName = data['fullName'] ??
                data['name'] ??
                currentUser.displayName ??
                "Delivery Partner";
            todayEarning = data['todayEarning']?.toString() ?? "150";
            todayDeliveries = data['todayDeliveries']?.toString() ?? "5";
            isLoading = false;
          });
        } else if (mounted) {
          setState(() {
            userName = currentUser.displayName ?? "Delivery Partner";
            isLoading = false;
          });
        }
      } else if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error loading user data: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final padding = isSmallScreen ? 12.0 : (isTablet ? 16.0 : 18.0);
    final headerTitleSize = isSmallScreen ? 22.0 : (isTablet ? 24.0 : 26.0);
    final updateTextSize = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final avatarRadius = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final userNameSize = isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final userRoleSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final earningSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final toggleFontSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final chipPadding = isSmallScreen ? 12.0 : (isTablet ? 14.0 : 16.0);
    final chipFontSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final sectionTitleSize = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 32.0);
    final cardStatusSize = isSmallScreen ? 20.0 : (isTablet ? 23.0 : 26.0);
    final cardRestaurantSize = isSmallScreen ? 24.0 : (isTablet ? 27.0 : 30.0);
    final cardLocationSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final cardDestinationSize = isSmallScreen ? 18.0 : (isTablet ? 21.0 : 24.0);
    final cardCustomerSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final feeSize = isSmallScreen ? 24.0 : (isTablet ? 27.0 : 30.0);
    final buttonPadding = isSmallScreen ? 20.0 : (isTablet ? 28.0 : 35.0);
    final buttonHeight = isSmallScreen ? 45.0 : (isTablet ? 50.0 : 55.0);
    final buttonFontSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final toggleVerticalPadding =
        isSmallScreen ? 12.0 : (isTablet ? 16.0 : 18.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.green,
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  children: [
                    /// HEADER (Without menu icon, only title and refresh)
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: Row(
                        children: [
                          Text(
                            "CampusEats",
                            style: TextStyle(
                              fontSize: headerTitleSize,
                              fontWeight: FontWeight.bold,
                              color: Colors.green[800],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _getLastUpdated(),
                            style: TextStyle(fontSize: updateTextSize),
                          ),
                          SizedBox(width: spacingSmall),
                          GestureDetector(
                            onTap: () {
                              setState(() {});
                              _showSnackBar("Refreshed");
                            },
                            child: Icon(
                              Icons.refresh,
                              color: Colors.green[800],
                              size: headerTitleSize - 4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    /// PROFILE CARD (Dynamic Name)
                    Container(
                      color: const Color(0xffdce9de),
                      padding: EdgeInsets.all(padding),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: avatarRadius,
                            child: Icon(Icons.person, size: avatarRadius),
                          ),
                          SizedBox(width: spacingMedium),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      userName.isNotEmpty
                                          ? userName.split(" ")[0]
                                          : "User",
                                      style: TextStyle(
                                        fontSize: userNameSize,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: spacingSmall - 4),
                                    Icon(
                                      Icons.verified,
                                      color: Colors.green[800],
                                      size: userNameSize - 8,
                                    ),
                                  ],
                                ),
                                Text(
                                  "Student Partner",
                                  style: TextStyle(fontSize: userRoleSize),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                "৳$todayEarning earned",
                                style: TextStyle(
                                  fontSize: earningSize,
                                  color: Colors.green[800],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "Today: $todayDeliveries deliveries",
                                style: TextStyle(fontSize: earningSize - 2),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: spacingLarge),

                    /// LIST / MAP VIEW TOGGLE
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: padding + 5),
                      padding: EdgeInsets.all(spacingSmall - 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  isListView = true;
                                });
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    vertical: toggleVerticalPadding),
                                decoration: BoxDecoration(
                                  color: isListView
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(40),
                                ),
                                child: Center(
                                  child: Text(
                                    "List View",
                                    style: TextStyle(
                                      color: isListView
                                          ? Colors.green[800]
                                          : Colors.black54,
                                      fontSize: toggleFontSize,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  isListView = false;
                                });
                                _showSnackBar("Map View - Coming Soon");
                              },
                              child: Center(
                                child: Text(
                                  "Map View",
                                  style: TextStyle(
                                    fontSize: toggleFontSize,
                                    color: !isListView
                                        ? Colors.green[800]
                                        : Colors.black54,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: spacingMedium),

                    /// FILTER CHIPS
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip(
                              "All Orders",
                              selectedFilter == "All Orders",
                              chipPadding,
                              chipFontSize),
                          _filterChip(
                              "Nearby First",
                              selectedFilter == "Nearby First",
                              chipPadding,
                              chipFontSize),
                          _filterChip(
                              "Highest Fee",
                              selectedFilter == "Highest Fee",
                              chipPadding,
                              chipFontSize),
                        ],
                      ),
                    ),

                    SizedBox(height: spacingLarge),

                    /// AVAILABLE DELIVERIES TITLE
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: padding + 5),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Available Deliveries (${_getFilteredDeliveries().length})",
                          style: TextStyle(
                            fontSize: sectionTitleSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: spacingMedium),

                    /// DELIVERY CARDS
                    if (_getFilteredDeliveries().isNotEmpty)
                      ..._getFilteredDeliveries().map((delivery) => Padding(
                            padding: EdgeInsets.only(bottom: spacingMedium),
                            child: _deliveryCard(
                              id: delivery['id'],
                              status: delivery['status'],
                              restaurant: delivery['restaurant'],
                              location: delivery['location'],
                              destination: delivery['destination'],
                              customer: delivery['customer'],
                              fee: delivery['fee'],
                              isSmallScreen: isSmallScreen,
                              cardStatusSize: cardStatusSize,
                              cardRestaurantSize: cardRestaurantSize,
                              cardLocationSize: cardLocationSize,
                              cardDestinationSize: cardDestinationSize,
                              cardCustomerSize: cardCustomerSize,
                              feeSize: feeSize,
                              buttonPadding: buttonPadding,
                              buttonHeight: buttonHeight,
                              buttonFontSize: buttonFontSize,
                              spacingSmall: spacingSmall,
                              spacingMedium: spacingMedium,
                            ),
                          ))
                    else
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(spacingLarge * 2),
                          child: Column(
                            children: [
                              Icon(Icons.inbox, size: 64, color: Colors.grey),
                              SizedBox(height: spacingMedium),
                              Text(
                                "No deliveries available",
                                style: TextStyle(
                                    fontSize: updateTextSize + 2,
                                    color: Colors.grey),
                              ),
                            ],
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

  Widget _filterChip(
      String text, bool active, double chipPadding, double chipFontSize) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = text;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(left: 25),
        padding: EdgeInsets.symmetric(
            horizontal: chipPadding, vertical: chipPadding - 4),
        decoration: BoxDecoration(
          color: active ? Colors.green[800] : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: active ? Colors.white : Colors.black,
            fontSize: chipFontSize,
          ),
        ),
      ),
    );
  }

  Widget _deliveryCard({
    required String id,
    required String status,
    required String restaurant,
    required String location,
    required String destination,
    required String customer,
    required String fee,
    required bool isSmallScreen,
    required double cardStatusSize,
    required double cardRestaurantSize,
    required double cardLocationSize,
    required double cardDestinationSize,
    required double cardCustomerSize,
    required double feeSize,
    required double buttonPadding,
    required double buttonHeight,
    required double buttonFontSize,
    required double spacingSmall,
    required double spacingMedium,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 20, vertical: spacingSmall),
      padding: EdgeInsets.all(spacingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            blurRadius: 6,
            color: Colors.black12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(id,
              style: TextStyle(fontSize: cardLocationSize, color: Colors.grey)),
          SizedBox(height: spacingSmall),
          Text(
            status,
            style: TextStyle(
              fontSize: cardStatusSize,
              color: Colors.brown,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: spacingMedium),
          Text(
            restaurant,
            style: TextStyle(
              fontSize: cardRestaurantSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            location,
            style: TextStyle(fontSize: cardLocationSize),
          ),
          SizedBox(height: spacingMedium),
          Text(
            "Delivery To",
            style: TextStyle(color: Colors.grey, fontSize: cardLocationSize),
          ),
          Text(
            destination,
            style: TextStyle(
              fontSize: cardDestinationSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: spacingMedium),
          Container(
            padding: EdgeInsets.all(spacingSmall),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: cardCustomerSize - 2,
                  child: Icon(Icons.person, size: cardCustomerSize),
                ),
                SizedBox(width: spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer,
                        style: TextStyle(
                          fontSize: cardCustomerSize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Student",
                        style: TextStyle(fontSize: cardCustomerSize - 4),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    _showSnackBar("Calling $customer");
                  },
                  child: CircleAvatar(
                    radius: cardCustomerSize - 2,
                    backgroundColor: Colors.green.shade100,
                    child: Icon(
                      Icons.call,
                      color: Colors.green,
                      size: cardCustomerSize - 4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacingMedium),
          const Divider(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Delivery Fee",
                      style: TextStyle(fontSize: cardLocationSize),
                    ),
                    Text(
                      "৳$fee",
                      style: TextStyle(
                        fontSize: feeSize,
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[800],
                  padding: EdgeInsets.symmetric(
                      horizontal: buttonPadding, vertical: buttonHeight - 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  _showSnackBar("Delivery Accepted for $id");
                },
                child: Text(
                  "Accept Delivery",
                  style:
                      TextStyle(fontSize: buttonFontSize, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredDeliveries() {
    if (selectedFilter == "All Orders") {
      return deliveries;
    } else if (selectedFilter == "Nearby First") {
      return List.from(deliveries)
        ..sort((a, b) => int.parse(a['fee']).compareTo(int.parse(b['fee'])));
    } else if (selectedFilter == "Highest Fee") {
      return List.from(deliveries)
        ..sort((a, b) => int.parse(b['fee']).compareTo(int.parse(a['fee'])));
    }
    return deliveries;
  }

  String _getLastUpdated() {
    final now = DateTime.now();
    return "Updated ${now.minute} min ago";
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green[800],
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
