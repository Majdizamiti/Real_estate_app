import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_localizations.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final user = authProvider.user;
    final loc = AppLocalizations.of(context);

    return Drawer(
      backgroundColor: AppColors.surface,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              color: AppColors.primary,
            ),
            accountName: Text(
              user?.username ?? 'Propertio User',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            accountEmail: Text(
              user?.email ?? 'guest@propertio.com',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.white70,
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              backgroundImage: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                  ? NetworkImage(user.photoUrl!)
                  : null,
              child: (user?.photoUrl == null || user!.photoUrl!.isEmpty)
                  ? const Icon(Icons.person, size: 36, color: AppColors.primary)
                  : null,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined, color: AppColors.primary),
            title: Text(loc.translate('home'), style: GoogleFonts.poppins()),
            onTap: () {
              final isAlreadyHome =
                  ModalRoute.of(context)?.settings.name == AppRoutes.clientHome;
              Navigator.pop(context);
              if (!isAlreadyHome) {
                Navigator.pushNamed(context, AppRoutes.clientHome);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_outline_rounded, color: AppColors.primary),
            title: Text(loc.translate('saved_properties'), style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
              // Argument 1 = Saved tab (see the clientHome route in main.dart).
              Navigator.pushNamed(context, AppRoutes.clientHome, arguments: 1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.event_available_outlined, color: AppColors.primary),
            title: Text(loc.translate('my_tours'), style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.myTours);
            },
          ),
          if (user?.isOwner == true)
            ListTile(
              leading: const Icon(Icons.maps_home_work_outlined, color: AppColors.primary),
              title: Text(loc.translate('dashboard'), style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.ownerDashboard);
              },
            ),
          if (user?.isOwner == true)
            ListTile(
              leading: const Icon(Icons.inbox_rounded, color: AppColors.primary),
              title: Text(loc.translate('tour_requests'), style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.tourRequests);
              },
            ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
            title: Text(loc.translate('messages'), style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.messages);
            },
          ),
          ListTile(
            leading: const Icon(Icons.newspaper, color: AppColors.primary),
            title: Text(loc.translate('news'), style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/news');
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
            title: Text(loc.translate('settings'), style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.settings);
            },
          ),
          const Divider(),
          // Dark Mode Switch
          SwitchListTile(
            secondary: Icon(
              themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
              color: AppColors.primary,
            ),
            title: Text(loc.translate('dark_mode'), style: GoogleFonts.poppins()),
            value: themeProvider.isDarkMode,
            onChanged: (val) {
              themeProvider.setDarkMode(val);
            },
          ),
          // Language Switcher Submenu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.translate('language'),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _langChip(context, 'EN', 'en', langProvider.locale.languageCode),
                    const SizedBox(width: 8),
                    _langChip(context, 'FR', 'fr', langProvider.locale.languageCode),
                    const SizedBox(width: 8),
                    _langChip(context, 'AR', 'ar', langProvider.locale.languageCode),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: Text(
              loc.translate('logout'),
              style: GoogleFonts.poppins(color: Colors.redAccent),
            ),
            onTap: () async {
              Navigator.pop(context);
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _langChip(
      BuildContext context, String label, String code, String currentCode) {
    final isSelected = code == currentCode;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      onSelected: (_) {
        Provider.of<LanguageProvider>(context, listen: false).setLanguage(code);
      },
    );
  }
}
