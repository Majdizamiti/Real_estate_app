import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

import 'providers/auth_provider.dart';
import 'providers/property_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'services/notification_service.dart';
import 'services/ad_service.dart';
import 'utils/app_colors.dart';
import 'utils/app_routes.dart';
import 'utils/app_localizations.dart';

import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/client/home_screen.dart';
import 'screens/client/all_properties_screen.dart';
import 'screens/client/property_details_screen.dart';
import 'screens/client/news_screen.dart';
import 'screens/owner/owner_dashboard.dart';
import 'screens/owner/add_property_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/chat/messages_screen.dart';
import 'screens/bookings/bookings_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}

  await AdService.initialize();
  await NotificationService().init(navigatorKey);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const PropertioApp());
}

class PropertioApp extends StatelessWidget {
  const PropertioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PropertyProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, langProvider, _) {
          return MaterialApp(
            title: 'Propertio',
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            locale: langProvider.locale,
            supportedLocales: const [
              Locale('en', ''),
              Locale('fr', ''),
              Locale('ar', ''),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            themeMode: themeProvider.themeMode,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF7F9FC),
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary,
                brightness: Brightness.light,
                primary: AppColors.primary,
              ),
              textTheme: GoogleFonts.poppinsTextTheme(),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0F172A),
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary,
                brightness: Brightness.dark,
                primary: AppColors.primary,
                surface: const Color(0xFF1E293B),
              ),
              textTheme: GoogleFonts.poppinsTextTheme(
                ThemeData.dark().textTheme,
              ),
            ),
            initialRoute: AppRoutes.splash,
            routes: {
              AppRoutes.splash: (context) => const SplashScreen(),
              AppRoutes.onboarding: (context) => const OnboardingScreen(),
              AppRoutes.login: (context) => const LoginScreen(),
              AppRoutes.register: (context) => const RegisterScreen(),
              AppRoutes.clientHome: (context) {
                final args = ModalRoute.of(context)?.settings.arguments;
                return HomeScreen(initialTabIndex: args is int ? args : 0);
              },
              AppRoutes.allProperties: (context) => const AllPropertiesScreen(),
              AppRoutes.myTours: (context) => const BookingsScreen.myTours(),
              AppRoutes.tourRequests: (context) => const BookingsScreen.tourRequests(),
              AppRoutes.propertyDetails: (context) => const PropertyDetailsScreen(),
              AppRoutes.ownerDashboard: (context) => const OwnerDashboard(),
              AppRoutes.addProperty: (context) => const AddPropertyScreen(),
              AppRoutes.settings: (context) => const SettingsScreen(),
              AppRoutes.messages: (context) => const MessagesScreen(),
              '/news': (context) => const NewsScreen(),
            },
          );
        },
      ),
    );
  }
}
