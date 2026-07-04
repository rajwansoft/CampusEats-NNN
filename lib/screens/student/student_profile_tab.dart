import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../providers/role_switch_provider.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({super.key});

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {
  bool notificationEnabled = true;
  bool darkMode = false;
  bool isLoading = true;
  bool _isAddingDelivery = false;

  String userName = "";
  String userEmail = "";
  String userPhone = "";
  String? profileImageUrl;
  String userBloodGroup = "";
  String userAddress = "";
  String userAge = "";
  String userId = "";

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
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
                "User";
            userEmail = data['email'] ?? currentUser.email ?? "";
            userPhone = data['phone'] ?? data['phoneNumber'] ?? "";
            profileImageUrl = data['profileImageUrl'] ?? currentUser.photoURL;
            userBloodGroup = data['bloodGroup'] ?? "";
            userAddress = data['address'] ?? "";
            userAge = data['age'] ?? "";
            isLoading = false;
          });
        } else if (mounted) {
          setState(() {
            userName = currentUser.displayName ?? "User";
            userEmail = currentUser.email ?? "";
            userPhone = "";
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

  Future<void> _updateUserName(String newName) async {
    if (newName.trim().isEmpty) return;

    setState(() {
      userName = newName.trim();
    });

    try {
      await _firestore.collection('users').doc(userId).update({
        'fullName': newName.trim(),
        'name': newName.trim(),
      });
      if (mounted) {
        _showSnackBar(context, "Name updated successfully!");
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(context, "Failed to update name");
        _loadUserData();
      }
    }
  }

  Future<void> _updateUserPhone(String newPhone) async {
    if (newPhone.trim().isEmpty) return;

    setState(() {
      userPhone = newPhone.trim();
    });

    try {
      await _firestore.collection('users').doc(userId).update({
        'phone': newPhone.trim(),
        'phoneNumber': newPhone.trim(),
      });
      if (mounted) {
        _showSnackBar(context, "Phone number updated successfully!");
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(context, "Failed to update phone");
        _loadUserData();
      }
    }
  }

  Future<void> _updateUserAddress(String newAddress) async {
    if (newAddress.trim().isEmpty) return;

    setState(() {
      userAddress = newAddress.trim();
    });

    try {
      await _firestore.collection('users').doc(userId).update({
        'address': newAddress.trim(),
      });
      if (mounted) {
        _showSnackBar(context, "Address updated successfully!");
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(context, "Failed to update address");
        _loadUserData();
      }
    }
  }

  // ✅ Add Delivery Role Method
  Future<void> _addDeliveryRole() async {
    final result = await _showDeliveryFormDialog();
    if (result == null) return;

    setState(() {
      _isAddingDelivery = true;
    });

    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      // Get existing roles
      List<dynamic> existingRoles = userData['roles'] ?? ['student'];

      // Add delivery role if not exists
      if (!existingRoles.contains('delivery')) {
        existingRoles.add('delivery');
      }

      // Prepare delivery data
      final deliveryData = {
        'studentId': result['studentId'],
        'vehicleType': result['vehicleType'],
        'isVerified': true,
        'deliveryStatus': 'active',
        'totalDeliveries': 0,
        'rating': 0.0,
        'joinedAt': DateTime.now().toIso8601String(),
      };

      // Update Firestore
      await _firestore.collection('users').doc(userId).update({
        'roles': existingRoles,
        'delivery': deliveryData,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update Provider
      final roleProvider =
          Provider.of<RoleSwitchProvider>(context, listen: false);
      roleProvider.setUserRoles(existingRoles.cast<String>());

      if (mounted) {
        _showSnackBar(context,
            "✅ Delivery role added! You can now switch to Delivery mode.");

        // Optional: Ask user if they want to switch now
        _showSwitchNowDialog();
      }
    } catch (e) {
      print('Error adding delivery role: $e');
      if (mounted) {
        _showSnackBar(context, "Error: ${e.toString()}");
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAddingDelivery = false;
        });
      }
    }
  }

  void _showSwitchNowDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delivery Role Added!'),
        content: const Text('Would you like to switch to Delivery mode now?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Stay in Student'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to Delivery screen
              final roleProvider =
                  Provider.of<RoleSwitchProvider>(context, listen: false);
              roleProvider.switchRole();
              Navigator.pushReplacementNamed(context, '/delivery-dashboard');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff0A7A43),
            ),
            child: const Text('Switch to Delivery'),
          ),
        ],
      ),
    );
  }

  Future<Map<String, String>?> _showDeliveryFormDialog() async {
    final TextEditingController studentIdController = TextEditingController();
    String selectedVehicle = 'Bicycle';
    final List<String> vehicles = ['Bicycle', 'Motorcycle', 'Scooter'];

    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Become a Delivery Partner'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide the following information:'),
            const SizedBox(height: 16),
            TextField(
              controller: studentIdController,
              decoration: const InputDecoration(
                labelText: 'Student ID *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedVehicle,
              decoration: const InputDecoration(
                labelText: 'Vehicle Type *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pedal_bike),
              ),
              items: vehicles.map((vehicle) {
                return DropdownMenuItem(
                  value: vehicle,
                  child: Text(vehicle),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) selectedVehicle = value;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (studentIdController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter Student ID')),
                );
                return;
              }
              Navigator.pop(context, {
                'studentId': studentIdController.text.trim(),
                'vehicleType': selectedVehicle,
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff0A7A43),
            ),
            child: const Text('Add Delivery Role'),
          ),
        ],
      ),
    );
  }

  void _showEditNameDialog() {
    _nameController.text = userName;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Edit Name"),
        content: TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: "Full Name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff0A7A43),
            ),
            onPressed: () {
              Navigator.pop(context);
              _updateUserName(_nameController.text);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showEditPhoneDialog() {
    _phoneController.text = userPhone;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Edit Phone Number"),
        content: TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: "Phone Number",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff0A7A43),
            ),
            onPressed: () {
              Navigator.pop(context);
              _updateUserPhone(_phoneController.text);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showEditAddressDialog() {
    _addressController.text = userAddress;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Edit Delivery Address"),
        content: TextField(
          controller: _addressController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: "Delivery Address",
            hintText: "Enter your full address",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff0A7A43),
            ),
            onPressed: () {
              Navigator.pop(context);
              _updateUserAddress(_addressController.text);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleProvider = Provider.of<RoleSwitchProvider>(context);

    // ✅ Check if user already has multiple roles
    final bool hasMultipleRoles = roleProvider.hasMultipleRoles;
    final bool canAddDelivery = !hasMultipleRoles && !_isAddingDelivery;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    final profileSize = isSmallScreen ? 100.0 : (isTablet ? 120.0 : 130.0);
    final profileRadius = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);
    final editIconSize = isSmallScreen ? 32.0 : (isTablet ? 36.0 : 40.0);
    final editIconInnerSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final userNameSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 34.0);
    final userInfoSize = isSmallScreen ? 14.0 : (isTablet ? 16.0 : 18.0);
    final penIconSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final buttonHeight = isSmallScreen ? 48.0 : (isTablet ? 52.0 : 55.0);
    final buttonFontSize = isSmallScreen ? 16.0 : (isTablet ? 17.0 : 18.0);
    final sectionTitleFontSize =
        isSmallScreen ? 22.0 : (isTablet ? 25.0 : 28.0);
    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final spacingLarge = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 30.0);
    final padding = isSmallScreen ? 16.0 : (isTablet ? 20.0 : 24.0);

    return Scaffold(
      backgroundColor: const Color(0xffF6F6F6),
      appBar: AppBar(
        backgroundColor: const Color(0xffF6F6F6),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          "Profile",
          style: TextStyle(
            color: const Color(0xff0A7A43),
            fontWeight: FontWeight.bold,
            fontSize: isSmallScreen ? 24 : 30,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xff0A7A43)),
            onPressed: () {
              _showSnackBar(context, "Settings - Coming Soon");
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xff0A7A43),
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.all(padding),
              child: Column(
                children: [
                  // Profile Image
                  Stack(
                    children: [
                      Container(
                        height: profileSize,
                        width: profileSize,
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(profileRadius),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(profileRadius),
                          child: profileImageUrl != null &&
                                  profileImageUrl!.isNotEmpty
                              ? Image.network(
                                  profileImageUrl!,
                                  fit: BoxFit.cover,
                                  width: profileSize,
                                  height: profileSize,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.green.shade100,
                                      child: Icon(
                                        Icons.person,
                                        size: profileSize * 0.5,
                                        color: Colors.white,
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  color: Colors.green.shade100,
                                  child: Icon(
                                    Icons.person,
                                    size: profileSize * 0.5,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () {
                            _showImagePickerDialog(context);
                          },
                          child: Container(
                            height: editIconSize,
                            width: editIconSize,
                            decoration: BoxDecoration(
                              color: const Color(0xff0A7A43),
                              borderRadius:
                                  BorderRadius.circular(editIconSize / 2),
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: editIconInnerSize,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingMedium),

                  // Name with Edit Icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        userName.isNotEmpty ? userName : "User",
                        style: TextStyle(
                          fontSize: userNameSize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      GestureDetector(
                        onTap: _showEditNameDialog,
                        child: Icon(
                          Icons.edit,
                          color: const Color(0xff0A7A43),
                          size: penIconSize,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingSmall),

                  // Email (no edit)
                  Text(
                    userEmail.isNotEmpty ? userEmail : "No email provided",
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: userInfoSize,
                    ),
                  ),
                  SizedBox(height: spacingSmall),

                  // Phone with Edit Icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        userPhone.isNotEmpty ? userPhone : "No phone number",
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: userInfoSize,
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      GestureDetector(
                        onTap: _showEditPhoneDialog,
                        child: Icon(
                          Icons.edit,
                          color: const Color(0xff0A7A43),
                          size: penIconSize,
                        ),
                      ),
                    ],
                  ),

                  // Blood Group
                  if (userBloodGroup.isNotEmpty) ...[
                    SizedBox(height: spacingSmall),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacingMedium,
                        vertical: spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff0A7A43).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Blood Group: $userBloodGroup",
                        style: TextStyle(
                          color: const Color(0xff0A7A43),
                          fontSize: userInfoSize - 2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],

                  SizedBox(height: spacingLarge),

                  // ✅ BECOME A DELIVERY PARTNER BUTTON (শুধু single role student দেখাবে)
                  if (canAddDelivery)
                    Padding(
                      padding: EdgeInsets.only(bottom: spacingLarge),
                      child: SizedBox(
                        width: double.infinity,
                        height: buttonHeight,
                        child: ElevatedButton.icon(
                          onPressed: _addDeliveryRole,
                          icon: const Icon(Icons.delivery_dining),
                          label: const Text(
                            'Become a Delivery Partner',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff0A7A43),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // ✅ Show message if already has multiple roles
                  if (hasMultipleRoles)
                    Container(
                      margin: EdgeInsets.only(bottom: spacingLarge),
                      padding: EdgeInsets.symmetric(
                        horizontal: spacingMedium,
                        vertical: spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green, size: 20),
                          SizedBox(width: spacingSmall),
                          Expanded(
                            child: Text(
                              'You already have multiple roles. Use the switch button to change mode.',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 12 : 13,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Stats Row
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: "24",
                          subtitle: "Orders",
                          isSmallScreen: isSmallScreen,
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      Expanded(
                        child: StatCard(
                          title: "৳5,280",
                          subtitle: "Spent",
                          isSmallScreen: isSmallScreen,
                        ),
                      ),
                      SizedBox(width: spacingSmall),
                      Expanded(
                        child: StatCard(
                          title: "Jan 2024",
                          subtitle: "Joined",
                          isSmallScreen: isSmallScreen,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacingLarge),

                  _sectionTitle("Delivery Address",
                      action: null, sectionTitleFontSize: sectionTitleFontSize),
                  SizedBox(height: spacingMedium),

                  // Delivery Address Card
                  _infoCard(
                    icon: Icons.location_on_outlined,
                    title: "Campus Address",
                    subtitle: userAddress.isNotEmpty
                        ? userAddress
                        : "No address added. Tap to add.",
                    note: "Tap to edit",
                    isSmallScreen: isSmallScreen,
                    onTap: _showEditAddressDialog,
                  ),
                  SizedBox(height: spacingLarge),

                  _sectionTitle("Payment Methods",
                      sectionTitleFontSize: sectionTitleFontSize),
                  SizedBox(height: spacingMedium),

                  _paymentCard(
                    icon: Icons.payments_outlined,
                    title: "Cash on Delivery",
                    subtitle: "Pay with cash when food arrives",
                    active: true,
                    isSmallScreen: isSmallScreen,
                  ),
                  SizedBox(height: spacingMedium),

                  _paymentCard(
                    icon: Icons.account_balance_wallet_outlined,
                    title: "bKash",
                    subtitle: "Coming soon",
                    active: false,
                    isSmallScreen: isSmallScreen,
                  ),
                  SizedBox(height: spacingLarge),

                  _sectionTitle("App Settings",
                      sectionTitleFontSize: sectionTitleFontSize),
                  SizedBox(height: spacingMedium),

                  // App Settings Container
                  Container(
                    decoration: _cardDecoration(),
                    child: Column(
                      children: [
                        SwitchTile(
                          icon: Icons.notifications_none,
                          title: "Push Notifications",
                          value: notificationEnabled,
                          onChanged: (value) {
                            setState(() {
                              notificationEnabled = value;
                            });
                            _showSnackBar(
                                context,
                                notificationEnabled
                                    ? "Notifications: ON"
                                    : "Notifications: OFF");
                          },
                          isSmallScreen: isSmallScreen,
                        ),
                        const Divider(height: 1),
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            leading: const Icon(Icons.language),
                            title: Text("Language",
                                style: TextStyle(
                                    fontSize: isSmallScreen ? 14 : 16)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("English",
                                    style: TextStyle(
                                        fontSize: isSmallScreen ? 12 : 14)),
                                const SizedBox(width: 5),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () {
                              _showSnackBar(
                                  context, "Change Language - Coming Soon");
                            },
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchTile(
                          icon: Icons.dark_mode_outlined,
                          title: "Dark Mode",
                          value: darkMode,
                          onChanged: (value) {
                            setState(() {
                              darkMode = value;
                            });
                            _showSnackBar(context,
                                darkMode ? "Dark Mode: ON" : "Dark Mode: OFF");
                          },
                          isSmallScreen: isSmallScreen,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacingLarge),

                  _menuCard(isSmallScreen: isSmallScreen),
                  SizedBox(height: spacingLarge * 1.5),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: buttonHeight,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showLogoutDialog(context);
                      },
                      icon: Icon(
                        Icons.logout,
                        color: Colors.red,
                        size: buttonFontSize,
                      ),
                      label: Text(
                        "Logout",
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: buttonFontSize,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: Colors.red,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: spacingLarge),
                  Text(
                    "CampusEats v1.0.0",
                    style: TextStyle(
                        color: Colors.grey, fontSize: isSmallScreen ? 10 : 12),
                  ),
                  SizedBox(height: spacingMedium),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title,
      {String? action, required double sectionTitleFontSize}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: sectionTitleFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: () {
              _showSnackBar(context, "$action - Coming Soon");
            },
            child: Text(
              action,
              style: const TextStyle(
                color: Color(0xff0A7A43),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(.08),
          blurRadius: 8,
        ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String note,
    required bool isSmallScreen,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon,
                    color: Colors.green, size: isSmallScreen ? 20 : 24),
              ),
              SizedBox(width: isSmallScreen ? 12 : 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmallScreen ? 16 : 18,
                      ),
                    ),
                    Text(subtitle,
                        style: TextStyle(fontSize: isSmallScreen ? 12 : 14)),
                    SizedBox(height: isSmallScreen ? 3 : 5),
                    Text(
                      note,
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                        fontSize: isSmallScreen ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: Colors.grey, size: isSmallScreen ? 18 : 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool active,
    required bool isSmallScreen,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _showSnackBar(context, "$title - Coming Soon");
        },
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Icon(icon,
                  color: active ? Colors.green : Colors.grey,
                  size: isSmallScreen ? 22 : 24),
              SizedBox(width: isSmallScreen ? 12 : 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(fontSize: isSmallScreen ? 14 : 16)),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: isSmallScreen ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 8 : 10,
                    vertical: isSmallScreen ? 3 : 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "ACTIVE",
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: isSmallScreen ? 9 : 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuCard({required bool isSmallScreen}) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: () {
          _showSnackBar(context, "Help Center - Coming Soon");
        },
        borderRadius: BorderRadius.circular(15),
        child: Container(
          decoration: _cardDecoration(),
          child: Column(
            children: [
              MenuTile("Help Center", isSmallScreen: isSmallScreen),
              const Divider(height: 1),
              MenuTile("Terms of Service", isSmallScreen: isSmallScreen),
              const Divider(height: 1),
              MenuTile("Privacy Policy", isSmallScreen: isSmallScreen),
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePickerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text("Upload Profile Picture"),
          content:
              const Text("Choose an option to update your profile picture."),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showSnackBar(context, "Camera - Coming Soon");
              },
              child: const Text("Take Photo"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showSnackBar(context, "Gallery - Coming Soon");
              },
              child: const Text("Choose from Gallery"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("Cancel"),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xff0A7A43),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("Logout"),
          content: const Text("Are you sure you want to logout?"),
          actions: [
            TextButton(
              onPressed: () {
                if (mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                if (mounted) {
                  Navigator.pop(dialogContext);
                }
                await _auth.signOut();
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/login',
                    (Route<dynamic> route) => false,
                  );
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text("Logout"),
            ),
          ],
        );
      },
    );
  }
}

// ==========================
// STAT CARD
// ==========================
class StatCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSmallScreen;

  const StatCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isSmallScreen ? 75 : 90,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: const Color(0xff0A7A43),
              fontSize: isSmallScreen ? 18 : 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: isSmallScreen ? 11 : 13),
          ),
        ],
      ),
    );
  }
}

// ==========================
// MENU TILE
// ==========================
class MenuTile extends StatelessWidget {
  final String title;
  final bool isSmallScreen;

  const MenuTile(this.title, {super.key, required this.isSmallScreen});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.chevron_right),
      title: Text(title, style: TextStyle(fontSize: isSmallScreen ? 14 : 16)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$title - Coming Soon"),
            backgroundColor: const Color(0xff0A7A43),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    );
  }
}

// ==========================
// SWITCH TILE
// ==========================
class SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isSmallScreen;

  const SwitchTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: isSmallScreen ? 20 : 24),
      title: Text(title, style: TextStyle(fontSize: isSmallScreen ? 14 : 16)),
      trailing: Switch(
        activeColor: Colors.green,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
