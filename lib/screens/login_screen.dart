import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'create_account_screen.dart';
import '../services/user_service.dart';
import '../providers/role_switch_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isHidden = true;
  bool isLoading = false;

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    _emailController.clear();
    _passwordController.clear();
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ✅ Show role selection dialog for multi-role users (FIXED ListTile warning)
  Future<String?> _showRoleSelectionDialog(List<String> roles) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Select Your Dashboard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'You have multiple roles. Which dashboard would you like to open?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ...roles.map((role) => Material(
                  // ✅ Fixed: Wrapped with Material
                  color: Colors.transparent,
                  child: ListTile(
                    leading: Icon(
                      role == 'student'
                          ? Icons.school
                          : role == 'vendor'
                              ? Icons.storefront
                              : Icons.delivery_dining,
                      color: const Color(0xFF0B733B),
                    ),
                    title: Text(
                      role == 'student'
                          ? 'Student Dashboard'
                          : role == 'vendor'
                              ? 'Vendor Dashboard'
                              : 'Delivery Dashboard',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      role == 'student'
                          ? 'Order food from campus restaurants'
                          : role == 'vendor'
                              ? 'Manage your shop and orders'
                              : 'Deliver food to students',
                    ),
                    onTap: () {
                      String route = role == 'student'
                          ? '/home'
                          : role == 'vendor'
                              ? '/vendor-dashboard'
                              : '/delivery-dashboard';
                      Navigator.pop(context, route);
                    },
                  ),
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _signIn() async {
    if (_emailController.text.isEmpty) {
      _showError('Please enter your email');
      return;
    }
    if (!_emailController.text.contains('@')) {
      _showError('Please enter a valid email');
      return;
    }
    if (_passwordController.text.isEmpty) {
      _showError('Please enter your password');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        // ✅ Get user data
        Map<String, dynamic>? userData =
            await _userService.getCurrentUserData();

        if (userData == null) {
          _showError('User data not found');
          return;
        }

        // ✅ Safe way to get roles (multi-role support)
        List<String> roles = [];
        if (userData.containsKey('roles')) {
          roles = List<String>.from(userData['roles'] ?? ['student']);
        }

        // ✅ For backward compatibility (single role)
        String singleRole = 'student';
        if (userData.containsKey('role')) {
          singleRole = userData['role'] ?? 'student';
        }

        // ✅ If no roles found, use single role
        if (roles.isEmpty) {
          roles = [singleRole];
        }

        // ✅ Save roles to Provider
        final roleProvider =
            Provider.of<RoleSwitchProvider>(context, listen: false);
        roleProvider.setUserRoles(roles);

        // ✅ FOR MULTI-ROLE USERS: Force student mode to show "Switch to Delivery" button
        if (roles.contains('student') && roles.contains('delivery')) {
          roleProvider.forceRole('student');
          print('✅ Force role to student for Student UI');
        }

        if (mounted) {
          String userName = userData['fullName'] ?? 'User';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Welcome back, $userName!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );

          _emailController.clear();
          _passwordController.clear();

          // ✅ Handle multi-role users
          if (roles.length > 1) {
            String? selectedRoute = await _showRoleSelectionDialog(roles);
            if (selectedRoute != null && mounted) {
              Navigator.pushReplacementNamed(context, selectedRoute);
            } else if (mounted) {
              // Default to student dashboard
              Navigator.pushReplacementNamed(context, '/home');
            }
          }
          // ✅ Single role routing (Priority: Vendor > Delivery > Student)
          else {
            if (roles.contains('vendor')) {
              Navigator.pushReplacementNamed(context, '/vendor-dashboard');
            } else if (roles.contains('delivery')) {
              Navigator.pushReplacementNamed(context, '/delivery-dashboard');
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message =
              'No account found with this email. Please create an account first.';
          break;
        case 'wrong-password':
          message = 'Wrong password. Please try again.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        default:
          message = e.message ?? 'Login failed';
      }
      _showError(message);
    } catch (e) {
      print('Error: $e');
      _showError('Something went wrong. Try again.');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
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
    // Responsive Screen Size Check
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final horizontalPadding = isSmallScreen ? 20.0 : (isTablet ? 28.0 : 32.0);
    final logoSize = isSmallScreen ? 110.0 : (isTablet ? 130.0 : 140.0);
    final logoIconSize = isSmallScreen ? 55.0 : (isTablet ? 65.0 : 70.0);
    final titleFontSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 34.0);
    final subtitleFontSize = isSmallScreen ? 13.0 : (isTablet ? 15.0 : 16.0);
    final cardPadding = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 28.0);
    final labelFontSize = isSmallScreen ? 14.0 : (isTablet ? 15.0 : 16.0);
    final inputHeight = isSmallScreen ? 60.0 : (isTablet ? 65.0 : 70.0);
    final buttonHeight = isSmallScreen ? 60.0 : (isTablet ? 65.0 : 70.0);
    final buttonFontSize = isSmallScreen ? 18.0 : (isTablet ? 19.0 : 20.0);
    final socialButtonHeight = isSmallScreen ? 60.0 : (isTablet ? 65.0 : 70.0);
    final socialIconSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 35.0);
    final socialFontSize = isSmallScreen ? 13.0 : (isTablet ? 15.0 : 16.0);
    final spacing1 = isSmallScreen ? 20.0 : (isTablet ? 22.0 : 25.0);
    final spacing2 = isSmallScreen ? 35.0 : (isTablet ? 40.0 : 45.0);
    final spacing3 = isSmallScreen ? 25.0 : (isTablet ? 30.0 : 35.0);
    final spacing4 = isSmallScreen ? 30.0 : (isTablet ? 35.0 : 40.0);
    final topMargin = isSmallScreen ? 60.0 : (isTablet ? 75.0 : 90.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F5),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Column(
              children: [
                SizedBox(height: topMargin),

                // Logo Animation
                TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 800),
                  builder: (context, double value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.scale(scale: value, child: child),
                    );
                  },
                  child: Container(
                    height: logoSize,
                    width: logoSize,
                    decoration: const BoxDecoration(
                      color: Color(0xFF8BDBA5),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.restaurant,
                        size: logoIconSize,
                        color: const Color(0xFF0A6B3A),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: spacing1),

                // Title
                Text(
                  "CampusEats Lite",
                  style: TextStyle(
                    fontSize: titleFontSize,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF066B37),
                  ),
                ),

                SizedBox(height: spacing3 - 15),

                // Subtitle
                Text(
                  "Fuel your focus, delivered in minutes.",
                  style: TextStyle(
                    fontSize: subtitleFontSize,
                    color: Colors.grey.shade800,
                  ),
                ),

                SizedBox(height: spacing2),

                // Main Card
                Container(
                  padding: EdgeInsets.all(cardPadding),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F7F7),
                    borderRadius: BorderRadius.circular(35),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Email Label
                      Text(
                        "University Email",
                        style: TextStyle(
                          fontSize: labelFontSize,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      SizedBox(height: spacing3 - 10),

                      // Email Field
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: inputHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDEDED),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _emailFocusNode.hasFocus
                                ? const Color(0xFF0B733B)
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: TextFormField(
                          controller: _emailController,
                          focusNode: _emailFocusNode,
                          autofillHints: const [AutofillHints.email],
                          style: TextStyle(fontSize: isSmallScreen ? 14 : 15),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            prefixIcon: Icon(
                              Icons.email,
                              size: isSmallScreen ? 20 : 22,
                              color: _emailFocusNode.hasFocus
                                  ? const Color(0xFF0B733B)
                                  : Colors.grey.shade600,
                            ),
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            labelText: "Email Address",
                            labelStyle: TextStyle(
                              color: _emailFocusNode.hasFocus
                                  ? const Color(0xFF0B733B)
                                  : Colors.grey.shade600,
                              fontSize: isSmallScreen ? 12 : 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          onTap: () {
                            setState(() {});
                          },
                        ),
                      ),

                      SizedBox(height: spacing3 - 7),

                      // Password Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Password",
                            style: TextStyle(
                              fontSize: labelFontSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              _showError('Forgot Password? Coming Soon!');
                            },
                            child: Text(
                              "Forgot?",
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w500,
                                fontSize: isSmallScreen ? 13 : 14,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: spacing3 - 10),

                      // Password Field
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: inputHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDEDED),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _passwordFocusNode.hasFocus
                                ? const Color(0xFF0B733B)
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: TextFormField(
                          controller: _passwordController,
                          focusNode: _passwordFocusNode,
                          obscureText: isHidden,
                          autofillHints: const [AutofillHints.password],
                          style: TextStyle(fontSize: isSmallScreen ? 14 : 15),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            prefixIcon: Icon(
                              Icons.lock,
                              size: isSmallScreen ? 20 : 22,
                              color: _passwordFocusNode.hasFocus
                                  ? const Color(0xFF0B733B)
                                  : Colors.grey.shade600,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  isHidden = !isHidden;
                                });
                              },
                              icon: Icon(
                                isHidden
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: isSmallScreen ? 20 : 22,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            labelText: "Password",
                            labelStyle: TextStyle(
                              color: _passwordFocusNode.hasFocus
                                  ? const Color(0xFF0B733B)
                                  : Colors.grey.shade600,
                              fontSize: isSmallScreen ? 12 : 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          onTap: () {
                            setState(() {});
                          },
                        ),
                      ),

                      SizedBox(height: spacing3 - 7),

                      // Sign In Button
                      GestureDetector(
                        onTap: isLoading ? null : _signIn,
                        child: Container(
                          width: double.infinity,
                          height: buttonHeight,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B733B),
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0x400B733B),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Center(
                            child: isLoading
                                ? SizedBox(
                                    height: isSmallScreen ? 25 : 30,
                                    width: isSmallScreen ? 25 : 30,
                                    child: const CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    "Sign In",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: buttonFontSize,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ),

                      SizedBox(height: spacing4 - 5),

                      // OR Divider
                      Row(
                        children: [
                          Expanded(child: Divider(color: Colors.grey.shade400)),
                          Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 8 : 12),
                            child: Text(
                              "OR CONTINUE WITH",
                              style: TextStyle(
                                letterSpacing: 2,
                                fontSize: isSmallScreen ? 10 : 12,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: Colors.grey.shade400)),
                        ],
                      ),

                      SizedBox(height: spacing4 - 5),

                      // Social Buttons
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                _showError('Google Sign In Coming Soon!');
                              },
                              child: Container(
                                height: socialButtonHeight,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border:
                                      Border.all(color: Colors.grey.shade400),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.g_mobiledata,
                                      size: socialIconSize,
                                    ),
                                    SizedBox(width: isSmallScreen ? 3 : 5),
                                    Text(
                                      "Google",
                                      style: TextStyle(
                                        fontSize: socialFontSize,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: isSmallScreen ? 12 : 20),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                _showError('Facebook Sign In Coming Soon!');
                              },
                              child: Container(
                                height: socialButtonHeight,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border:
                                      Border.all(color: Colors.grey.shade400),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.facebook,
                                      size: isSmallScreen ? 25 : 30,
                                    ),
                                    SizedBox(width: isSmallScreen ? 5 : 8),
                                    Text(
                                      "Facebook",
                                      style: TextStyle(
                                        fontSize: socialFontSize,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(height: spacing2),

                // Create Account Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "New to CampusEats?",
                      style: TextStyle(
                        fontSize: isSmallScreen ? 13 : 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CreateAccountScreen(),
                          ),
                        );
                      },
                      child: Text(
                        "Create Account",
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: isSmallScreen ? 13 : 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: spacing1),

                // Footer Links
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showError('Privacy Policy');
                      },
                      child: Text(
                        "Privacy Policy",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: isSmallScreen ? 11 : 12,
                        ),
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 10 : 15),
                    Text(
                      "•",
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: isSmallScreen ? 16 : 20,
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 10 : 15),
                    GestureDetector(
                      onTap: () {
                        _showError('Terms of Service');
                      },
                      child: Text(
                        "Terms of Service",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: isSmallScreen ? 11 : 12,
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: isSmallScreen ? 30 : 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
