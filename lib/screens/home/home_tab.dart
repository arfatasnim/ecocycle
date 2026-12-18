import 'package:flutter/material.dart';
import '../../navigation/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/product_card.dart';
import '../../widgets/search_bar_widget.dart';
import '../../widgets/section_header.dart';

/// HomeTab dashboard showing personalized greetings, sustainability banner,
/// category shortcuts, featured finds, recently added items, and quick listing.
/// Connected to Layer 2 ProductViewModel & AuthViewModel.
class HomeTab extends StatelessWidget {
  final Function(int index, {String? category, String? query}) onNavigateTab;

  const HomeTab({
    super.key,
    required this.onNavigateTab,
  });

  static const List<Map<String, dynamic>> _categories = [
    {'name': 'Clothing', 'icon': Icons.checkroom_rounded},
    {'name': 'Electronics', 'icon': Icons.devices_rounded},
    {'name': 'Books', 'icon': Icons.menu_book_rounded},
    {'name': 'Home', 'icon': Icons.eco_rounded},
    {'name': 'Accessories', 'icon': Icons.backpack_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    final authViewModel = AuthViewModel();
    final productViewModel = ProductViewModel();
    final user = authViewModel.currentUser;
    final userName = user?.name.split(' ').first ?? 'Arfa';

    return ListenableBuilder(
      listenable: productViewModel,
      builder: (context, _) {
        final featuredProducts = productViewModel.featuredProducts;
        final recentProducts = productViewModel.recentlyAddedProducts;

        // UI State: Loading Indicator while fetching remote catalog initially
        if (productViewModel.isLoading && productViewModel.allProducts.isEmpty) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    'Loading EcoCycle items...',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // UI State: Error display with Try Again button if network failed and cache empty
        if (productViewModel.isError && productViewModel.allProducts.isEmpty) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFEBEE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.wifi_off_rounded,
                        size: 48,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Unable to Connect',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      productViewModel.errorMessage ??
                          'A network error occurred while reaching the server. Please check your internet connection.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: () => productViewModel.loadProducts(forceRefresh: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await productViewModel.loadProducts(forceRefresh: true);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top App Bar / Greeting Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hello, $userName! 👋',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Give your unused items a new life.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Quick Action: List an Item Button
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, AppRoutes.addEditProduct);
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                          label: const Text('List Item'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    if (productViewModel.errorMessage != null &&
                        productViewModel.allProducts.isNotEmpty) ...[
                      _buildOfflineBanner(productViewModel),
                      const SizedBox(height: 16),
                    ],

                    // Search Bar Widget
                    SearchBarWidget(
                      readOnly: true,
                      onTap: () {
                        // Switch directly to Explore tab
                        onNavigateTab(1);
                      },
                      hintText: 'Search items, clothing, books, electronics...',
                    ),
                    const SizedBox(height: 20),

                    // Sustainability Impact Banner
                    _buildSustainabilityBanner(context),
                    const SizedBox(height: 24),

                    // Category Shortcuts
                    SectionHeader(
                      title: 'Categories',
                      subtitle: 'Browse circular products by category',
                      actionTitle: 'Explore All',
                      onActionTap: () => onNavigateTab(1),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          return CategoryChip(
                            label: cat['name'] as String,
                            icon: cat['icon'] as IconData,
                            isSelected: false,
                            onTap: () {
                              onNavigateTab(1, category: cat['name'] as String);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Featured Finds Section
                    SectionHeader(
                      title: 'Featured Finds',
                      subtitle: 'Popular pre-loved treasures in your community',
                      actionTitle: 'See All',
                      onActionTap: () => onNavigateTab(1),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 275,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: featuredProducts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final product = featuredProducts[index];
                          return SizedBox(
                            width: 195,
                            child: ProductCard(
                              product: product,
                              isWishlisted: productViewModel.isWishlisted(product.id),
                              onTap: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.productDetails,
                                  arguments: product,
                                );
                              },
                              onWishlistToggle: () {
                                productViewModel.toggleWishlist(product.id);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Recently Added Section
                    SectionHeader(
                      title: 'Recently Added',
                      subtitle: 'Fresh listings from fellow eco-heroes',
                      actionTitle: 'Explore All',
                      onActionTap: () => onNavigateTab(1),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.70,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: recentProducts.take(4).length,
                      itemBuilder: (context, index) {
                        final product = recentProducts[index];
                        return ProductCard(
                          product: product,
                          isWishlisted: productViewModel.isWishlisted(product.id),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.productDetails,
                              arguments: product,
                            );
                          },
                          onWishlistToggle: () {
                            productViewModel.toggleWishlist(product.id);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Big Action Banner: List an Item Callout
                    _buildListAnItemBanner(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOfflineBanner(ProductViewModel productViewModel) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withAlpha(160)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.accentDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              productViewModel.errorMessage ??
                  'Showing saved items while offline.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => productViewModel.loadProducts(forceRefresh: true),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildSustainabilityBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primaryDark,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(50),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'CIRCULAR IMPACT 🌱',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '1,420 kg CO₂ Saved',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Community members saved 285+ items from landfills this month.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withAlpha(220),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.recycling_rounded,
              color: AppColors.accent,
              size: 34,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListAnItemBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondary.withAlpha(120), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volunteer_activism_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Have items you no longer use?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Sell at a fair price or donate for free to someone in your local community. Earn Eco Points and keep resources circulating!',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.addEditProduct);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('List an Item for Sale or Donation'),
            ),
          ),
        ],
      ),
    );
  }
}
