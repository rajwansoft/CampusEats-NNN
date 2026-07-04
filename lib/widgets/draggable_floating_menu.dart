// lib/widgets/draggable_floating_menu.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DraggableFloatingMenu extends StatefulWidget {
  final VoidCallback onSwap;
  final bool isDonorMode;
  final VoidCallback onDarkModeToggle;
  final VoidCallback onHelp;
  final bool hasMultipleRoles;
  final String currentRole;
  final int notificationCount;

  const DraggableFloatingMenu({
    super.key,
    required this.onSwap,
    required this.isDonorMode,
    required this.onDarkModeToggle,
    required this.onHelp,
    this.hasMultipleRoles = false,
    this.currentRole = 'student',
    this.notificationCount = 0,
  });

  @override
  State<DraggableFloatingMenu> createState() => _DraggableFloatingMenuState();
}

class _DraggableFloatingMenuState extends State<DraggableFloatingMenu>
    with TickerProviderStateMixin {
  double _x = 0;
  double _y = 0;
  bool _isExpanded = false;

  Timer? _snapTimer;
  bool _isDragging = false;
  bool _isSnapping = false;

  late AnimationController _snapAnimationController;
  AnimationController? _pulseAnimationController;
  Animation<double>? _pulseAnimation;

  final String _prefKeyX = 'floating_menu_x';
  final String _prefKeyY = 'floating_menu_y';

  @override
  void initState() {
    super.initState();
    _snapAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _pulseAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _pulseAnimationController!,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadPosition();
    _startSnapTimer();

    if (widget.notificationCount > 0 && !_isExpanded) {
      _pulseAnimationController?.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(DraggableFloatingMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notificationCount > 0 && !_isExpanded && mounted) {
      _pulseAnimationController?.repeat(reverse: true);
    } else if (widget.notificationCount == 0 &&
        _pulseAnimationController != null) {
      _pulseAnimationController!.stop();
      _pulseAnimationController!.value = 0;
    }
  }

  Future<void> _loadPosition() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final menuSize = screenWidth < 600 ? 48.0 : 56.0;

    setState(() {
      final savedX = prefs.getDouble(_prefKeyX);
      final savedY = prefs.getDouble(_prefKeyY);

      if (savedX != null && savedY != null) {
        _x = savedX;
        _y = savedY;
      } else {
        // ✅ Right Side, screenHeight - 97
        _x = screenWidth - menuSize - 20;
        _y = screenHeight - 97;
      }

      _x = _x.clamp(0, screenWidth - menuSize);
      _y = _y.clamp(0, screenHeight - menuSize - 80);
    });
  }

  Future<void> _savePosition() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefKeyX, _x);
    await prefs.setDouble(_prefKeyY, _y);
  }

  void _startSnapTimer() {
    if (_isExpanded) return;
    _stopSnapTimer();
    _snapTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !_isExpanded && !_isDragging && !_isSnapping) {
        _smoothSnapToRightSide();
      }
    });
  }

  void _stopSnapTimer() {
    if (_snapTimer != null && _snapTimer!.isActive) {
      _snapTimer!.cancel();
      _snapTimer = null;
    }
  }

  void _smoothSnapToRightSide() {
    if (!mounted || _isExpanded) return;

    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final menuSize = MediaQuery.of(context).size.width < 600 ? 48.0 : 56.0;

    // ✅ Snap to Right Side, screenHeight - 97
    final targetX = screenWidth - menuSize - 20;
    final targetY = screenHeight - 97;

    if ((_x - targetX).abs() > 5 || (_y - targetY).abs() > 5) {
      _isSnapping = true;

      final startX = _x;
      final startY = _y;
      final deltaX = targetX - startX;
      final deltaY = targetY - startY;

      _snapAnimationController.reset();
      _snapAnimationController.forward().then((_) {
        _isSnapping = false;
        _savePosition();
      });

      _snapAnimationController.addListener(() {
        final double t = Curves.easeOutCubic.transform(
          _snapAnimationController.value,
        );
        setState(() {
          _x = startX + (deltaX * t);
          _y = startY + (deltaY * t);
        });
      });
    }
  }

  void _toggleMenu() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    if (_isExpanded) {
      _pulseAnimationController?.stop();
      _stopSnapTimer();
    } else {
      _startSnapTimer();
      if (widget.notificationCount > 0 &&
          mounted &&
          _pulseAnimationController != null) {
        _pulseAnimationController!.repeat(reverse: true);
      }
    }
  }

  void _closeMenu() {
    if (_isExpanded && mounted) {
      setState(() {
        _isExpanded = false;
      });
      _startSnapTimer();
      if (widget.notificationCount > 0 &&
          mounted &&
          _pulseAnimationController != null) {
        _pulseAnimationController!.repeat(reverse: true);
      }
    }
  }

  void _handleSwap() {
    _closeMenu();
    widget.onSwap();
  }

  void _handleDarkModeToggle() {
    _closeMenu();
    widget.onDarkModeToggle();
  }

  void _handleHelp() {
    _closeMenu();
    widget.onHelp();
  }

  @override
  void dispose() {
    _snapAnimationController.dispose();
    _pulseAnimationController?.dispose();
    _stopSnapTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 600;

    final menuSize = isSmallScreen ? 48.0 : 56.0;
    final expandedWidth = isSmallScreen ? 220.0 : 260.0;
    final iconSize = isSmallScreen ? 16.0 : 18.0;
    final badgeSize = isSmallScreen ? 14.0 : 18.0;
    final badgeFontSize = isSmallScreen ? 8.0 : 10.0;

    final totalUnread = widget.notificationCount;

    final baseColor =
        totalUnread > 0 ? const Color(0xFFE57373) : const Color(0xFF0B7A7E);

    final animatedColor = totalUnread > 2 ? const Color(0xFFFF6B35) : baseColor;

    return Stack(
      children: [
        if (_isExpanded)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeMenu,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
        Positioned(
          left: _x,
          top: _y,
          child: GestureDetector(
            onTap: _toggleMenu,
            onPanStart: (_) {
              _isDragging = true;
              _stopSnapTimer();
            },
            onPanUpdate: (details) {
              setState(() {
                double newX = _x + details.delta.dx;
                double newY = _y + details.delta.dy;

                newX = newX.clamp(0, screenSize.width - menuSize);
                newY = newY.clamp(0, screenSize.height - 120);

                _x = newX;
                _y = newY;
              });
            },
            onPanEnd: (details) {
              _isDragging = false;
              _savePosition();
              _startSnapTimer();
            },
            child: _pulseAnimation != null
                ? AnimatedBuilder(
                    animation: _pulseAnimation!,
                    builder: (context, child) {
                      final scale = (totalUnread > 0 && !_isExpanded)
                          ? _pulseAnimation!.value
                          : 1.0;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: _isExpanded ? expandedWidth : menuSize,
                          height: menuSize,
                          decoration: BoxDecoration(
                            color: widget.isDonorMode
                                ? const Color(0xFFD32F2F)
                                : animatedColor,
                            borderRadius: _isExpanded
                                ? BorderRadius.circular(menuSize / 2)
                                : BorderRadius.circular(menuSize / 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.25),
                                blurRadius: 12,
                                spreadRadius: 2,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: _isExpanded
                              ? Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    GestureDetector(
                                      onTap: _handleSwap,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              widget.currentRole == 'student'
                                                  ? Icons.delivery_dining
                                                  : Icons.school,
                                              color: Colors.white,
                                              size: iconSize,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              widget.currentRole == 'student'
                                                  ? "Delivery"
                                                  : "Student",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize:
                                                    isSmallScreen ? 10 : 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _handleDarkModeToggle,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.dark_mode,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              "Dark",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize:
                                                    isSmallScreen ? 10 : 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _handleHelp,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.help_outline,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              "Help",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize:
                                                    isSmallScreen ? 10 : 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Center(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      CustomPaint(
                                        size:
                                            Size(menuSize - 12, menuSize - 12),
                                        painter: SmileyFacePainter(
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (widget.notificationCount > 0 &&
                                          !_isExpanded)
                                        Positioned(
                                          right: 2,
                                          top: -4,
                                          child: Container(
                                            padding: EdgeInsets.all(
                                              isSmallScreen ? 2 : 3,
                                            ),
                                            decoration: const BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                            ),
                                            constraints: BoxConstraints(
                                              minWidth: badgeSize,
                                              minHeight: badgeSize,
                                            ),
                                            child: Text(
                                              widget.notificationCount > 99
                                                  ? '99+'
                                                  : '${widget.notificationCount}',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: badgeFontSize,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                        ),
                      );
                    },
                  )
                : Container(),
          ),
        ),
      ],
    );
  }
}

class SmileyFacePainter extends CustomPainter {
  final Color color;

  SmileyFacePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeWidth = 2;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final eyeRadius = size.width * 0.08;
    final eyeOffsetX = size.width * 0.25;
    final eyeOffsetY = size.height * 0.35;

    canvas.drawCircle(
      Offset(centerX - eyeOffsetX, eyeOffsetY),
      eyeRadius,
      paint,
    );

    canvas.drawCircle(
      Offset(centerX + eyeOffsetX, eyeOffsetY),
      eyeRadius,
      paint,
    );

    final mouthPath = Path();
    final mouthWidth = size.width * 0.4;
    final mouthHeight = size.height * 0.25;
    final mouthStartX = centerX - mouthWidth / 2;
    final mouthEndX = centerX + mouthWidth / 2;
    final mouthY = centerY + size.height * 0.1;

    mouthPath.moveTo(mouthStartX, mouthY);
    mouthPath.quadraticBezierTo(
      centerX,
      mouthY + mouthHeight,
      mouthEndX,
      mouthY,
    );

    canvas.drawPath(mouthPath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
