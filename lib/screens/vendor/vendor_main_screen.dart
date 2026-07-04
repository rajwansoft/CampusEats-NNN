import 'package:flutter/material.dart';

// Import all tab files
import 'vendor_dashboard_tab.dart';
import 'vendor_orders_tab.dart';
import 'vendor_menu_tab.dart';
import 'vendor_profile_tab.dart';

class VendorMainScreen extends StatefulWidget {
  final int initialIndex;
  const VendorMainScreen({super.key, this.initialIndex = 0});

  @override
  State<VendorMainScreen> createState() => _VendorMainScreenState();
}

class _VendorMainScreenState extends State<VendorMainScreen> {
  late int _selectedIndex;
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;

    _tabs = [
      const VendorDashboardTab(),
      const VendorOrdersTab(),
      const VendorMenuTab(),
      const VendorProfileTab(),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
      body: _tabs[_selectedIndex],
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
              _buildNavItem(
                Icons.dashboard_outlined,
                Icons.dashboard,
                "Dashboard",
                0,
                iconSize: iconSize,
                fontSize: fontSize,
                horizontalPadding: horizontalPadding,
                verticalPadding: verticalPadding,
              ),
              _buildNavItem(
                Icons.receipt_long_outlined,
                Icons.receipt_long,
                "Orders",
                1,
                iconSize: iconSize,
                fontSize: fontSize,
                horizontalPadding: horizontalPadding,
                verticalPadding: verticalPadding,
              ),
              _buildNavItem(
                Icons.restaurant_menu_outlined,
                Icons.restaurant_menu,
                "Menu",
                2,
                iconSize: iconSize,
                fontSize: fontSize,
                horizontalPadding: horizontalPadding,
                verticalPadding: verticalPadding,
              ),
              _buildNavItem(
                Icons.person_outline,
                Icons.person,
                "Profile",
                3,
                iconSize: iconSize,
                fontSize: fontSize,
                horizontalPadding: horizontalPadding,
                verticalPadding: verticalPadding,
              ),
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
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFADF0F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? filledIcon : outlinedIcon,
                size: iconSize,
                color:
                    isActive ? const Color(0xFF015B5B) : Colors.grey.shade600,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color:
                      isActive ? const Color(0xFF015B5B) : Colors.grey.shade600,
                ),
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
