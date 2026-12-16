import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_name': 'Propertio',
      'welcome_back': 'Welcome Back!',
      'login_title': 'Sign in to your account',
      'email': 'Email Address',
      'password': 'Password',
      'login_btn': 'Sign In',
      'google_signin': 'Sign in with Google',
      'register_prompt': 'Don\'t have an account? Sign Up',
      'register_title': 'Create Account',
      'username': 'User Name',
      'register_btn': 'Sign Up',
      'search_hint': 'Search by address, city or title...',
      'categories': 'Categories',
      'all': 'All',
      'apartment': 'Apartment',
      'house': 'House',
      'office': 'Office',
      'land': 'Land',
      'featured_properties': 'Featured Properties',
      'saved_properties': 'Saved Properties',
      'home': 'Home',
      'messages': 'Messages',
      'dashboard': 'Dashboard',
      'settings': 'Settings',
      'news': 'Market News',
      'add_property': 'Add Property',
      'edit_property': 'Edit Property',
      'dark_mode': 'Dark Mode',
      'language': 'Language',
      'french': 'Français',
      'english': 'English',
      'arabic': 'العربية',
      'logout': 'Log Out',
      'bedrooms': 'Bedrooms',
      'bathrooms': 'Bathrooms',
      'kitchens': 'Kitchens',
      'sqft': 'Sqft',
      'price': 'Price',
      'book_tour': 'Book a Tour',
      'message_owner': 'Message Owner',
      'call_owner': 'Call Owner',
      'tour_booked_title': 'Tour Booking Confirmed!',
      'tour_booked_body': 'Your appointment with the property owner has been scheduled.',
      'saved_notification_title': 'Property Saved',
      'saved_notification_body': 'Property has been added to your favorites list.',
      'no_properties': 'No properties found matching your criteria.',
      'error_occurred': 'An error occurred. Please try again.',
      'retry': 'Retry',
      'today': 'Today',
      'yesterday': 'Yesterday',
      'my_tours': 'My Tours',
      'tour_requests': 'Tour Requests',
      'role_client': 'Buyer / Tenant',
      'role_owner': 'Property Owner',
      'role_admin': 'Admin',
    },
    'fr': {
      'app_name': 'Propertio',
      'welcome_back': 'Bon retour !',
      'login_title': 'Connectez-vous à votre compte',
      'email': 'Adresse email',
      'password': 'Mot de passe',
      'login_btn': 'Se connecter',
      'google_signin': 'Se connecter avec Google',
      'register_prompt': 'Vous n\'avez pas de compte ? S\'inscrire',
      'register_title': 'Créer un compte',
      'username': 'Nom d\'utilisateur',
      'register_btn': 'S\'inscrire',
      'search_hint': 'Rechercher par adresse, ville ou titre...',
      'categories': 'Catégories',
      'all': 'Tous',
      'apartment': 'Appartement',
      'house': 'Maison',
      'office': 'Bureau',
      'land': 'Terrain',
      'featured_properties': 'Propriétés en vedette',
      'saved_properties': 'Propriétés enregistrées',
      'home': 'Accueil',
      'messages': 'Messages',
      'dashboard': 'Tableau de bord',
      'settings': 'Paramètres',
      'news': 'Actualités Immo',
      'add_property': 'Ajouter une propriété',
      'edit_property': 'Modifier la propriété',
      'dark_mode': 'Mode sombre',
      'language': 'Langue',
      'french': 'Français',
      'english': 'English',
      'arabic': 'العربية',
      'logout': 'Se déconnecter',
      'bedrooms': 'Chambres',
      'bathrooms': 'Salles de bain',
      'kitchens': 'Cuisines',
      'sqft': 'm²',
      'price': 'Prix',
      'book_tour': 'Réserver une visite',
      'message_owner': 'Contacter le propriétaire',
      'call_owner': 'Appeler le propriétaire',
      'tour_booked_title': 'Visite confirmée !',
      'tour_booked_body': 'Votre rendez-vous avec le propriétaire a été planifié.',
      'saved_notification_title': 'Propriété enregistrée',
      'saved_notification_body': 'La propriété a été ajoutée à vos favoris.',
      'no_properties': 'Aucune propriété ne correspond à vos critères.',
      'error_occurred': 'Une erreur est survenue. Veuillez réessayer.',
      'retry': 'Réessayer',
      'today': "Aujourd'hui",
      'yesterday': 'Hier',
      'my_tours': 'Mes visites',
      'tour_requests': 'Demandes de visite',
      'role_client': 'Acheteur / Locataire',
      'role_owner': 'Propriétaire',
      'role_admin': 'Administrateur',
    },
    'ar': {
      'app_name': 'بروبرتيو',
      'welcome_back': 'مرحباً بعودتك!',
      'login_title': 'تسجيل الدخول إلى حسابك',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'login_btn': 'تسجيل الدخول',
      'google_signin': 'تسجيل الدخول عبر Google',
      'register_prompt': 'ليس لديك حساب؟ إنشاء حساب جديد',
      'register_title': 'إنشاء حساب جديد',
      'username': 'اسم المستخدم',
      'register_btn': 'إنشاء حساب',
      'search_hint': 'ابحث بالعنوان، المدينة أو اسم العقار...',
      'categories': 'الفئات',
      'all': 'الكل',
      'apartment': 'شقة',
      'house': 'منزل',
      'office': 'مكتب',
      'land': 'أرض',
      'featured_properties': 'العقارات المميزة',
      'saved_properties': 'العقارات المحفوظة',
      'home': 'الرئيسية',
      'messages': 'الرسائل',
      'dashboard': 'لوحة التحكم',
      'settings': 'الإعدادات',
      'news': 'أخبار العقارات',
      'add_property': 'إضافة عقار',
      'edit_property': 'تعديل العقار',
      'dark_mode': 'الوضع الداكن',
      'language': 'اللغة',
      'french': 'Français',
      'english': 'English',
      'arabic': 'العربية',
      'logout': 'تسجيل الخروج',
      'bedrooms': 'غرف النوم',
      'bathrooms': 'حمامات',
      'kitchens': 'مطابخ',
      'sqft': 'قدم مربع',
      'price': 'السعر',
      'book_tour': 'حجز معاينة',
      'message_owner': 'مراسلة المالك',
      'call_owner': 'الاتصال بالمالك',
      'tour_booked_title': 'تم تأكيد حجز المعاينة!',
      'tour_booked_body': 'تم تحديد موعدك مع مالك العقار بنجاح.',
      'saved_notification_title': 'تم حفظ العقار',
      'saved_notification_body': 'تم إدراج العقار في قائمة مفضلاتك.',
      'no_properties': 'لم يتم العثور على عقارات تطابق بحثك.',
      'error_occurred': 'حدث خطأ. يرجى المحاولة مرة أخرى.',
      'retry': 'إعادة المحاولة',
      'today': 'اليوم',
      'yesterday': 'أمس',
      'my_tours': 'جولاتي',
      'tour_requests': 'طلبات الجولة',
      'role_client': 'مشتري / مستأجر',
      'role_owner': 'مالك عقار',
      'role_admin': 'مسؤول',
    },
  };

  String translate(String key) {
    final lang = locale.languageCode;
    return _localizedValues[lang]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'fr', 'ar'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
