import 'package:flutter/material.dart';
import '../../navigation/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import 'explore_tab.dart';
import 'home_tab.dart';
import 'my_items_tab.dart';
import 'profile_tab.dart';
import 'wishlist_tab.dart';

/// HomeScreen is the root scaffold after authentication, providing a bottom
/// navigation bar with five modular tabs.
class HomeScreen extends StatefulWidget {
  final int initialIndex;

  const HomeScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _currentIndex;
  String _exploreCategory = 'All';
  String _exploreQuery = '';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onNavigateTab(int index, {String? category, String? query}) {
    setState(() {
      _currentIndex = index;
      if (category != null) _exploreCategory = category;
      if (query != null) _exploreQuery = query;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authViewModel = AuthViewModel();
    final productViewModel = ProductViewModel();

    // Auth guard: If user somehow got here unauthenticated, route back to login
    if (!authViewModel.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final List<Widget> tabs = [
      HomeTab(
        onNavigateTab: _onNavigateTab,
      ),
      ExploreTab(
        initialCategory: _exploreCategory,
        initialQuery: _exploreQuery,
      ),
      WishlistTab(
        onExploreTap: () => _onNavigateTab(1),
      ),
      MyItemsTab(
        onAddListing: () {
          Navigator.pushNamed(context, AppRoutes.addEditProduct);
        },
      ),
      const ProfileTab(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: productViewModel,
        builder: (context, _) {
          final wishlistCount = productViewModel.wishlistProducts.length;

          return Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(15),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.explore_outlined),
                  activeIcon: Icon(Icons.explore_rounded),
                  label: 'Explore',
                ),
                BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: wishlistCount > 0,
                    label: Text(
                      '$wishlistCount',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: AppColors.accentDark,
                    textColor: Colors.white,
                    child: const Icon(Icons.favorite_outline_rounded),
                  ),
                  activeIcon: Badge(
                    isLabelVisible: wishlistCount > 0,
                    label: Text(
                      '$wishlistCount',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: AppColors.accentDark,
                    textColor: Colors.white,
                    child: const Icon(Icons.favorite_rounded),
                  ),
                  label: 'Wishlist',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.inventory_2_outlined),
                  activeIcon: Icon(Icons.inventory_2_rounded),
                  label: 'My Items',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline_rounded),
                  activeIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
