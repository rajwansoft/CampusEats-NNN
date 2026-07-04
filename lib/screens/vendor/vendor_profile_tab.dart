import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:async';
import '/services/user_service.dart'; // ✅ UserService ইম্পোর্ট

class VendorProfileTab extends StatefulWidget {
  const VendorProfileTab({super.key});

  @override
  State<VendorProfileTab> createState() => _VendorProfileTabState();
}

class _VendorProfileTabState extends State<VendorProfileTab> {
  bool isLoading = true;
  bool isUploading = false;
  String? errorMessage;

  // Vendor Data
  VendorData? vendorData;
  String vendorId = "";

  // 🔥 UserService Instance
  final UserService _userService = UserService();

  // Controllers
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _timingController = TextEditingController();
  final TextEditingController _cuisineController = TextEditingController();
  final TextEditingController _prepTimeController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Color Constants
  static const Color primaryGreen = Color(0xFF0D6B3D);
  static const Color lightGreen = Color(0xFF66C58B);
  static const Color bgColor = Color(0xFFF5F6F7);
  static const Color cardBg = Colors.white;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _vendorStreamSubscription;

  @override
  void initState() {
    super.initState();
    _initializeVendor();
  }

  @override
  void dispose() {
    _vendorStreamSubscription?.cancel();
    _addressController.dispose();
    _phoneController.dispose();
    _timingController.dispose();
    _cuisineController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  // ==========================
  // INITIALIZE VENDOR (Using UserService)
  // ==========================
  Future<void> _initializeVendor() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      User? currentUser = _auth.currentUser;

      if (currentUser == null) {
        setState(() {
          isLoading = false;
          errorMessage = "Please login first";
        });
        return;
      }

      vendorId = currentUser.uid;
      print("✅ Vendor ID: $vendorId");

      // 🔥 FIRST: Get user data from UserService
      Map<String, dynamic>? userData = await _userService.getCurrentUserData();
      print("📊 User data from UserService: $userData");

      // 🔥 SECOND: Get vendor data from vendors collection
      DocumentSnapshot<Map<String, dynamic>> vendorDoc =
          await _firestore.collection('vendors').doc(vendorId).get();

      print("📄 Vendor document exists: ${vendorDoc.exists}");

      if (!vendorDoc.exists) {
        print("⚠️ Vendor document not found, creating new one...");
        await _createDefaultVendor(currentUser, userData);
        print("✅ Default vendor created");

        // Fetch again after creation
        vendorDoc = await _firestore.collection('vendors').doc(vendorId).get();

        if (vendorDoc.exists) {
          final data = vendorDoc.data()!;
          print("📊 New vendor data: $data");

          if (mounted) {
            setState(() {
              vendorData = VendorData.fromMap(data, userData);
              isLoading = false;
              errorMessage = null;
            });
          }
        }
      } else {
        print("✅ Vendor document found");
        final data = vendorDoc.data()!;
        print("📊 Vendor data: $data");

        if (mounted) {
          setState(() {
            vendorData = VendorData.fromMap(data, userData);
            isLoading = false;
            errorMessage = null;
          });
        }
      }

      // Start listening to real-time updates
      _listenToVendorUpdates();
    } catch (e) {
      print("❌ Error initializing vendor: $e");
      setState(() {
        isLoading = false;
        errorMessage = "Error loading profile: $e";
      });
    }
  }

  // ==========================
  // CREATE DEFAULT VENDOR (Using UserService data)
  // ==========================
  Future<void> _createDefaultVendor(
      User user, Map<String, dynamic>? userData) async {
    // 🔥 Get data from UserService if available
    String fullName =
        userData?['fullName'] ?? user.displayName ?? 'My Restaurant';
    String email = userData?['email'] ?? user.email ?? '';
    String phone = userData?['phone'] ?? user.phoneNumber ?? '';
    String universityName = userData?['universityName'] ?? '';

    // 🔥 Get role data if available
    Map<String, dynamic>? roleData = userData?['roleData'];
    Map<String, dynamic>? vendorRoleData = roleData?['vendor'];

    String shopName = vendorRoleData?['shopName'] ?? fullName;
    String shopAddress = vendorRoleData?['shopAddress'] ?? '';
    String businessLicense = vendorRoleData?['businessLicense'] ?? '';
    String vendorStatus = vendorRoleData?['vendorStatus'] ?? 'approved';

    final defaultData = {
      // Vendor specific fields
      'shopName': shopName,
      'shopAddress': shopAddress,
      'businessLicense': businessLicense,
      'vendorStatus': vendorStatus,
      'isOpen': true,
      'isFeatured': false,
      'avgPrice': '250',
      'deliveryTime': '25 min',
      'distance': '500m',
      'image': '',
      'coverImageUrl': '',
      'logoImageUrl': '',

      // From UserService data
      'phone': phone,
      'ownerName': fullName,
      'ownerEmail': email,
      'ownerPhone': phone,
      'universityName': universityName,

      // Default fields
      'rating': '0',
      'reviews': '0',
      'timing': '10:00 AM - 10:00 PM (Everyday)',
      'cuisine': '',
      'todayEarning': '0',
      'todayOrders': '0',
      'weekEarning': '0',
      'weekOrders': '0',
      'preparationTime': '15',
      'autoAccept': true,
      'holidayMode': false,
      'category': shopName.split(' ').first,

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      await _firestore.collection('vendors').doc(vendorId).set(defaultData);
      print("✅ Default vendor created with UserService data");
    } catch (e) {
      print("❌ Error creating default vendor: $e");
      rethrow;
    }
  }

  // ==========================
  // LISTEN TO REAL-TIME UPDATES
  // ==========================
  void _listenToVendorUpdates() {
    _vendorStreamSubscription?.cancel();

    print("👂 Listening to vendor updates for: $vendorId");

    _vendorStreamSubscription = _firestore
        .collection('vendors')
        .doc(vendorId)
        .snapshots()
        .listen((DocumentSnapshot<Map<String, dynamic>> snapshot) async {
      print("📡 Real-time update received");

      if (snapshot.exists) {
        final data = snapshot.data()!;
        print("📊 Updated vendor data: $data");

        // 🔥 Get user data for additional info
        Map<String, dynamic>? userData =
            await _userService.getCurrentUserData();

        if (mounted) {
          setState(() {
            vendorData = VendorData.fromMap(data, userData);
            isLoading = false;
            errorMessage = null;
          });
        }
      } else {
        print("⚠️ Document doesn't exist");
        if (mounted) {
          setState(() {
            isLoading = false;
            errorMessage = "Vendor document not found";
          });
        }
      }
    }, onError: (error) {
      print("❌ Error listening to vendor updates: $error");
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = "Failed to load vendor data: $error";
        });
      }
    });
  }

  // ==========================
  // UPDATE FIELD (Using UserService for cross-data)
  // ==========================
  Future<void> _updateField(String field, String value) async {
    if (value.trim().isEmpty) {
      _showSnackBar("⚠️ Please enter a value", isError: true);
      return;
    }

    try {
      // Map UI field names to Firestore field names
      String firestoreField = field;
      bool updateUserService = false;

      switch (field) {
        case 'address':
          firestoreField = 'shopAddress';
          break;
        case 'restaurantName':
          firestoreField = 'shopName';
          // Also update in UserService if needed
          updateUserService = true;
          break;
        case 'phone':
          firestoreField = 'phone';
          // Also update in UserService
          updateUserService = true;
          break;
        case 'timing':
          firestoreField = 'timing';
          break;
        case 'cuisine':
          firestoreField = 'cuisine';
          break;
        case 'preparationTime':
          firestoreField = 'preparationTime';
          break;
      }

      // Update in vendors collection
      await _firestore.collection('vendors').doc(vendorId).update({
        firestoreField: value.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 🔥 Also update in UserService if needed
      if (updateUserService && field == 'phone') {
        await _userService.updateUserProfile(phone: value.trim());
      }
      if (updateUserService && field == 'restaurantName') {
        // Update fullName in UserService
        await _userService.updateUserProfile(fullName: value.trim());
      }

      _showSnackBar("✅ ${_getFieldName(field)} updated successfully!");
    } catch (e) {
      _showSnackBar("❌ Failed to update: $e", isError: true);
    }
  }

  String _getFieldName(String field) {
    switch (field) {
      case 'address':
        return 'Address';
      case 'phone':
        return 'Phone';
      case 'timing':
        return 'Timing';
      case 'cuisine':
        return 'Cuisine';
      case 'preparationTime':
        return 'Preparation Time';
      default:
        return field;
    }
  }

  // ==========================
  // TOGGLE SETTINGS
  // ==========================
  Future<void> _toggleSetting(String field, bool value) async {
    try {
      await _firestore.collection('vendors').doc(vendorId).update({
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      String message = field == 'autoAccept'
          ? value
              ? "✅ Auto Accept Orders: ON"
              : "❌ Auto Accept Orders: OFF"
          : value
              ? "🌙 Holiday Mode: ON (Store Closed)"
              : "☀️ Holiday Mode: OFF (Store Open)";

      _showSnackBar(message);
    } catch (e) {
      _showSnackBar("❌ Failed to update setting: $e", isError: true);
    }
  }

  // ==========================
  // UPLOAD PROFILE IMAGE
  // ==========================
  Future<void> _uploadProfileImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      setState(() => isUploading = true);

      final ref = _storage.ref().child('vendor_logos/$vendorId.jpg');
      await ref.putFile(File(image.path));
      final downloadUrl = await ref.getDownloadURL();

      await _firestore.collection('vendors').doc(vendorId).update({
        'logoImageUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() => isUploading = false);
      _showSnackBar("✅ Profile picture updated successfully!");
    } catch (e) {
      setState(() => isUploading = false);
      _showSnackBar("❌ Failed to upload image: $e", isError: true);
    }
  }

  // ==========================
  // UPLOAD COVER IMAGE
  // ==========================
  Future<void> _uploadCoverImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      setState(() => isUploading = true);

      final ref = _storage.ref().child('vendor_covers/$vendorId.jpg');
      await ref.putFile(File(image.path));
      final downloadUrl = await ref.getDownloadURL();

      await _firestore.collection('vendors').doc(vendorId).update({
        'coverImageUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() => isUploading = false);
      _showSnackBar("✅ Cover image updated successfully!");
    } catch (e) {
      setState(() => isUploading = false);
      _showSnackBar("❌ Failed to upload cover image: $e", isError: true);
    }
  }

  // ==========================
  // SHOW EDIT DIALOG
  // ==========================
  void _showEditDialog(String title, String field, String currentValue) {
    final controller = TextEditingController(text: currentValue);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.edit, color: primaryGreen),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: title,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryGreen, width: 2),
            ),
          ),
          maxLines: field == 'address' ? 3 : 1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              _updateField(field, controller.text);
            },
            child: const Text(
              "Save",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================
  // SHOW SNACKBAR
  // ==========================
  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.red : primaryGreen,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ==========================
  // LOGOUT
  // ==========================
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _auth.signOut();
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/login',
                  (Route<dynamic> route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Logout",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================
  // UI WIDGETS (Same as before)
  // ==========================
  Widget _buildEmptyProfile(double logoIconSize) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate,
            size: logoIconSize - 10,
            color: primaryGreen,
          ),
          const SizedBox(height: 4),
          Text(
            "Tap to add\nprofile photo",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: logoIconSize / 4,
              color: primaryGreen,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onEdit,
    required bool isSmallScreen,
    required double infoTextSize,
    bool isLast = false,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: primaryGreen, size: infoTextSize + 2),
          ),
          SizedBox(width: isSmallScreen ? 10 : 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: infoTextSize - 2,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? "Not provided" : value,
                  style: TextStyle(
                    fontSize: infoTextSize,
                    fontWeight:
                        value.isEmpty ? FontWeight.w400 : FontWeight.w500,
                    color:
                        value.isEmpty ? Colors.grey.shade500 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.edit,
                color: primaryGreen,
                size: infoTextSize - 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningCard({
    required String title,
    required String amount,
    required String orders,
    required Color color,
    required IconData icon,
    required bool isSmallScreen,
    required double earningAmountSize,
    required double infoTextSize,
  }) {
    return GestureDetector(
      onTap: () {
        _showSnackBar("$title - Coming Soon");
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, color.withOpacity(0.6)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: primaryGreen, size: infoTextSize + 4),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: infoTextSize,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 6 : 10),
            Text(
              amount,
              style: TextStyle(
                fontSize: earningAmountSize,
                fontWeight: FontWeight.bold,
                color: primaryGreen,
              ),
            ),
            Text(
              orders,
              style: TextStyle(
                fontSize: infoTextSize - 2,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required bool isSmallScreen,
    required double infoTextSize,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: () {
        _showSnackBar("$title - Coming Soon");
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 20,
          vertical: isSmallScreen ? 6 : 8,
        ),
        padding: EdgeInsets.all(isSmallScreen ? 14 : 20),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (iconColor ?? primaryGreen).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: iconColor ?? primaryGreen,
                size: infoTextSize + 4,
              ),
            ),
            SizedBox(width: isSmallScreen ? 10 : 15),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: infoTextSize + 2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Colors.grey.shade400,
              size: infoTextSize + 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsRow({
    required IconData icon,
    required String title,
    required String? value,
    required bool hasSwitch,
    required bool switchValue,
    required VoidCallback onSwitchChanged,
    required VoidCallback onEdit,
    required bool isSmallScreen,
    required double infoTextSize,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: primaryGreen, size: infoTextSize + 2),
          ),
          SizedBox(width: isSmallScreen ? 8 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: infoTextSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (value != null)
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: infoTextSize - 2,
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
          ),
          if (hasSwitch)
            Switch(
              value: switchValue,
              onChanged: (_) => onSwitchChanged(),
              activeColor: primaryGreen,
              activeTrackColor: lightGreen,
            )
          else if (value != null)
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: primaryGreen,
                        fontWeight: FontWeight.w600,
                        fontSize: infoTextSize - 2,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.edit,
                      color: primaryGreen,
                      size: infoTextSize - 4,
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
  // MAIN BUILD METHOD
  // ==========================
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive sizes
    final appBarPadding = isSmallScreen ? 12.0 : (isTablet ? 15.0 : 18.0);
    final titleSize = isSmallScreen ? 22.0 : (isTablet ? 26.0 : 28.0);
    final iconSize = isSmallScreen ? 22.0 : (isTablet ? 24.0 : 26.0);
    final coverHeight = isSmallScreen ? 160.0 : (isTablet ? 180.0 : 200.0);
    final logoSize = isSmallScreen ? 90.0 : (isTablet ? 100.0 : 110.0);
    final logoIconSize = isSmallScreen ? 35.0 : (isTablet ? 40.0 : 45.0);
    final cameraIconSize = isSmallScreen ? 32.0 : (isTablet ? 36.0 : 40.0);
    final cameraIconInner = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final restaurantNameSize = isSmallScreen ? 26.0 : (isTablet ? 30.0 : 34.0);
    final infoTextSize = isSmallScreen ? 13.0 : (isTablet ? 15.0 : 16.0);
    final sectionTitleSize = isSmallScreen ? 18.0 : (isTablet ? 22.0 : 24.0);
    final earningAmountSize = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 30.0);
    final buttonHeight = isSmallScreen ? 50.0 : (isTablet ? 55.0 : 60.0);
    final buttonFontSize = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 22.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final spacingLarge = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);

    // Show loading state
    if (isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                color: primaryGreen,
              ),
              const SizedBox(height: 16),
              Text(
                "Loading profile...",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show error state
    if (errorMessage != null) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 60,
              ),
              const SizedBox(height: 16),
              Text(
                "Failed to load profile",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initializeVendor,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Retry",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show main content (same as before)
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  /// APP BAR
                  Padding(
                    padding: EdgeInsets.all(appBarPadding),
                    child: Row(
                      children: [
                        const SizedBox(width: 40),
                        Expanded(
                          child: Center(
                            child: Text(
                              "Restaurant Profile",
                              style: TextStyle(
                                fontSize: titleSize,
                                fontWeight: FontWeight.bold,
                                color: primaryGreen,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            _showSnackBar("Settings - Coming Soon");
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primaryGreen.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.settings,
                              color: primaryGreen,
                              size: iconSize,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// COVER IMAGE
                  GestureDetector(
                    onTap: isUploading ? null : _uploadCoverImage,
                    child: Stack(
                      children: [
                        Container(
                          height: coverHeight,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: vendorData?.coverImageUrl != null &&
                                      vendorData!.coverImageUrl!.isNotEmpty
                                  ? NetworkImage(vendorData!.coverImageUrl!)
                                  : const NetworkImage(
                                      "https://images.unsplash.com/photo-1517248135467-4c7edcad34c4",
                                    ) as ImageProvider,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Container(
                          height: coverHeight,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.3),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: Container(
                            height: cameraIconSize,
                            width: cameraIconSize,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            child: isUploading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: cameraIconInner,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// PROFILE LOGO
                  SizedBox(height: spacingMedium),
                  GestureDetector(
                    onTap: isUploading ? null : _uploadProfileImage,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          height: logoSize,
                          width: logoSize,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: primaryGreen,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primaryGreen.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: vendorData?.logoImageUrl != null &&
                                  vendorData!.logoImageUrl!.isNotEmpty
                              ? ClipOval(
                                  child: Image.network(
                                    vendorData!.logoImageUrl!,
                                    fit: BoxFit.cover,
                                    width: logoSize,
                                    height: logoSize,
                                    errorBuilder: (context, error, stackTrace) {
                                      return _buildEmptyProfile(logoIconSize);
                                    },
                                  ),
                                )
                              : _buildEmptyProfile(logoIconSize),
                        ),
                        if (isUploading)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: primaryGreen,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  SizedBox(height: spacingSmall),

                  /// RESTAURANT NAME
                  Text(
                    vendorData?.restaurantName ?? "Restaurant Name",
                    style: TextStyle(
                      fontSize: restaurantNameSize,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: spacingSmall),

                  /// STATUS AND RATING
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: spacingSmall,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingSmall + 4,
                          vertical: spacingSmall - 4,
                        ),
                        decoration: BoxDecoration(
                          color: vendorData?.holidayMode ?? false
                              ? Colors.red.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: vendorData?.holidayMode ?? false
                                ? Colors.red.shade200
                                : Colors.green.shade200,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              vendorData?.holidayMode ?? false
                                  ? Icons.close
                                  : Icons.check_circle,
                              color: vendorData?.holidayMode ?? false
                                  ? Colors.red
                                  : primaryGreen,
                              size: infoTextSize - 2,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              vendorData?.holidayMode ?? false
                                  ? "Closed"
                                  : "Open",
                              style: TextStyle(
                                color: vendorData?.holidayMode ?? false
                                    ? Colors.red
                                    : primaryGreen,
                                fontWeight: FontWeight.w600,
                                fontSize: infoTextSize - 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacingSmall + 4,
                          vertical: spacingSmall - 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.orange.shade200,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.orange,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              "${vendorData?.rating ?? '0'} (${vendorData?.reviews ?? '0'} reviews)",
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontWeight: FontWeight.w600,
                                fontSize: infoTextSize - 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: spacingLarge),

                  /// INFO CARD
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    margin: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 20),
                    padding: EdgeInsets.all(isSmallScreen ? 14 : 20),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: primaryGreen.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 24,
                              decoration: BoxDecoration(
                                color: primaryGreen,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Store Information",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: sectionTitleSize,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: spacingMedium),
                        _buildInfoRow(
                          icon: Icons.location_on,
                          label: "Address",
                          value: vendorData?.address ?? "",
                          onEdit: () => _showEditDialog("Edit Address",
                              "address", vendorData?.address ?? ""),
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                        ),
                        _buildInfoRow(
                          icon: Icons.phone,
                          label: "Phone",
                          value: vendorData?.phone ?? "",
                          onEdit: () => _showEditDialog(
                              "Edit Phone", "phone", vendorData?.phone ?? ""),
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                        ),
                        _buildInfoRow(
                          icon: Icons.access_time,
                          label: "Timing",
                          value: vendorData?.timing ?? "",
                          onEdit: () => _showEditDialog("Edit Timing", "timing",
                              vendorData?.timing ?? ""),
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                        ),
                        _buildInfoRow(
                          icon: Icons.restaurant,
                          label: "Cuisine",
                          value: vendorData?.cuisine ?? "",
                          onEdit: () => _showEditDialog("Edit Cuisine",
                              "cuisine", vendorData?.cuisine ?? ""),
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: spacingMedium),

                  /// EARNINGS SECTION
                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildEarningCard(
                            title: "Today's Earnings",
                            amount: "৳${vendorData?.todayEarning ?? '0'}",
                            orders: "${vendorData?.todayOrders ?? '0'} orders",
                            color: Colors.orange.shade100,
                            icon: Icons.today,
                            isSmallScreen: isSmallScreen,
                            earningAmountSize: earningAmountSize,
                            infoTextSize: infoTextSize,
                          ),
                        ),
                        SizedBox(width: isSmallScreen ? 10 : 15),
                        Expanded(
                          child: _buildEarningCard(
                            title: "This Week",
                            amount: "৳${vendorData?.weekEarning ?? '0'}",
                            orders: "${vendorData?.weekOrders ?? '0'} orders",
                            color: Colors.green.shade100,
                            icon: Icons.trending_up,
                            isSmallScreen: isSmallScreen,
                            earningAmountSize: earningAmountSize,
                            infoTextSize: infoTextSize,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: spacingLarge),

                  /// OPERATION SETTINGS
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    margin: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 20),
                    padding: EdgeInsets.all(isSmallScreen ? 14 : 20),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: primaryGreen.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 24,
                              decoration: BoxDecoration(
                                color: primaryGreen,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Operation Settings",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: sectionTitleSize,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: spacingMedium),
                        _buildSettingsRow(
                          icon: Icons.flash_on,
                          title: "Auto Accept Orders",
                          value: null,
                          hasSwitch: true,
                          switchValue: vendorData?.autoAccept ?? true,
                          onSwitchChanged: () {
                            _toggleSetting('autoAccept',
                                !(vendorData?.autoAccept ?? true));
                          },
                          onEdit: () {},
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                        ),
                        _buildSettingsRow(
                          icon: Icons.timer,
                          title: "Preparation Time",
                          value: "${vendorData?.preparationTime ?? '15'} min",
                          hasSwitch: false,
                          switchValue: false,
                          onSwitchChanged: () {},
                          onEdit: () {
                            _showEditDialog(
                              "Edit Preparation Time",
                              "preparationTime",
                              vendorData?.preparationTime ?? "15",
                            );
                          },
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                        ),
                        _buildSettingsRow(
                          icon: Icons.calendar_month,
                          title: "Holiday Mode",
                          value: null,
                          hasSwitch: true,
                          switchValue: vendorData?.holidayMode ?? false,
                          onSwitchChanged: () {
                            _toggleSetting('holidayMode',
                                !(vendorData?.holidayMode ?? false));
                          },
                          onEdit: () {},
                          isSmallScreen: isSmallScreen,
                          infoTextSize: infoTextSize,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: spacingMedium),

                  /// MENU TILES
                  _buildMenuTile(
                    icon: Icons.account_balance,
                    title: "Bank Account Details",
                    isSmallScreen: isSmallScreen,
                    infoTextSize: infoTextSize,
                  ),
                  _buildMenuTile(
                    icon: Icons.history,
                    title: "Payout History",
                    isSmallScreen: isSmallScreen,
                    infoTextSize: infoTextSize,
                  ),
                  _buildMenuTile(
                    icon: Icons.help_outline,
                    title: "Help & Support",
                    isSmallScreen: isSmallScreen,
                    infoTextSize: infoTextSize,
                    iconColor: Colors.blue,
                  ),

                  SizedBox(height: spacingLarge * 1.5),

                  /// LOGOUT BUTTON
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacingMedium),
                    child: SizedBox(
                      width: double.infinity,
                      height: buttonHeight,
                      child: OutlinedButton.icon(
                        onPressed: _showLogoutDialog,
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
                          side: const BorderSide(color: Colors.red, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: spacingMedium),

                  /// VERSION
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: primaryGreen.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "CampusEats Vendor v1.0.0",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: infoTextSize - 2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(height: spacingLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================
// VENDOR DATA MODEL (FIXED - Using UserService)
// ==========================
class VendorData {
  final String restaurantName;
  final String phone;
  final String address;
  final String rating;
  final String reviews;
  final String timing;
  final String cuisine;
  final String todayEarning;
  final String todayOrders;
  final String weekEarning;
  final String weekOrders;
  final String preparationTime;
  final bool autoAccept;
  final bool holidayMode;
  final String? coverImageUrl;
  final String? logoImageUrl;

  VendorData({
    required this.restaurantName,
    required this.phone,
    required this.address,
    required this.rating,
    required this.reviews,
    required this.timing,
    required this.cuisine,
    required this.todayEarning,
    required this.todayOrders,
    required this.weekEarning,
    required this.weekOrders,
    required this.preparationTime,
    required this.autoAccept,
    required this.holidayMode,
    this.coverImageUrl,
    this.logoImageUrl,
  });

  factory VendorData.fromMap(
      Map<String, dynamic> map, Map<String, dynamic>? userData) {
    // 🔥 Get data from vendors collection first, then fallback to userData
    String shopName = map['shopName']?.toString() ??
        map['restaurantName']?.toString() ??
        userData?['fullName'] ??
        userData?['shopName'] ??
        'Restaurant Name';

    String shopAddress = map['shopAddress']?.toString() ??
        map['address']?.toString() ??
        userData?['shopAddress'] ??
        '';

    String phone = map['phone']?.toString() ?? userData?['phone'] ?? '';

    return VendorData(
      restaurantName: shopName,
      address: shopAddress,
      phone: phone,
      rating: map['rating']?.toString() ?? '0',
      reviews: map['reviews']?.toString() ?? '0',
      timing: map['timing']?.toString() ?? '10:00 AM - 10:00 PM (Everyday)',
      cuisine: map['cuisine']?.toString() ?? '',
      todayEarning: map['todayEarning']?.toString() ?? '0',
      todayOrders: map['todayOrders']?.toString() ?? '0',
      weekEarning: map['weekEarning']?.toString() ?? '0',
      weekOrders: map['weekOrders']?.toString() ?? '0',
      preparationTime: map['preparationTime']?.toString() ?? '15',
      autoAccept: map['autoAccept'] ?? true,
      holidayMode: map['holidayMode'] ?? false,
      coverImageUrl: map['coverImageUrl']?.toString(),
      logoImageUrl: map['logoImageUrl']?.toString(),
    );
  }
}
