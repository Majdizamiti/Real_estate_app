import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/property_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_localizations.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/banner_ad_widget.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/property_card.dart';

class HomeScreen extends StatefulWidget {
  /// Bottom-nav index shown first (0 = Home, 1 = Saved). Lets deep links
  /// such as the drawer Saved Properties entry land on the Saved tab.
  final int initialTabIndex;

  const HomeScreen({super.key, this.initialTabIndex = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentNavIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _categories = [
    {'name': 'All', 'icon': Icons.grid_view_rounded},
    {'name': 'House', 'icon': Icons.home_rounded},
    {'name': 'Apartment', 'icon': Icons.apartment_rounded},
    {'name': 'Office', 'icon': Icons.business_rounded},
    {'name': 'Land', 'icon': Icons.landscape_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialTabIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
      if (uid.isNotEmpty) {
        Provider.of<PropertyProvider>(context, listen: false).loadSavedProperties(uid);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final propertyProvider = Provider.of<PropertyProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final loc = AppLocalizations.of(context);

    final userName = authProvider.user?.username ?? 'James Butler';

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: _currentNavIndex == 1
            ? _buildSavedList(propertyProvider)
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row (Drawer Menu + Hello! User + Theme Toggle + User Avatar)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Builder(
                        builder: (ctx) => GestureDetector(
                          onTap: () => Scaffold.of(ctx).openDrawer(),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.menu_rounded, color: AppColors.primary, size: 22),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.translate('welcome_back'),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            userName,
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: themeProvider.toggleTheme,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cardShadow,
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            themeProvider.isDarkMode
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.primaryLight,
                          child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Search Bar + Filter Button
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => propertyProvider.setSearchQuery(val),
                        decoration: InputDecoration(
                          hintText: 'Search...',
                          hintStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
                          prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _showFilterBottomSheet,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Category Icon List
              SizedBox(
                height: 70,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = propertyProvider.selectedCategory == cat['name'];
                    return GestureDetector(
                      onTap: () => propertyProvider.setSelectedCategory(cat['name']),
                      child: Container(
                        margin: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.surface : AppColors.inputBackground,
                                shape: BoxShape.circle,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.cardShadow,
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                cat['icon'] as IconData,
                                color: isSelected ? AppColors.primary : AppColors.textMuted,
                                size: 22,
                              ),
                            ),
                            if (isSelected)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // "All Property" Header + See All link
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'All Property',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.allProperties),
                    child: Text(
                      'See All >',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Horizontal Property Cards Carousel
              SizedBox(
                height: 270,
                child: propertyProvider.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : propertyProvider.properties.isEmpty
                        ? Center(
                            child: Text(
                              'No properties found',
                              style: GoogleFonts.poppins(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: propertyProvider.properties.length,
                            itemBuilder: (context, index) {
                              return PropertyCard(
                                property: propertyProvider.properties[index],
                                isHorizontal: true,
                              );
                            },
                          ),
              ),
              const SizedBox(height: 28),

              // "Featured Property" Header
              Text(
                'Featured Property',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),

              // Vertical Featured Property List
              propertyProvider.isLoading
                  ? const SizedBox()
                  : Column(
                      children: propertyProvider.featuredProperties.map((p) {
                        return PropertyCard(property: p, isHorizontal: false);
                      }).toList(),
                    ),
              const SizedBox(height: 16),
              const BannerAdWidget(),
            ],
          ),
        ),
      ),

      // Custom Bottom Navigation Bar matching designs
      bottomNavigationBar: Container(
        height: 70,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navIcon(Icons.home_outlined, Icons.home, 0),
            _navIcon(Icons.bookmark_outline, Icons.bookmark, 1),
            // Floating Center action button: browse the full catalogue
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.allProperties),
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 24),
              ),
            ),
            _navIcon(Icons.chat_bubble_outline, Icons.chat_bubble, 3),
            _navIcon(Icons.settings_outlined, Icons.settings, 4),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedList(PropertyProvider propertyProvider) {
    final saved = propertyProvider.savedProperties;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saved Properties',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Properties you have bookmarked',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: saved.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bookmark_border_rounded,
                            size: 56, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          'No saved properties yet',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap the bookmark on a property to save it here.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: saved.length,
                    itemBuilder: (context, index) {
                      return PropertyCard(
                        property: saved[index],
                        isHorizontal: false,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _navIcon(IconData unselectedIcon, IconData selectedIcon, int index) {
    final isSelected = _currentNavIndex == index;
    return IconButton(
      icon: Icon(
        isSelected ? selectedIcon : unselectedIcon,
        color: isSelected ? AppColors.primary : AppColors.textMuted,
        size: 24,
      ),
      onPressed: () {
        if (index == 3) {
          Navigator.pushNamed(context, AppRoutes.messages);
          return;
        }
        if (index == 4) {
          Navigator.pushNamed(context, AppRoutes.settings);
          return;
        }
        setState(() => _currentNavIndex = index);
      },
    );
  }
}
