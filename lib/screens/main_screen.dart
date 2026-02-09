import 'dart:math';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'manage_screen.dart';
import 'share_hub_screen.dart';
import 'about_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  int _selectedIndex = 2; // Home as default
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late AnimationController _animationController;
  late Animation<double> _animation;
  int _previousIndex = 2;

  // Drawer Animation
  late AnimationController _drawerController;
  late Animation<double> _drawerAnimation;
  bool _isDrawerOpen = false;

  final List<_NavItemData> _navigationItems = [
    _NavItemData(
      const CategoryManagementScreen(),
      Icons.category_outlined,
      Icons.category,
      'Categoria',
    ),
    _NavItemData(
      const ShareHubScreen(),
      Icons.share_outlined,
      Icons.share,
      'Share',
    ),
    _NavItemData(
      const HomeScreen(),
      Icons.home_outlined,
      Icons.home_filled,
      'Home',
    ),
    _NavItemData(
      const ProductManagementScreen(),
      Icons.inventory_2_outlined,
      Icons.inventory_2,
      'Produtos',
    ),
    _NavItemData(
      const SizedBox.shrink(), // Dummy for "Mais" to trigger drawer
      Icons.menu_rounded,
      Icons.menu_open_rounded,
      'Mais',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutQuart,
    );
    _animationController.value = 1.0;

    _drawerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _drawerAnimation = CurvedAnimation(
      parent: _drawerController,
      curve: Curves.easeOutQuart,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _drawerController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (index == 4) {
      _toggleDrawer();
      return;
    }

    if (index == _selectedIndex) return;

    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });

    _animationController.reset();
    _animationController.forward();
  }

  void _toggleDrawer() {
    setState(() {
      _isDrawerOpen = !_isDrawerOpen;
    });
    if (_isDrawerOpen) {
      _drawerController.forward();
    } else {
      _drawerController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              _navigationItems[0].screen,
              _selectedIndex == 1
                  ? _navigationItems[1].screen
                  : const SizedBox.shrink(),
              _navigationItems[2].screen,
              _navigationItems[3].screen,
              const SizedBox.shrink(),
            ],
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _buildLiquidNavBar()),

          // Custom Smooth Drawer
          _buildCustomDrawerLayer(),
        ],
      ),
      floatingActionButton: _buildGlobalFAB(),
    );
  }

  Widget? _buildGlobalFAB() {
    // Show FAB only for Categories (0) and Products (3)
    if (_selectedIndex != 0 && _selectedIndex != 3) return null;
    if (_isDrawerOpen) return null; // Hide FAB when drawer is open

    return Padding(
      padding: const EdgeInsets.only(bottom: 90), // Offset for liquid bar
      child: FloatingActionButton(
        onPressed: () {
          // Find the active screen and trigger its specific modal
          // Since they are in ManageScreen, we can just use the context
          // to find our provider or just call the dialog directly if exported.
          // For now, I'll rely on the fact that these screens are the SAME
          // instances in the IndexedStack.
          if (_selectedIndex == 0) {
            // Trigger Category Dialog
            const CategoryManagementScreen().showAddDialog(context);
          } else if (_selectedIndex == 3) {
            // Trigger Product Dialog
            const ProductManagementScreen().showAddDialog(context);
          }
        },
        backgroundColor: const Color(0xFF6750A4),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCustomDrawerLayer() {
    return AnimatedBuilder(
      animation: _drawerAnimation,
      builder: (context, child) {
        final double slideValue = 1.0 - _drawerAnimation.value;
        final double opacity = _drawerAnimation.value * 0.5;

        if (_drawerAnimation.value == 0 && !_isDrawerOpen) {
          return const SizedBox.shrink();
        }

        return Stack(
          children: [
            // Backdrop
            GestureDetector(
              onTap: _toggleDrawer,
              child: Container(color: Colors.black.withOpacity(opacity)),
            ),

            // Drawer Content
            Positioned(
              right: -slideValue * MediaQuery.of(context).size.width * 0.75,
              top: 0,
              bottom: 0,
              width: MediaQuery.of(context).size.width * 0.75,
              child: _buildRightDrawerContent(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRightDrawerContent() {
    final List<_DrawerItem> drawerItems = [
      _DrawerItem(Icons.share_rounded, 'Share', 1),
      _DrawerItem(Icons.home_rounded, 'Home', 2),
      _DrawerItem(Icons.inventory_2_rounded, 'Produtos', 3),
      _DrawerItem(Icons.category_rounded, 'Categorias', 0),
      _DrawerItem(Icons.info_outline_rounded, 'Sobre', -1),
    ];

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(30),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Menu',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -1,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _toggleDrawer,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 1,
                  ),
                  itemCount: drawerItems.length,
                  itemBuilder: (context, index) {
                    final item = drawerItems[index];
                    return _buildDrawerCard(item);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerCard(_DrawerItem item) {
    return GestureDetector(
      onTap: () {
        _toggleDrawer(); // Close drawer
        if (item.index == -1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AboutScreen()),
          );
        } else {
          _onItemTapped(item.index);
        }
      },
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(4, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(-2, 0),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  item.icon,
                  size: 32,
                  color: const Color(0xFF6750A4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF49454F),
            ),
          ),
        ],
      ),
    );
  }

  // ... rest of the navigation bar logic remains the same ...

  Widget _buildLiquidNavBar() {
    final double deviceWidth = MediaQuery.of(context).size.width;
    final double itemWidth = deviceWidth / _navigationItems.length;

    return SafeArea(
      bottom: true,
      child: Container(
        height: 85,
        decoration: BoxDecoration(
          color: Colors.transparent,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The background with the "dip"
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  size: const Size(double.infinity, 85),
                  painter: _LiquidNavPainter(
                    selectedIndex: _selectedIndex,
                    previousIndex: _previousIndex,
                    animationValue: _animation.value,
                    itemWidth: itemWidth,
                    totalItems: _navigationItems.length,
                  ),
                );
              },
            ),

            // The floating "bubble" circle
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                final double t = _animation.value;
                final double currentX =
                    (_previousIndex + (_selectedIndex - _previousIndex) * t) *
                        itemWidth +
                    (itemWidth / 2);

                // Liquid effect: bubble shrinks smoothly as it moves
                // Use sin for a perfectly smooth transition from 1.0 to 0.6 and back to 1.0
                final double bubbleScale = 1.0 - (sin(pi * t) * 0.35);
                final double bubbleY = -20.0 + (25 * (1.0 - bubbleScale));

                return Positioned(
                  left: currentX - 30, // Circle radius is 30
                  top: bubbleY,
                  child: Transform.scale(
                    scale: bubbleScale,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6750A4),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 4,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF6750A4,
                            ).withValues(alpha: 0.4),
                            blurRadius: 12,
                            spreadRadius: 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        _navigationItems[_selectedIndex].solidIcon,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                );
              },
            ),

            // Icons
            Row(
              children: List.generate(_navigationItems.length, (index) {
                final isSelected = index == _selectedIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _onItemTapped(index),
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 85,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 15),
                          if (!isSelected) ...[
                            Icon(
                              _navigationItems[index].outlineIcon,
                              color: Colors.grey.shade400,
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _navigationItems[index].label,
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 25),
                            Text(
                              _navigationItems[index].label,
                              style: const TextStyle(
                                color: Color(0xFF6750A4),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidNavPainter extends CustomPainter {
  final int selectedIndex;
  final int previousIndex;
  final double animationValue;
  final double itemWidth;
  final int totalItems;

  _LiquidNavPainter({
    required this.selectedIndex,
    required this.previousIndex,
    required this.animationValue,
    required this.itemWidth,
    required this.totalItems,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path();

    // Interpolated center point of the "dip"
    final double t = animationValue;
    final double currentCenterX =
        (previousIndex + (selectedIndex - previousIndex) * t) * itemWidth +
        (itemWidth / 2);

    path.moveTo(0, 0);

    // Line to the start of the "dip"
    path.lineTo(currentCenterX - 60, 0);

    // Deep liquid curve (the "dip")
    path.cubicTo(
      currentCenterX - 40,
      0,
      currentCenterX - 35,
      35,
      currentCenterX,
      35,
    );
    path.cubicTo(
      currentCenterX + 35,
      35,
      currentCenterX + 40,
      0,
      currentCenterX + 60,
      0,
    );

    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // Draw the main background
    canvas.drawPath(path, paint);

    // Draw a subtle border on top
    final borderPaint = Paint()
      ..color = Colors.grey.shade100
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final borderPath = Path();
    borderPath.moveTo(0, 0);
    borderPath.lineTo(currentCenterX - 60, 0);
    borderPath.cubicTo(
      currentCenterX - 40,
      0,
      currentCenterX - 35,
      35,
      currentCenterX,
      35,
    );
    borderPath.cubicTo(
      currentCenterX + 35,
      35,
      currentCenterX + 40,
      0,
      currentCenterX + 60,
      0,
    );
    borderPath.lineTo(size.width, 0);
    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidNavPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}

class _NavItemData {
  final Widget screen;
  final IconData outlineIcon;
  final IconData solidIcon;
  final String label;

  _NavItemData(this.screen, this.outlineIcon, this.solidIcon, this.label);
}

class _DrawerItem {
  final IconData icon;
  final String label;
  final int index;

  _DrawerItem(this.icon, this.label, this.index);
}
