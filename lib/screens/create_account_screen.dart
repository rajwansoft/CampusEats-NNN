import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  // Password visibility
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  // Multiple role selection
  bool isStudent = true;
  bool isVendor = false;
  bool isDelivery = false;

  bool agreeTerms = false;
  bool isLoading = false;

  // Focus nodes
  final FocusNode _fullNameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _varsityNameFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  // Student focus nodes
  final FocusNode _studentIdFocusNode = FocusNode();
  final FocusNode _departmentFocusNode = FocusNode();
  final FocusNode _hallNameFocusNode = FocusNode();

  // Vendor focus nodes
  final FocusNode _businessLicenseFocusNode = FocusNode();
  final FocusNode _shopNameFocusNode = FocusNode();
  final FocusNode _shopAddressFocusNode = FocusNode();

  // Delivery focus nodes
  final FocusNode _deliveryStudentIdFocusNode = FocusNode();
  final FocusNode _vehicleTypeFocusNode = FocusNode();

  // Common controllers
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _varsityNameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Student controllers
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _hallNameController = TextEditingController();

  // Vendor controllers
  final TextEditingController _businessLicenseController =
      TextEditingController();
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _shopAddressController = TextEditingController();

  // Delivery controllers
  final TextEditingController _deliveryStudentIdController =
      TextEditingController();
  String _selectedVehicleType = 'Bicycle';
  final List<String> _vehicleTypes = ['Bicycle', 'Motorcycle', 'Scooter'];

  // Services
  final AuthService _auth = AuthService();
  final UserService _userService = UserService();

  // Colors
  static const Color primaryGreen = Color(0xFF0B6B3A);
  static const Color lightGreen = Color(0xFF67C5A8);

  @override
  void initState() {
    super.initState();
    _addFocusListeners();
  }

  void _addFocusListeners() {
    _fullNameFocusNode.addListener(() => setState(() {}));
    _emailFocusNode.addListener(() => setState(() {}));
    _phoneFocusNode.addListener(() => setState(() {}));
    _varsityNameFocusNode.addListener(() => setState(() {}));
    _passwordFocusNode.addListener(() => setState(() {}));
    _confirmPasswordFocusNode.addListener(() => setState(() {}));
    _studentIdFocusNode.addListener(() => setState(() {}));
    _departmentFocusNode.addListener(() => setState(() {}));
    _hallNameFocusNode.addListener(() => setState(() {}));
    _businessLicenseFocusNode.addListener(() => setState(() {}));
    _shopNameFocusNode.addListener(() => setState(() {}));
    _shopAddressFocusNode.addListener(() => setState(() {}));
    _deliveryStudentIdFocusNode.addListener(() => setState(() {}));
    _vehicleTypeFocusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _fullNameFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _varsityNameFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _varsityNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _studentIdFocusNode.dispose();
    _departmentFocusNode.dispose();
    _hallNameFocusNode.dispose();
    _studentIdController.dispose();
    _departmentController.dispose();
    _hallNameController.dispose();

    _businessLicenseFocusNode.dispose();
    _shopNameFocusNode.dispose();
    _shopAddressFocusNode.dispose();
    _businessLicenseController.dispose();
    _shopNameController.dispose();
    _shopAddressController.dispose();

    _deliveryStudentIdFocusNode.dispose();
    _vehicleTypeFocusNode.dispose();
    _deliveryStudentIdController.dispose();

    super.dispose();
  }

  void _onVendorToggled(bool? value) {
    setState(() {
      if (value == true) {
        isStudent = false;
        isDelivery = false;
        isVendor = true;
      } else {
        isVendor = false;
        if (!isStudent && !isDelivery) {
          isStudent = true;
        }
      }
    });
  }

  void _onStudentToggled(bool? value) {
    if (isVendor) return;
    setState(() {
      isStudent = value ?? false;
      if (!isStudent && !isVendor && !isDelivery) {
        isStudent = true;
      }
    });
  }

  void _onDeliveryToggled(bool? value) {
    if (isVendor) return;
    setState(() {
      isDelivery = value ?? false;
      if (!isStudent && !isVendor && !isDelivery) {
        isStudent = true;
      }
    });
  }

  // ==========================
  // ✅ CREATE ACCOUNT (FIXED - No Admin Approval Required)
  // ==========================
  Future<void> _createAccount() async {
    if (!_validateCommonFields()) return;
    if (!isStudent && !isVendor && !isDelivery) {
      _showError('Please select at least one role');
      return;
    }
    if (!_validateRoleSpecificFields()) return;

    setState(() => isLoading = true);

    try {
      User? user = await _auth.signUpWithEmailPassword(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (user != null) {
        List<String> selectedRoles = _getSelectedRoles();
        Map<String, dynamic> roleData = _prepareRoleData();

        // ✅ Save to Users Collection
        await _userService.saveUserWithMultipleRoles(
          userId: user.uid,
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          universityName: _varsityNameController.text.trim(),
          roles: selectedRoles,
          roleData: roleData,
          currentRole: selectedRoles.first,
        );

        // ✅✅✅ NEW: If Vendor, save to Vendors Collection with APPROVED status
        if (isVendor) {
          await FirebaseFirestore.instance
              .collection('vendors')
              .doc(user.uid)
              .set({
            'vendorId': user.uid,
            'shopName': _shopNameController.text.trim(),
            'shopAddress': _shopAddressController.text.trim(),
            'businessLicense': _businessLicenseController.text.trim(),
            'category': _shopNameController.text.trim().split(' ').first,
            'rating': '4.5',
            'reviews': '0',
            'deliveryTime': '25 min',
            'distance': '500m',
            'avgPrice': '250',
            'image': '',
            'vendorStatus': 'approved', // ✅ Directly approved
            'isOpen': true,
            'isFeatured': false,
            'ownerName': _fullNameController.text.trim(),
            'ownerEmail': _emailController.text.trim(),
            'ownerPhone': _phoneController.text.trim(),
            'universityName': _varsityNameController.text.trim(),
            'createdAt': DateTime.now(),
            'updatedAt': DateTime.now(),
          });
          print('✅ Vendor saved with APPROVED status');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_getSuccessMessage(selectedRoles)),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );

          String route = _getInitialRoute(selectedRoles);
          Navigator.pushReplacementNamed(context, route);
        }
      }
    } on FirebaseAuthException catch (e) {
      _showError(_getFirebaseErrorMessage(e));
    } catch (e) {
      print('Error: $e');
      _showError('Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  bool _validateCommonFields() {
    if (_fullNameController.text.trim().isEmpty) {
      _showError('Please enter your full name');
      return false;
    }
    if (_emailController.text.trim().isEmpty) {
      _showError('Please enter your email');
      return false;
    }
    if (!_isValidEmail(_emailController.text.trim())) {
      _showError('Please enter a valid email');
      return false;
    }
    if (_phoneController.text.trim().isEmpty) {
      _showError('Please enter your phone number');
      return false;
    }
    if (_varsityNameController.text.trim().isEmpty) {
      _showError('Please enter your university name');
      return false;
    }
    if (_passwordController.text.isEmpty) {
      _showError('Please enter your password');
      return false;
    }
    if (_passwordController.text.length < 6) {
      _showError('Password must be at least 6 characters');
      return false;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      _showError('Passwords do not match');
      return false;
    }
    if (!agreeTerms) {
      _showError('Please accept Terms and Privacy Policy');
      return false;
    }
    return true;
  }

  bool _validateRoleSpecificFields() {
    if (isStudent && !isVendor) {
      if (_studentIdController.text.trim().isEmpty) {
        _showError('Please enter your student ID');
        return false;
      }
      if (_departmentController.text.trim().isEmpty) {
        _showError('Please enter your department');
        return false;
      }
      if (_hallNameController.text.trim().isEmpty) {
        _showError('Please enter your hall name');
        return false;
      }
    }

    if (isVendor) {
      if (_businessLicenseController.text.trim().isEmpty) {
        _showError('Please enter your business license number');
        return false;
      }
      if (_shopNameController.text.trim().isEmpty) {
        _showError('Please enter your shop name');
        return false;
      }
      if (_shopAddressController.text.trim().isEmpty) {
        _showError('Please enter your shop address');
        return false;
      }
    }

    if (isDelivery && !isVendor) {
      if (_deliveryStudentIdController.text.trim().isEmpty) {
        _showError('Please enter your student ID for delivery');
        return false;
      }
      if (_selectedVehicleType.isEmpty) {
        _showError('Please select your vehicle type');
        return false;
      }
    }
    return true;
  }

  List<String> _getSelectedRoles() {
    List<String> roles = [];
    if (isStudent) roles.add('student');
    if (isVendor) roles.add('vendor');
    if (isDelivery) roles.add('delivery');
    return roles;
  }

  // ==========================
  // ✅ PREPARE ROLE DATA (FIXED - Direct Approved)
  // ==========================
  Map<String, dynamic> _prepareRoleData() {
    Map<String, dynamic> roleData = {};

    if (isStudent && !isVendor) {
      roleData['student'] = {
        'studentId': _studentIdController.text.trim(),
        'department': _departmentController.text.trim(),
        'hallName': _hallNameController.text.trim(),
        'isVerified': true,
        'joinedAt': DateTime.now().toIso8601String(),
      };
    }

    if (isVendor) {
      roleData['vendor'] = {
        'businessLicense': _businessLicenseController.text.trim(),
        'shopName': _shopNameController.text.trim(),
        'shopAddress': _shopAddressController.text.trim(),
        'isVerified': true,
        'vendorStatus': 'approved', // ✅ Directly approved
        'rating': 0.0,
        'totalSales': 0,
        'joinedAt': DateTime.now().toIso8601String(),
      };
    }

    if (isDelivery && !isVendor) {
      roleData['delivery'] = {
        'studentId': _deliveryStudentIdController.text.trim(),
        'vehicleType': _selectedVehicleType,
        'isVerified': true,
        'deliveryStatus': 'approved', // ✅ Directly approved
        'totalDeliveries': 0,
        'rating': 0.0,
        'joinedAt': DateTime.now().toIso8601String(),
      };
    }

    return roleData;
  }

  String _getSuccessMessage(List<String> roles) {
    if (roles.contains('vendor')) {
      return '✅ Vendor account created successfully!';
    } else if (roles.contains('delivery') && roles.contains('student')) {
      return '✅ Student + Delivery account created!';
    } else if (roles.contains('delivery')) {
      return '✅ Delivery account created successfully!';
    }
    return '✅ Account created successfully!';
  }

  String _getInitialRoute(List<String> roles) {
    if (roles.contains('vendor')) return '/vendor-dashboard';
    if (roles.contains('delivery')) return '/delivery-dashboard';
    return '/home';
  }

  String _getFirebaseErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      default:
        return e.message ?? 'Registration failed';
    }
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    final formPadding = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);
    final titleSize = isSmallScreen ? 26.0 : (isTablet ? 28.0 : 30.0);
    final fieldHeight = isSmallScreen ? 62.0 : (isTablet ? 68.0 : 74.0);
    final fieldRadius = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final buttonHeight = isSmallScreen ? 56.0 : (isTablet ? 60.0 : 66.0);

    final spacingSmall = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final spacingMedium = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final spacingLarge = isSmallScreen ? 24.0 : (isTablet ? 28.0 : 32.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(isSmallScreen, spacingSmall),
              Padding(
                padding: EdgeInsets.all(formPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTitleSection(titleSize, isSmallScreen),
                    SizedBox(height: spacingLarge),
                    _buildCommonFields(
                        fieldHeight, fieldRadius, isSmallScreen, spacingMedium),
                    SizedBox(height: spacingLarge),
                    _buildRoleSelectionSection(isSmallScreen, spacingMedium),
                    SizedBox(height: spacingMedium),
                    _buildDynamicFields(
                        fieldHeight, fieldRadius, isSmallScreen, spacingMedium),
                    SizedBox(height: spacingLarge),
                    _buildTermsAndConditions(isSmallScreen),
                    SizedBox(height: spacingLarge),
                    _buildSignUpButton(
                        buttonHeight, fieldRadius, isSmallScreen),
                    SizedBox(height: spacingMedium),
                    _buildLoginLink(isSmallScreen),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen, double spacingSmall) {
    return Container(
      height: isSmallScreen ? 70 : 86,
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEAEAEA))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(Icons.close,
                color: primaryGreen, size: isSmallScreen ? 24 : 28),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: (isSmallScreen ? 38 : 46) - 8,
                height: (isSmallScreen ? 38 : 46) - 8,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.restaurant,
                    size: isSmallScreen ? 18 : 22, color: lightGreen),
              ),
              SizedBox(width: spacingSmall),
              Text("CampusEats",
                  style: TextStyle(
                    fontSize: isSmallScreen ? 22 : 26,
                    fontWeight: FontWeight.w700,
                    color: primaryGreen,
                  )),
            ],
          ),
          SizedBox(width: isSmallScreen ? 24 : 28),
        ],
      ),
    );
  }

  Widget _buildTitleSection(double titleSize, bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Create Account",
            style: TextStyle(fontSize: titleSize, fontWeight: FontWeight.w700)),
        SizedBox(height: isSmallScreen ? 8 : 12),
        Text("Join your campus food network",
            style: TextStyle(
              fontSize: isSmallScreen ? 14 : 16,
              color: const Color(0xFF444444),
            )),
      ],
    );
  }

  Widget _buildCommonFields(double fieldHeight, double fieldRadius,
      bool isSmallScreen, double spacingMedium) {
    return Column(
      children: [
        _buildFloatingTextField(
          icon: Icons.person_outline,
          labelText: "Full Name",
          controller: _fullNameController,
          focusNode: _fullNameFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.mail_outline,
          labelText: "Email",
          controller: _emailController,
          focusNode: _emailFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
          keyboardType: TextInputType.emailAddress,
        ),
        Padding(
          padding: EdgeInsets.only(left: 10, top: 4),
          child: Text("Use your university email",
              style: TextStyle(
                fontSize: isSmallScreen ? 11 : 13,
                color: const Color(0xFF666666),
              )),
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.phone_outlined,
          labelText: "Phone",
          controller: _phoneController,
          focusNode: _phoneFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
          keyboardType: TextInputType.phone,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.school_outlined,
          labelText: "University Name",
          controller: _varsityNameController,
          focusNode: _varsityNameFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium + 6),
        _buildFloatingPasswordField(
          labelText: "Password",
          controller: _passwordController,
          focusNode: _passwordFocusNode,
          obscureText: obscurePassword,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
          onToggle: () => setState(() => obscurePassword = !obscurePassword),
        ),
        SizedBox(height: spacingMedium + 6),
        _buildFloatingPasswordField(
          labelText: "Confirm Password",
          controller: _confirmPasswordController,
          focusNode: _confirmPasswordFocusNode,
          obscureText: obscureConfirmPassword,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
          onToggle: () =>
              setState(() => obscureConfirmPassword = !obscureConfirmPassword),
        ),
      ],
    );
  }

  Widget _buildRoleSelectionSection(bool isSmallScreen, double spacingMedium) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isVendor
              ? "I want to join as Vendor (Exclusive - No other roles allowed)"
              : "I want to join as (Select all that apply)",
          style: TextStyle(
            fontSize: isSmallScreen ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: isVendor ? Colors.orange.shade700 : Colors.black87,
          ),
        ),
        SizedBox(height: spacingMedium),
        _buildRoleCheckbox(
          title: "Student",
          subtitle: "Order food from campus restaurants",
          icon: Icons.school_outlined,
          value: isStudent,
          onChanged: isVendor ? null : _onStudentToggled,
          isSmallScreen: isSmallScreen,
          isDisabled: isVendor,
        ),
        _buildRoleCheckbox(
          title: "Vendor",
          subtitle: "Sell food from your shop",
          icon: Icons.storefront_outlined,
          value: isVendor,
          onChanged: _onVendorToggled,
          isSmallScreen: isSmallScreen,
          badge: "EXCLUSIVE",
          isDisabled: false,
        ),
        _buildRoleCheckbox(
          title: "Delivery Boy",
          subtitle: "Deliver food to fellow students",
          icon: Icons.pedal_bike_outlined,
          value: isDelivery,
          onChanged: isVendor ? null : _onDeliveryToggled,
          isSmallScreen: isSmallScreen,
          badge: "STUDENT ID NEEDED",
          isDisabled: isVendor,
        ),
        if (isVendor)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      color: Colors.green.shade700, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Vendor is an exclusive role. You cannot select Student or Delivery Boy with Vendor.",
                      style: TextStyle(
                        fontSize: isSmallScreen ? 12 : 13,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRoleCheckbox({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Function(bool?)? onChanged,
    required bool isSmallScreen,
    String? badge,
    required bool isDisabled,
  }) {
    return Opacity(
      opacity: isDisabled ? 0.5 : 1.0,
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: value ? primaryGreen.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value ? primaryGreen : Colors.grey.shade300,
            width: value ? 2 : 1,
          ),
        ),
        child: CheckboxListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            children: [
              Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: isSmallScreen ? 16 : 17,
                    color: value ? primaryGreen : Colors.black87,
                  )),
              if (badge != null) ...[
                SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badge == "EXCLUSIVE"
                        ? Colors.red.shade100
                        : Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(badge,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: badge == "EXCLUSIVE"
                            ? Colors.red.shade800
                            : Colors.orange.shade800,
                      )),
                ),
              ],
            ],
          ),
          subtitle: Text(subtitle,
              style: TextStyle(
                fontSize: isSmallScreen ? 12 : 13,
                color: Colors.grey.shade600,
              )),
          secondary: Icon(icon,
              color: value ? primaryGreen : Colors.grey.shade500, size: 28),
          value: value,
          onChanged: onChanged,
          activeColor: primaryGreen,
          checkboxShape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          controlAffinity: ListTileControlAffinity.trailing,
        ),
      ),
    );
  }

  Widget _buildDynamicFields(double fieldHeight, double fieldRadius,
      bool isSmallScreen, double spacingMedium) {
    List<Widget> fields = [];

    if (isStudent && !isVendor) {
      fields.addAll([
        Divider(color: Colors.grey.shade300, thickness: 1),
        SizedBox(height: 16),
        Text("Student Information",
            style: TextStyle(
              fontSize: isSmallScreen ? 15 : 16,
              fontWeight: FontWeight.w600,
              color: primaryGreen,
            )),
        SizedBox(height: 16),
        _buildFloatingTextField(
          icon: Icons.badge_outlined,
          labelText: "Student ID",
          controller: _studentIdController,
          focusNode: _studentIdFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.menu_book_outlined,
          labelText: "Department",
          controller: _departmentController,
          focusNode: _departmentFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.home_outlined,
          labelText: "Hall Name",
          controller: _hallNameController,
          focusNode: _hallNameFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: 24),
      ]);
    }

    if (isVendor) {
      fields.addAll([
        Divider(color: Colors.grey.shade300, thickness: 1),
        SizedBox(height: 16),
        Text("Business Information",
            style: TextStyle(
              fontSize: isSmallScreen ? 15 : 16,
              fontWeight: FontWeight.w600,
              color: primaryGreen,
            )),
        SizedBox(height: 16),
        _buildFloatingTextField(
          icon: Icons.verified_outlined,
          labelText: "Business License",
          controller: _businessLicenseController,
          focusNode: _businessLicenseFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.store_outlined,
          labelText: "Shop Name",
          controller: _shopNameController,
          focusNode: _shopNameFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildFloatingTextField(
          icon: Icons.location_on_outlined,
          labelText: "Shop Address",
          controller: _shopAddressController,
          focusNode: _shopAddressFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: 12),
        _buildInfoCard(
          "Your vendor account is active. You can start selling immediately!",
          Icons.check_circle_outline,
          isSmallScreen,
          warningColor: false,
        ),
        SizedBox(height: 24),
      ]);
    }

    if (isDelivery && !isVendor) {
      fields.addAll([
        Divider(color: Colors.grey.shade300, thickness: 1),
        SizedBox(height: 16),
        Text("Delivery Information",
            style: TextStyle(
              fontSize: isSmallScreen ? 15 : 16,
              fontWeight: FontWeight.w600,
              color: primaryGreen,
            )),
        SizedBox(height: 16),
        _buildFloatingTextField(
          icon: Icons.badge_outlined,
          labelText: "Student ID (for verification)",
          controller: _deliveryStudentIdController,
          focusNode: _deliveryStudentIdFocusNode,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
        ),
        SizedBox(height: spacingMedium),
        _buildDropdownField(
          icon: Icons.pedal_bike_outlined,
          labelText: "Vehicle Type",
          value: _selectedVehicleType,
          items: _vehicleTypes,
          fieldHeight: fieldHeight,
          fieldRadius: fieldRadius,
          isSmallScreen: isSmallScreen,
          onChanged: (value) => setState(() => _selectedVehicleType = value!),
        ),
        SizedBox(height: 12),
        _buildInfoCard(
          "Your delivery account is active. You can start delivering immediately!",
          Icons.check_circle_outline,
          isSmallScreen,
          warningColor: false,
        ),
        SizedBox(height: 24),
      ]);
    }

    return Column(children: fields);
  }

  Widget _buildInfoCard(String message, IconData icon, bool isSmallScreen,
      {bool warningColor = false}) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warningColor ? Colors.orange.shade50 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color:
                warningColor ? Colors.orange.shade200 : Colors.green.shade200),
      ),
      child: Row(
        children: [
          Icon(icon,
              color:
                  warningColor ? Colors.orange.shade700 : Colors.green.shade700,
              size: 20),
          SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style: TextStyle(
                      fontSize: 12,
                      color: warningColor
                          ? Colors.orange.shade700
                          : Colors.green.shade700))),
        ],
      ),
    );
  }

  Widget _buildTermsAndConditions(bool isSmallScreen) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Transform.scale(
          scale: isSmallScreen ? 0.9 : 1.0,
          child: Checkbox(
            value: agreeTerms,
            onChanged: (v) => setState(() => agreeTerms = v!),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            activeColor: primaryGreen,
          ),
        ),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                  fontSize: isSmallScreen ? 13 : 15, color: Colors.black87),
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                    text: 'Terms of Service',
                    style: TextStyle(
                        color: primaryGreen, fontWeight: FontWeight.w600)),
                const TextSpan(text: ' and '),
                TextSpan(
                    text: 'Privacy Policy',
                    style: TextStyle(
                        color: primaryGreen, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpButton(
      double buttonHeight, double fieldRadius, bool isSmallScreen) {
    return SizedBox(
      width: double.infinity,
      height: buttonHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : _createAccount,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          elevation: 4,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(fieldRadius)),
        ),
        child: isLoading
            ? SizedBox(
                height: isSmallScreen ? 22 : 24,
                width: isSmallScreen ? 22 : 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: isSmallScreen ? 2 : 2.5))
            : Text("Sign Up",
                style: TextStyle(
                    fontSize: isSmallScreen ? 18 : 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
      ),
    );
  }

  Widget _buildLoginLink(bool isSmallScreen) {
    return Center(
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: RichText(
          text: TextSpan(
            style: TextStyle(
                fontSize: isSmallScreen ? 14 : 16, color: Colors.black87),
            children: [
              const TextSpan(text: "Already have an account? "),
              TextSpan(
                  text: "Login",
                  style: TextStyle(
                      color: primaryGreen, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== HELPER WIDGETS ====================

  Widget _buildFloatingTextField({
    required IconData icon,
    required String labelText,
    required TextEditingController controller,
    required FocusNode focusNode,
    required double fieldHeight,
    required double fieldRadius,
    required bool isSmallScreen,
    TextInputType? keyboardType,
  }) {
    final isFocused = focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: fieldHeight,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(fieldRadius),
        border: Border.all(
            color: isFocused ? primaryGreen : Colors.transparent,
            width: isFocused ? 1.8 : 0),
        boxShadow: isFocused
            ? [
                BoxShadow(
                    color: primaryGreen.withOpacity(0.15),
                    blurRadius: 8,
                    spreadRadius: 1,
                    offset: const Offset(0, 2))
              ]
            : [],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        style:
            TextStyle(fontSize: isSmallScreen ? 15 : 16, color: Colors.black87),
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon,
              color: isFocused ? primaryGreen : const Color(0xFF768176),
              size: isSmallScreen ? 22 : 24),
          labelText: labelText,
          labelStyle: TextStyle(
              color: isFocused ? primaryGreen : const Color(0xFF768176),
              fontSize: isSmallScreen ? 14 : 15),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          contentPadding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16 : 18,
              vertical: isSmallScreen ? 18 : 20),
        ),
      ),
    );
  }

  Widget _buildFloatingPasswordField({
    required String labelText,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool obscureText,
    required double fieldHeight,
    required double fieldRadius,
    required bool isSmallScreen,
    required VoidCallback onToggle,
  }) {
    final isFocused = focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: fieldHeight,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(fieldRadius),
        border: Border.all(
            color: isFocused ? primaryGreen : Colors.transparent,
            width: isFocused ? 1.8 : 0),
        boxShadow: isFocused
            ? [
                BoxShadow(
                    color: primaryGreen.withOpacity(0.15),
                    blurRadius: 8,
                    spreadRadius: 1,
                    offset: const Offset(0, 2))
              ]
            : [],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        style:
            TextStyle(fontSize: isSmallScreen ? 15 : 16, color: Colors.black87),
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(Icons.lock_outline,
              color: isFocused ? primaryGreen : const Color(0xFF768176),
              size: isSmallScreen ? 22 : 24),
          labelText: labelText,
          labelStyle: TextStyle(
              color: isFocused ? primaryGreen : const Color(0xFF768176),
              fontSize: isSmallScreen ? 14 : 15),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          contentPadding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16 : 18,
              vertical: isSmallScreen ? 18 : 20),
          suffixIcon: IconButton(
            icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF768176),
                size: isSmallScreen ? 20 : 22),
            onPressed: onToggle,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required IconData icon,
    required String labelText,
    required String value,
    required List<String> items,
    required double fieldHeight,
    required double fieldRadius,
    required bool isSmallScreen,
    required Function(String?) onChanged,
  }) {
    return Container(
      height: fieldHeight,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(fieldRadius),
      ),
      child: DropdownButtonFormField<String>(
        value: value.isEmpty ? null : value,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon,
              color: const Color(0xFF768176), size: isSmallScreen ? 22 : 24),
          labelText: labelText,
          labelStyle: TextStyle(fontSize: isSmallScreen ? 14 : 15),
          contentPadding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16 : 18,
              vertical: isSmallScreen ? 18 : 20),
        ),
        items: items
            .map((String item) =>
                DropdownMenuItem<String>(value: item, child: Text(item)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
