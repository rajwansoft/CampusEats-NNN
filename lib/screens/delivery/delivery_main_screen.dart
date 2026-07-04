import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/role_switch_provider.dart';
import '../../../widgets/draggable_floating_menu.dart';
import '../student/student_main_screen.dart';

// Import all tab files
import 'delivery_home_tab.dart';
import 'delivery_orders_tab.dart';
import 'delivery_history_tab.dart';
import 'delivery_profile_tab.dart';

class DeliveryMainScreen extends StatefulWidget {
  final int initialIndex;
  const DeliveryMainScreen({super.key, this.initialIndex = 0});

  @override
  State<DeliveryMainScreen> createState() => _DeliveryMainScreenState();
}

class _DeliveryMainScreenState extends State<DeliveryMainScreen> {
  late int _selectedIndex;
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;

    _tabs = [
      const DeliveryHomeTab(),
      const DeliveryOrdersTab(),
      const DeliveryHistoryTab(),
      const DeliveryProfileTab(),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final roleProvider =
          Provider.of<RoleSwitchProvider>(context, listen: false);
      print('========== DELIVERY SCREEN LOADED ==========');
      print('Current role: ${roleProvider.currentRole}');
      print('Has multiple roles: ${roleProvider.hasMultipleRoles}');
      print('Available roles: ${roleProvider.availableRoles}');
      print('============================================');
    });
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("✨ $feature - Coming Soon!"),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0B7A7E),
      ),
    );
  }

  // ✅ Role Switch Handler for Delivery - শুধু Student ↔ Delivery
  void _onRoleSwitch() {
    final roleProvider =
        Provider.of<RoleSwitchProvider>(context, listen: false);

    print('========== SWITCH BUTTON CLICKED (Delivery) ==========');
    print('hasMultipleRoles: ${roleProvider.hasMultipleRoles}');
    print('currentRole before: ${roleProvider.currentRole}');
    print('availableRoles: ${roleProvider.availableRoles}');

    if (roleProvider.hasMultipleRoles) {
      roleProvider.switchRole();

      print('currentRole after: ${roleProvider.currentRole}');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Switched to ${roleProvider.currentRole.toUpperCase()} mode'),
          duration: const Duration(seconds: 1),
          backgroundColor: const Color(0xFF0B7A7E),
        ),
      );

      if (roleProvider.currentRole == 'student') {
        print('Navigating to StudentMainScreen');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const StudentMainScreen()),
        );
      }
    }
    // ❌ Single role user এর জন্য কিছুই হবে না
  }

  void _onDarkModeToggle() {
    _showComingSoon("Dark Mode");
  }

  void _onHelp() {
    _showComingSoon("Help Center");
  }

  @override
  Widget build(BuildContext context) {
    final roleProvider = Provider.of<RoleSwitchProvider>(context);

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    final bottomBarMargin = isSmallScreen ? 8.0 : (isTablet ? 12.0 : 16.0);
    final bottomBarPadding = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);
    final bottomBarHorizontalPadding =
        isSmallScreen ? 12.0 : (isTablet ? 16.0 : 20.0);
    final iconSize = isSmallScreen ? 20.0 : (isTablet ? 24.0 : 22.0);
    final fontSize = isSmallScreen ? 10.0 : (isTablet ? 12.0 : 11.0);
    final horizontalPadding = isSmallScreen ? 8.0 : (isTablet ? 12.0 : 16.0);
    final verticalPadding = isSmallScreen ? 6.0 : (isTablet ? 8.0 : 10.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F6),
      body: Stack(
        children: [
          _tabs[_selectedIndex],
          DraggableFloatingMenu(
            onSwap: _onRoleSwitch,
            isDonorMode: false,
            onDarkModeToggle: _onDarkModeToggle,
            onHelp: _onHelp,
            hasMultipleRoles: roleProvider.hasMultipleRoles,
            currentRole: roleProvider.currentRole,
            notificationCount: 0,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: EdgeInsets.fromLTRB(
            bottomBarMargin,
            0,
            bottomBarMargin,
            bottomBarMargin + (safeBottom > 0 ? 0 : 4),
          ),
          padding: EdgeInsets.symmetric(
            vertical: bottomBarPadding,
            horizontal: bottomBarHorizontalPadding,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(35),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildNavItem(Icons.home_outlined, Icons.home, "Home", 0,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  horizontalPadding: horizontalPadding,
                  verticalPadding: verticalPadding),
              _buildNavItem(
                  Icons.receipt_long_outlined, Icons.receipt_long, "Orders", 1,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  horizontalPadding: horizontalPadding,
                  verticalPadding: verticalPadding),
              _buildNavItem(Icons.history_outlined, Icons.history, "History", 2,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  horizontalPadding: horizontalPadding,
                  verticalPadding: verticalPadding),
              _buildNavItem(Icons.person_outline, Icons.person, "Profile", 3,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  horizontalPadding: horizontalPadding,
                  verticalPadding: verticalPadding),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData outlinedIcon,
    IconData filledIcon,
    String label,
    int index, {
    required double iconSize,
    required double fontSize,
    required double horizontalPadding,
    required double verticalPadding,
  }) {
    final bool isActive = _selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding, vertical: verticalPadding),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFADF0F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isActive ? filledIcon : outlinedIcon,
                  size: iconSize,
                  color: isActive
                      ? const Color(0xFF015B5B)
                      : Colors.grey.shade600),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? const Color(0xFF015B5B)
                        : Colors.grey.shade600),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
