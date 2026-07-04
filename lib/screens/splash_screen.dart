import 'package:flutter/material.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _lineController;
  late Animation<double> _lineAnimation;
  late AnimationController _logoController;
  late Animation<double> _logoAnim;
  late Animation<double> _textAnim;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();

    // Progress line animation (original style)
    _lineController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _lineAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _lineController, curve: Curves.linear));
    _lineController.forward();

    // Logo and text animations (SplashScreen style)
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _logoAnim = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
    );
    _textAnim = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
    );
    _glowAnim = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.8, curve: Curves.easeInOut),
    );
    _logoController.forward();

    _lineController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _lineController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Responsive Screen Size Check
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    // Responsive Dimensions
    final logoSize = isSmallScreen ? 55.0 : (isTablet ? 65.0 : 75.0);
    final logoRadius = isSmallScreen ? 10.0 : (isTablet ? 12.0 : 14.0);
    final iconSize = isSmallScreen ? 28.0 : (isTablet ? 32.0 : 36.0);
    final titleFontSize = isSmallScreen ? 18.0 : (isTablet ? 20.0 : 22.0);
    final taglineFontSize = isSmallScreen ? 10.0 : (isTablet ? 11.0 : 12.0);
    final ecosystemFontSize = isSmallScreen ? 9.0 : (isTablet ? 10.0 : 11.0);
    final progressWidth = isSmallScreen ? 180.0 : (isTablet ? 220.0 : 260.0);
    final spacing1 = isSmallScreen ? 16.0 : (isTablet ? 18.0 : 20.0);
    final spacing2 = isSmallScreen ? 35.0 : (isTablet ? 40.0 : 45.0);
    final spacing3 = isSmallScreen ? 8.0 : (isTablet ? 10.0 : 12.0);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Stack(
          children: [
            // Top Left Curve Decoration (SplashScreen style)
            Positioned(
              top: isSmallScreen ? 15 : 30,
              left: isSmallScreen ? 15 : 30,
              child: Container(
                width: isSmallScreen ? 60 : (isTablet ? 80 : 100),
                height: isSmallScreen ? 60 : (isTablet ? 80 : 100),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: const Color(0xFFEFE5E5),
                      width: isSmallScreen ? 1.5 : 2,
                    ),
                    left: BorderSide(
                      color: const Color(0xFFEFE5E5),
                      width: isSmallScreen ? 1.5 : 2,
                    ),
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(40),
                  ),
                ),
              ),
            ),

            // Bottom Right Curve Decoration (SplashScreen style)
            Positioned(
              bottom: isSmallScreen ? 20 : 40,
              right: isSmallScreen ? 15 : 30,
              child: Container(
                width: isSmallScreen ? 80 : (isTablet ? 100 : 120),
                height: isSmallScreen ? 80 : (isTablet ? 100 : 120),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: const Color(0xFFE6ECEC),
                      width: isSmallScreen ? 1.5 : 2,
                    ),
                    right: BorderSide(
                      color: const Color(0xFFE6ECEC),
                      width: isSmallScreen ? 1.5 : 2,
                    ),
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(50),
                  ),
                ),
              ),
            ),

            // Main Content
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 20 : (isTablet ? 30 : 40),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo with Glow Animation (SplashScreen style)
                    AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (context, child) {
                        return Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF147A46).withOpacity(
                                  0.4 * _glowAnim.value,
                                ),
                                blurRadius: 30 * _glowAnim.value,
                                spreadRadius: 10 * _glowAnim.value,
                              ),
                            ],
                          ),
                          child: FadeTransition(
                            opacity: _logoAnim,
                            child: ScaleTransition(
                              scale: _logoAnim,
                              child: Container(
                                height: logoSize,
                                width: logoSize,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF147A46),
                                  borderRadius:
                                      BorderRadius.circular(logoRadius),
                                ),
                                child: Icon(
                                  Icons.restaurant,
                                  color: Colors.white,
                                  size: iconSize,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    SizedBox(height: spacing1),

                    // Title Animation
                    FadeTransition(
                      opacity: _textAnim,
                      child: Column(
                        children: [
                          Text(
                            "CampusEats Lite",
                            style: TextStyle(
                              fontSize: titleFontSize,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF147A46),
                            ),
                          ),
                          SizedBox(height: spacing3),
                          Text(
                            "Digital Freshness, Student Speed",
                            style: TextStyle(
                              fontSize: taglineFontSize,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: spacing2),

                    // Loading Section (original progress animation style)
                    Column(
                      children: [
                        const Text(
                          "LOADING",
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7ED6A1),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: progressWidth,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedBuilder(
                              animation: _lineAnimation,
                              builder: (context, child) {
                                return LinearProgressIndicator(
                                  value: _lineAnimation.value,
                                  minHeight: isSmallScreen ? 3 : 4,
                                  backgroundColor: const Color(0xFFE5E5E5),
                                  valueColor: const AlwaysStoppedAnimation(
                                    Color(0xFF7ED6A1),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Part of the Campus Ecosystem",
                          style: TextStyle(
                            fontSize: ecosystemFontSize,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
