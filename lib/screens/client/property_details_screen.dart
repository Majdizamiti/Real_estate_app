import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../models/property_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/property_provider.dart';
import '../../services/database_service.dart';
import '../../services/notification_service.dart';
import '../../services/ad_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_localizations.dart';
import '../chat/call_screen.dart';
import '../chat/chat_screen.dart';
import 'owner_profile_screen.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final PropertyModel? property;

  const PropertyDetailsScreen({super.key, this.property});

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  final DatabaseService _db = DatabaseService();
  final MapController _mapController = MapController();
  static final Map<String, LatLng> _geocodeCache = {};

  String _selectedMapCategory = 'Location Map';

  bool _isAmenitiesExpanded = false;
  bool _isInteriorExpanded = false;
  bool _isConstructionExpanded = false;
  bool _isMapLoading = false;
  LatLng? _mapCenter;
  Future<UserModel>? _ownerFuture;
  String? _loadedOwnerId;

  static LatLng? _quickMatchAddress(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('new york') || lower.contains('manhattan') || lower.contains(' ny')) {
      return const LatLng(40.7128, -74.0060);
    }
    if (lower.contains('los angeles') || lower.contains('la')) {
      return const LatLng(34.0522, -118.2437);
    }
    if (lower.contains('austin')) {
      return const LatLng(30.2672, -97.7431);
    }
    if (lower.contains('miami')) {
      return const LatLng(25.7617, -80.1918);
    }
    if (lower.contains('chicago')) {
      return const LatLng(41.8781, -87.6298);
    }
    if (lower.contains('san francisco')) {
      return const LatLng(37.7749, -122.4194);
    }
    if (lower.contains('london')) {
      return const LatLng(51.5074, -0.1278);
    }
    if (lower.contains('paris')) {
      return const LatLng(48.8566, 2.3522);
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _resolveCoordinates();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
      if (uid.isNotEmpty) {
        Provider.of<PropertyProvider>(context, listen: false).loadSavedProperties(uid);
      }
    });
  }

  /// Resolves the property shown on this screen (constructor arg or route arguments).
  PropertyModel _currentProperty() {
    return widget.property ??
        (ModalRoute.of(context)?.settings.arguments as PropertyModel?) ??
        PropertyModel(
          id: 'prop_1',
          title: 'Deluxe Apartment',
          type: 'Apartment',
          price: 267000.0,
          address: '2817 Street NY, New York',
          bedrooms: 4,
          bathrooms: 3,
          kitchens: 1,
          sqft: 2000.0,
          imageUrl: 'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=800&q=80',
          isFeatured: true,
          ownerId: 'owner_1',
          latitude: 40.7128,
          longitude: -74.0060,
        );
  }

  /// Resolves the property's coordinates non-blockingly for instant map display.
  Future<void> _resolveCoordinates() async {
    final prop = _currentProperty();

    // 1. Stored coordinates on property model
    if (prop.latitude != null && prop.longitude != null) {
      if (mounted) {
        setState(() {
          _mapCenter = LatLng(prop.latitude!, prop.longitude!);
          _isMapLoading = false;
        });
      }
      return;
    }

    final address = prop.address.trim();
    if (address.isEmpty) {
      if (mounted) {
        setState(() {
          _mapCenter = const LatLng(40.7128, -74.0060);
          _isMapLoading = false;
        });
      }
      return;
    }

    // 2. In-memory cache check
    if (_geocodeCache.containsKey(address)) {
      if (mounted) {
        setState(() {
          _mapCenter = _geocodeCache[address]!;
          _isMapLoading = false;
        });
      }
      return;
    }

    // 3. Quick address/city match for instant 0ms map render
    final quickMatch = _quickMatchAddress(address);
    final initialCenter = quickMatch ?? const LatLng(40.7128, -74.0060);

    if (mounted) {
      setState(() {
        _mapCenter = initialCenter;
        _isMapLoading = false;
      });
    }

    // 4. Background refinement (asynchronous, non-blocking)
    _fetchCoordinatesInBackground(address);
  }

  Future<void> _fetchCoordinatesInBackground(String address) async {
    LatLng? resolved;
    final encoded = Uri.encodeComponent(address);

    // Try Nominatim (3s fast timeout)
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&limit=1&q=$encoded',
      );
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'reale_state_app/1.0',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final results = jsonDecode(response.body) as List<dynamic>;
        if (results.isNotEmpty) {
          final lat = double.tryParse(results[0]['lat']?.toString() ?? '');
          final lng = double.tryParse(results[0]['lon']?.toString() ?? '');
          if (lat != null && lng != null) {
            resolved = LatLng(lat, lng);
          }
        }
      }
    } catch (e) {
      debugPrint('Nominatim geocode background error: $e');
    }

    // Fallback: Photon (3s fast timeout)
    if (resolved == null) {
      try {
        final url = Uri.parse(
          'https://photon.komoot.io/api/?q=$encoded&limit=1',
        );
        final response = await http.get(
          url,
          headers: {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 3));

        if (response.statusCode == 200 && response.body.isNotEmpty) {
          final data = jsonDecode(response.body);
          final features = data['features'] as List<dynamic>?;
          if (features != null && features.isNotEmpty) {
            final coords = features[0]['geometry']['coordinates'] as List<dynamic>;
            final lng = (coords[0] as num).toDouble();
            final lat = (coords[1] as num).toDouble();
            resolved = LatLng(lat, lng);
          }
        }
      } catch (e) {
        debugPrint('Photon geocode background error: $e');
      }
    }

    if (resolved != null) {
      _geocodeCache[address] = resolved;
      if (mounted) {
        setState(() {
          _mapCenter = resolved;
        });
        try {
          _mapController.move(resolved, 15.0);
        } catch (_) {}
      }
    }
  }

  Future<UserModel> _getOwner(String ownerId) {
    if (_ownerFuture == null || _loadedOwnerId != ownerId) {
      _loadedOwnerId = ownerId;
      _ownerFuture = _db.getOwnerOrFallback(ownerId);
    }
    return _ownerFuture!;
  }

  Future<void> _messageOwner(UserModel owner, PropertyModel prop) async {
    final currentUser =
        Provider.of<AuthProvider>(context, listen: false).user;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to message the owner.')),
      );
      return;
    }

    final thread = await Provider.of<ChatProvider>(context, listen: false)
        .openChat(
      currentUser: currentUser,
      otherUser: owner,
      property: prop,
    );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: thread.chatId,
            peerUser: owner,
            property: prop,
          ),
        ),
      );
    }
  }

  void _callOwner(UserModel owner, PropertyModel prop, {bool video = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CallScreen(
          peerUser: owner,
          initialVideoCall: video,
          property: prop,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Fallback default property if navigated without arguments
    final PropertyModel prop = widget.property ??
        (ModalRoute.of(context)?.settings.arguments as PropertyModel?) ??
        PropertyModel(
          id: 'prop_1',
          title: 'Deluxe Apartment',
          type: 'Apartment',
          price: 267000.0,
          address: '2BW Street NY, New York',
          bedrooms: 4,
          bathrooms: 3,
          kitchens: 1,
          sqft: 2000.0,
          imageUrl: 'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=800&q=80',
          isFeatured: true,
          ownerId: 'owner_1',
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar Navigation Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.primary),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    'Property Details',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Consumer<PropertyProvider>(
                    builder: (context, propertyProvider, _) {
                      final isSaved = propertyProvider.isSaved(prop.id);
                      return GestureDetector(
                        onTap: () async {
                          final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
                          if (uid.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please log in to save properties.')),
                            );
                            return;
                          }
                          final nowSaved = await propertyProvider.toggleSaved(prop.id, uid);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(nowSaved ? 'Property saved to your list.' : 'Property removed from saved list.'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Property Details',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Main Property Card
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Rounded Image
                          Hero(
                            tag: 'prop_img_${prop.id}',
                            child: ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(24),
                                topRight: Radius.circular(24),
                              ),
                              child: Image.network(
                                prop.imageUrl,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  height: 180,
                                  color: Colors.grey.shade300,
                                  child: const Icon(Icons.apartment, size: 60, color: Colors.grey),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        prop.title,
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${prop.price.round()} TND',
                                      style: GoogleFonts.poppins(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        prop.address,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '(${prop.sqft.round()}sqft)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Specs Row
                                Row(
                                  children: [
                                    _specItem(Icons.bed, '${prop.bedrooms} Bed'),
                                    const SizedBox(width: 16),
                                    _specItem(Icons.bathtub_outlined, '${prop.bathrooms} Bath'),
                                    const SizedBox(width: 16),
                                    _specItem(Icons.kitchen_outlined, '${prop.kitchens} Kitchen'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Owner / Broker Card (Dynamic owner lookup + Message & Call + Owner Profile)
                    FutureBuilder<UserModel>(
                      future: _getOwner(prop.ownerId),
                      builder: (context, snapshot) {
                        final owner = snapshot.data ??
                            UserModel(
                              uid: prop.ownerId,
                              email: 'owner@propertio.com',
                              username: 'Property Owner',
                              role: UserRole.propertyOwner,
                            );
                        final ownerPhoto = owner.photoUrl ??
                            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80';

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OwnerProfileScreen(
                                  owner: owner,
                                  initialProperty: prop,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: AppColors.primaryLight,
                                      backgroundImage: NetworkImage(ownerPhoto),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            owner.username,
                                            style: GoogleFonts.poppins(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Property Owner • View Profile',
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _messageOwner(owner, prop),
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEEF6FF),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.chat_bubble_rounded,
                                          color: Color(0xFF38BDF8),
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => _callOwner(owner, prop),
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEBFBF3),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.call_rounded,
                                          color: Color(0xFF22C55E),
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Tap to view ${owner.username}\'s profile, schedule a visit, or send a direct message or call.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: List.generate(
                                    5,
                                    (index) => const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFFF9F43),
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Accordion Sections (Amenities, Interior, Construction)
                    _accordionSection(
                      title: 'Amenities',
                      isExpanded: _isAmenitiesExpanded,
                      onToggle: () => setState(() => _isAmenitiesExpanded = !_isAmenitiesExpanded),
                      items: ['Swimming Pool', '24/7 Security', 'Gym & Fitness Center', 'Balcony View', 'Parking Garage'],
                    ),
                    _accordionSection(
                      title: 'Interior Details',
                      isExpanded: _isInteriorExpanded,
                      onToggle: () => setState(() => _isInteriorExpanded = !_isInteriorExpanded),
                      items: ['Hardwood Flooring', 'Central Air Conditioning', 'Modular Kitchen', 'Walk-in Closet'],
                    ),
                    _accordionSection(
                      title: 'Construction Details',
                      isExpanded: _isConstructionExpanded,
                      onToggle: () => setState(() => _isConstructionExpanded = !_isConstructionExpanded),
                      items: ['Built in 2022', 'Reinforced Concrete Structure', 'Earthquake Resistant', 'Premium Glass Windows'],
                    ),
                    const SizedBox(height: 24),

                    // Location Map & Details Section
                    Text(
                      'Location Map & Details',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Filter Pills (Location Map | Hospital | School)
                    Row(
                      children: ['Location Map', 'Hospital', 'School'].map((cat) {
                        final isSelected = _selectedMapCategory == cat;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedMapCategory = cat),
                          child: Container(
                            margin: const EdgeInsets.only(right: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFED5555) : AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? const Color(0xFFED5555) : AppColors.inputBorder,
                              ),
                            ),
                            child: Text(
                              cat,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Location Map Widget (interactive, OpenStreetMap)
                    Container(
                      height: 220,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: _isMapLoading
                            ? const Center(
                                child: CircularProgressIndicator(),
                              )
                            : FlutterMap(
                                mapController: _mapController,
                                options: MapOptions(
                                  initialCenter: _mapCenter ??
                                      const LatLng(40.7128, -74.0060),
                                  initialZoom: 15,
                                  interactionOptions: const InteractionOptions(
                                    flags: InteractiveFlag.all,
                                  ),
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    subdomains: const ['a', 'b', 'c'],
                                    userAgentPackageName:
                                        'com.example.reale_state',
                                    tileDisplay: const TileDisplay.fadeIn(
                                      duration: Duration(milliseconds: 150),
                                    ),
                                    keepBuffer: 3,
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: _mapCenter ??
                                            const LatLng(
                                                40.7128, -74.0060),
                                        width: 40,
                                        height: 40,
                                        child: const Icon(
                                          Icons.location_on,
                                          color: Colors.red,
                                          size: 40,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Action Buttons (Book Tour + Save)
            Consumer<AuthProvider>(
              builder: (context, authProvider, _) {
                final isOwner = authProvider.user?.isOwner ?? false;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                  child: Row(
                    children: [
                      if (!isOwner) ...[
                        Expanded(
                          flex: 3,
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () => _onBookTour(prop),
                              icon: const Icon(Icons.calendar_month_rounded, size: 20, color: Colors.white),
                              label: Text(
                                AppLocalizations.of(context).translate('book_tour'),
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: isOwner ? 1 : 2,
                        child: SizedBox(
                          height: 52,
                          child: Consumer<PropertyProvider>(
                            builder: (context, propertyProvider, _) {
                              final isSaved = propertyProvider.isSaved(prop.id);
                              return ElevatedButton(
                                onPressed: () async {
                                  final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
                                  if (uid.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Please log in to save properties.')),
                                    );
                                    return;
                                  }
                                  final nowSaved = await propertyProvider.toggleSaved(prop.id, uid);
                                  if (context.mounted) {
                                    if (nowSaved) {
                                      final loc = AppLocalizations.of(context);
                                      NotificationService().showNotification(
                                        title: loc.translate('saved_notification_title'),
                                        body: loc.translate('saved_notification_body'),
                                        payload: 'home',
                                      );
                                    }
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(nowSaved ? 'Property saved to your list.' : 'Property removed from saved list.'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isSaved ? AppColors.primaryLight : AppColors.surface,
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(color: AppColors.primary),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: Icon(
                                  isSaved ? Icons.bookmark : Icons.bookmark_border,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onBookTour(PropertyModel prop) {
    showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    ).then((selectedDate) async {
      if (selectedDate != null && mounted) {
        final loc = AppLocalizations.of(context);
        
        // 1. Notify client locally
        NotificationService().showNotification(
          title: loc.translate('tour_booked_title'),
          body: loc.translate('tour_booked_body'),
          payload: 'home',
        );

        // Capture user before async gap
        final currentAuthUser = Provider.of<AuthProvider>(context, listen: false).user;

        // 2. Notify property owner in database
        final dbService = DatabaseService();
        await dbService.sendOwnerNotification(
          ownerId: prop.ownerId,
          title: loc.translate('tour_booked_title'),
          body: 'A client has booked a tour for your property "${prop.title}" on ${selectedDate.toLocal().toString().split(' ')[0]}.',
          propertyId: prop.id,
        );

        // If current user is also logged in as owner on this device, show a notification to them
        if (currentAuthUser != null && currentAuthUser.uid == prop.ownerId) {
          NotificationService().showNotification(
            title: loc.translate('tour_booked_title'),
            body: 'New tour booking received for "${prop.title}".',
            payload: 'dashboard',
          );
        }

        AdService().showInterstitialAd();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(loc.translate('tour_booked_body')),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    });
  }

  Widget _specItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFFED5555)),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _accordionSection({
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<String> items,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: Column(
        children: [
          ListTile(
            title: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            trailing: Icon(
              isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textPrimary,
            ),
            onTap: onToggle,
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3.0),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, size: 14, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          item,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
