import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/user_model.dart';
import '../models/property_model.dart';
import '../models/chat_model.dart';
import '../models/booking_model.dart';

class DatabaseService {
  static final Map<String, List<ChatMessage>> _localMessages = {};
  static final List<BookingModel> _localBookings = [];
  static final Map<String, Map<String, ChatThread>> _localUserChats = {};
  static final Map<String, UserModel> _mockOwners = {
    'owner_1': UserModel(
      uid: 'owner_1',
      email: 'james.butler@propertio.com',
      username: 'James Butler',
      role: UserRole.propertyOwner,
      photoUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
    ),
    'owner_2': UserModel(
      uid: 'owner_2',
      email: 'manish.verdin@propertio.com',
      username: 'Manish Verdin',
      role: UserRole.propertyOwner,
      photoUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
    ),
    'owner_3': UserModel(
      uid: 'owner_3',
      email: 'ervin.crouse@propertio.com',
      username: 'Ervin Crouse',
      role: UserRole.propertyOwner,
      photoUrl:
          'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=200&q=80',
    ),
  };
  static const String databaseUrl = 'https://realestate-d4977-default-rtdb.firebaseio.com/';

  DatabaseReference get _dbRef {
    try {
      return FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: databaseUrl,
      ).ref();
    } catch (_) {
      return FirebaseDatabase.instance.ref();
    }
  }

  // Save User profile to Firebase Realtime Database (/users/$uid)
  Future<void> saveUserData(UserModel user) async {
    try {
      await _dbRef.child('users').child(user.uid).set(user.toMap());
    } catch (e) {
      // Memory fallback if uninitialized
    }
  }

  // Get User Profile from Firebase Realtime Database
  Future<UserModel?> getUserData(String uid) async {
    try {
      DataSnapshot snapshot = await _dbRef.child('users').child(uid).get();
      if (snapshot.exists && snapshot.value != null) {
        Map<String, dynamic> data = Map<String, dynamic>.from(snapshot.value as Map);
        return UserModel.fromMap(data, uid);
      }
    } catch (_) {}
    return null;
  }

  // Save User Preferences in Firebase Realtime Database
  Future<void> updateUserPreferences({
    required String uid,
    required double minBudget,
    required double maxBudget,
    required String preferredLocation,
  }) async {
    try {
      await _dbRef.child('users').child(uid).update({
        'minBudget': minBudget,
        'maxBudget': maxBudget,
        'preferredLocation': preferredLocation,
      });
    } catch (_) {}
  }

  // Update Username in Firebase Realtime Database
  Future<void> updateUsername({
    required String uid,
    required String username,
  }) async {
    try {
      await _dbRef.child('users').child(uid).update({
        'username': username,
      });
    } catch (_) {}
  }

  // --- Saved properties (per client) ---
  Future<Set<String>> getSavedPropertyIds(String uid) async {
    try {
      final snap = await _dbRef.child('users').child(uid).child('savedProperties').get();
      if (snap.exists && snap.value != null) {
        final value = snap.value;
        if (value is Map) {
          return value.keys.map((e) => e.toString()).toSet();
        } else if (value is List) {
          return value.where((e) => e != null).map((e) => e.toString()).toSet();
        }
      }
    } catch (_) {}
    return {};
  }

  Future<Set<String>> toggleSavedProperty({
    required String uid,
    required String propertyId,
  }) async {
    final current = await getSavedPropertyIds(uid);
    final isSaved = current.contains(propertyId);
    try {
      final ref = _dbRef.child('users').child(uid).child('savedProperties').child(propertyId);
      if (isSaved) {
        await ref.remove();
        current.remove(propertyId);
      } else {
        await ref.set(true);
        current.add(propertyId);
      }
    } catch (_) {
      // Local fallback toggle so UI still works offline.
      if (isSaved) {
        current.remove(propertyId);
      } else {
        current.add(propertyId);
      }
    }
    return current;
  }

  // Add new property listing to Firebase Realtime Database (/properties/$propId)
  Future<String> addProperty(PropertyModel property) async {
    try {
      DatabaseReference newRef = _dbRef.child('properties').push();
      String docId = newRef.key ?? 'prop_${DateTime.now().millisecondsSinceEpoch}';

      Map<String, dynamic> data = property.toMap();
      data['id'] = docId;

      await newRef.set(data);
      return docId;
    } catch (_) {
      return property.id;
    }
  }

  // Update an existing property listing in Firebase Realtime Database
  Future<bool> updateProperty(PropertyModel property) async {
    try {
      final data = property.toMap();
      data['id'] = property.id;
      await _dbRef.child('properties').child(property.id).set(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Delete a property listing from Firebase Realtime Database
  Future<bool> deleteProperty(String propertyId) async {
    try {
      await _dbRef.child('properties').child(propertyId).remove();
      return true;
    } catch (_) {
      return false;
    }
  }

  // Fetch all properties from Firebase Realtime Database with fallback mock data
  Future<List<PropertyModel>> getProperties({
    String? category,
    double? minPrice,
    double? maxPrice,
    double? maxSqft,
    String? searchQuery,
  }) async {
    List<PropertyModel> results = [];

    try {
      DataSnapshot snapshot = await _dbRef.child('properties').get();
      if (snapshot.exists && snapshot.value != null) {
        Map<dynamic, dynamic> map = snapshot.value as Map<dynamic, dynamic>;
        map.forEach((key, value) {
          if (value is Map) {
            Map<String, dynamic> propData = Map<String, dynamic>.from(value);
            results.add(PropertyModel.fromMap(propData, key.toString()));
          }
        });
      }
    } catch (_) {}

    // Combine database results with mock properties (avoiding duplicates)
    List<PropertyModel> mockProps = getMockProperties();
    for (var p in results) {
      if (!mockProps.any((m) => m.id == p.id)) {
        mockProps.insert(0, p);
      }
    }

    if (results.isNotEmpty) {
      mockProps = results;
    }

    return _applyLocalFilters(mockProps, category, searchQuery, minPrice, maxPrice, maxSqft);
  }

  List<PropertyModel> _applyLocalFilters(
    List<PropertyModel> list,
    String? category,
    String? query,
    double? minPrice,
    double? maxPrice,
    double? maxSqft,
  ) {
    return list.where((p) {
      if (category != null && category != 'All' && p.type.toLowerCase() != category.toLowerCase()) {
        return false;
      }
      if (query != null && query.isNotEmpty) {
        bool matchesTitle = p.title.toLowerCase().contains(query.toLowerCase());
        bool matchesAddress = p.address.toLowerCase().contains(query.toLowerCase());
        if (!matchesTitle && !matchesAddress) return false;
      }
      if (minPrice != null && p.price < minPrice) return false;
      if (maxPrice != null && p.price > maxPrice) return false;
      if (maxSqft != null && p.sqft > maxSqft) return false;
      return true;
    }).toList();
  }

  static List<PropertyModel> getMockProperties() {
    return [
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
        amenities: const [
          'Swimming Pool',
          '24/7 Security',
          'Gym & Fitness Center',
          'Balcony View',
          'Parking Garage',
        ],
        interiorDetails: const [
          'Hardwood Flooring',
          'Central Air Conditioning',
          'Modular Kitchen',
          'Walk-in Closet',
        ],
        constructionDetails: const [
          'Built in 2022',
          'Reinforced Concrete Structure',
          'Earthquake Resistant',
          'Premium Glass Windows',
        ],
      ),
      PropertyModel(
        id: 'prop_2',
        title: 'De Apartment',
        type: 'House',
        price: 267000.0,
        address: '2817 Street NY, New York',
        bedrooms: 4,
        bathrooms: 3,
        kitchens: 1,
        sqft: 3000.0,
        imageUrl: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=800&q=80',
        isFeatured: false,
        ownerId: 'owner_1',
        latitude: 40.7130,
        longitude: -74.0055,
        amenities: const ['Private Garden', 'Garage', 'Terrace'],
        interiorDetails: const [
          'Fireplace',
          'Central Heating',
          'Fitted Wardrobe',
        ],
        constructionDetails: const ['Built in 2018', 'Brick Structure'],
      ),
      PropertyModel(
        id: 'prop_3',
        title: 'Dup Apartment',
        type: 'Apartment',
        price: 357000.0,
        address: '2819 Street NY, New York',
        bedrooms: 3,
        bathrooms: 2,
        kitchens: 1,
        sqft: 2200.0,
        imageUrl: 'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=800&q=80',
        isFeatured: true,
        ownerId: 'owner_2',
        latitude: 40.7140,
        longitude: -74.0040,
        amenities: const ['Rooftop Terrace', 'Elevator', 'Security Concierge'],
        interiorDetails: const [
          'Marble Flooring',
          'Balcony',
          'Walk-in Closet',
        ],
        constructionDetails: const [
          'Built in 2021',
          'Reinforced Concrete Structure',
        ],
      ),
      PropertyModel(
        id: 'prop_4',
        title: 'Modern Villa',
        type: 'House',
        price: 520000.0,
        address: '104 Ocean View, Los Angeles',
        bedrooms: 5,
        bathrooms: 4,
        kitchens: 2,
        sqft: 4500.0,
        imageUrl: 'https://images.unsplash.com/photo-1613977257363-707ba9348227?auto=format&fit=crop&w=800&q=80',
        isFeatured: true,
        ownerId: 'owner_2',
        latitude: 34.0522,
        longitude: -118.2437,
        amenities: const [
          'Infinity Pool',
          'Home Cinema',
          'Smart Home System',
          '2-Car Garage',
        ],
        interiorDetails: const [
          'Floor-to-Ceiling Windows',
          'Wine Cellar',
          'Spa Bathroom',
        ],
        constructionDetails: const ['Built in 2023', 'Steel Frame Structure'],
      ),
      PropertyModel(
        id: 'prop_5',
        title: 'Executive Office Hub',
        type: 'Office',
        price: 780000.0,
        address: '450 Fifth Ave, Manhattan',
        bedrooms: 0,
        bathrooms: 4,
        kitchens: 1,
        sqft: 6000.0,
        imageUrl: 'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=800&q=80',
        isFeatured: false,
        ownerId: 'owner_3',
        latitude: 40.7527,
        longitude: -73.9822,
        amenities: const [
          'Meeting Rooms',
          '24/7 Access',
          'Fiber Internet',
          'Reception Desk',
        ],
        interiorDetails: const [
          'Open-plan Workspace',
          'Glass Partitions',
          'Kitchenette',
        ],
        constructionDetails: const [
          'Built in 2019',
          'Reinforced Concrete Structure',
        ],
      ),
      PropertyModel(
        id: 'prop_6',
        title: 'Green Hill Plot',
        type: 'Land',
        price: 150000.0,
        address: 'Plot 42 Sunset Valley, Austin',
        bedrooms: 0,
        bathrooms: 0,
        kitchens: 0,
        sqft: 10000.0,
        imageUrl: 'https://images.unsplash.com/photo-1500382017468-9049fed747ef?auto=format&fit=crop&w=800&q=80',
        isFeatured: false,
        ownerId: 'owner_3',
        latitude: 30.2672,
        longitude: -97.7431,
        // Land has no interior/construction details; those sections are
        // hidden on the details screen when the lists are empty.
        amenities: const ['Fenced Perimeter', 'Water Access', 'Road Access'],
      ),
    ];
  }

  // Fetch owner user profile from Firebase RTDB or return fallback mock owner
  Future<UserModel> getOwnerOrFallback(String ownerId) async {
    if (ownerId.isNotEmpty) {
      final fetched = await getUserData(ownerId);
      if (fetched != null) return fetched;
      if (_mockOwners.containsKey(ownerId)) {
        return _mockOwners[ownerId]!;
      }
    }
    return UserModel(
      uid: ownerId.isNotEmpty ? ownerId : 'owner_1',
      email: 'owner@propertio.com',
      username: 'Property Owner',
      role: UserRole.propertyOwner,
      photoUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
    );
  }

  String buildChatId(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Future<ChatThread> ensureChatThread({
    required UserModel currentUser,
    required UserModel otherUser,
    PropertyModel? property,
  }) async {
    final chatId = buildChatId(currentUser.uid, otherUser.uid);
    final now = DateTime.now().millisecondsSinceEpoch;

    final existingLocal = _localUserChats[currentUser.uid]?[chatId];
    if (existingLocal != null) {
      return existingLocal;
    }

    final currentThread = ChatThread(
      chatId: chatId,
      otherUserId: otherUser.uid,
      otherUserName: otherUser.username,
      otherUserEmail: otherUser.email,
      otherUserPhotoUrl: otherUser.photoUrl,
      otherUserRole: otherUser.role.toShortString(),
      lastMessage: property != null
          ? 'Inquiring about ${property.title}'
          : 'Say hello!',
      lastTimestamp: now,
      propertyId: property?.id,
      propertyTitle: property?.title,
    );

    final recipientThread = ChatThread(
      chatId: chatId,
      otherUserId: currentUser.uid,
      otherUserName: currentUser.username,
      otherUserEmail: currentUser.email,
      otherUserPhotoUrl: currentUser.photoUrl,
      otherUserRole: currentUser.role.toShortString(),
      lastMessage: property != null
          ? 'Inquiring about ${property.title}'
          : 'New conversation',
      lastTimestamp: now,
      propertyId: property?.id,
      propertyTitle: property?.title,
    );

    _localUserChats.putIfAbsent(currentUser.uid, () => {})[chatId] =
        currentThread;
    _localUserChats.putIfAbsent(otherUser.uid, () => {})[chatId] =
        recipientThread;

    try {
      final snap = await _dbRef
          .child('user_chats')
          .child(currentUser.uid)
          .child(chatId)
          .get();
      if (snap.exists && snap.value is Map) {
        final existing = ChatThread.fromMap(
          Map<String, dynamic>.from(snap.value as Map),
          chatId,
        );
        _localUserChats[currentUser.uid]![chatId] = existing;
        return existing;
      }

      await _dbRef
          .child('user_chats')
          .child(currentUser.uid)
          .child(chatId)
          .set(currentThread.toMap());
      await _dbRef
          .child('user_chats')
          .child(otherUser.uid)
          .child(chatId)
          .set(recipientThread.toMap());
    } catch (_) {}

    return currentThread;
  }

  Future<List<ChatThread>> getUserChats(String uid) async {
    final Map<String, ChatThread> merged = {};

    final local = _localUserChats[uid];
    if (local != null) {
      merged.addAll(local);
    }

    try {
      final snap = await _dbRef.child('user_chats').child(uid).get();
      if (snap.exists && snap.value is Map) {
        final map = snap.value as Map<dynamic, dynamic>;
        map.forEach((key, value) {
          if (value is Map) {
            final thread = ChatThread.fromMap(
              Map<String, dynamic>.from(value),
              key.toString(),
            );
            merged[thread.chatId] = thread;
          }
        });
      }
    } catch (_) {}

    final list = merged.values.toList()
      ..sort((a, b) => b.lastTimestamp.compareTo(a.lastTimestamp));
    return list;
  }

  Future<List<ChatMessage>> getChatMessages(String chatId) async {
    final List<ChatMessage> merged = [];
    final seenIds = <String>{};

    try {
      final snap =
          await _dbRef.child('chats').child(chatId).child('messages').get();
      if (snap.exists && snap.value is Map) {
        final map = snap.value as Map<dynamic, dynamic>;
        map.forEach((key, value) {
          if (value is Map) {
            final msg = ChatMessage.fromMap(
              Map<String, dynamic>.from(value),
              key.toString(),
            );
            seenIds.add(msg.id);
            merged.add(msg);
          }
        });
      }
    } catch (_) {}

    final local = _localMessages[chatId] ?? [];
    for (final msg in local) {
      if (!seenIds.contains(msg.id)) {
        merged.add(msg);
      }
    }

    merged.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return merged;
  }

  Stream<List<ChatMessage>> streamChatMessages(String chatId) {
    return _dbRef
        .child('chats')
        .child(chatId)
        .child('messages')
        .onValue
        .map((event) {
      final list = <ChatMessage>[];
      final seen = <String>{};
      final value = event.snapshot.value;
      if (value is Map) {
        value.forEach((key, item) {
          if (item is Map) {
            final msg = ChatMessage.fromMap(
              Map<String, dynamic>.from(item),
              key.toString(),
            );
            seen.add(msg.id);
            list.add(msg);
          }
        });
      }
      for (final msg in (_localMessages[chatId] ?? [])) {
        if (!seen.contains(msg.id)) {
          list.add(msg);
        }
      }
      list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return list;
    });
  }

  Future<ChatMessage> sendChatMessage({
    required String chatId,
    required UserModel sender,
    required UserModel recipient,
    required String text,
    String type = 'text',
    PropertyModel? property,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    String msgId = 'msg_$now';

    try {
      final newRef =
          _dbRef.child('chats').child(chatId).child('messages').push();
      msgId = newRef.key ?? msgId;
      final message = ChatMessage(
        id: msgId,
        senderId: sender.uid,
        text: text,
        timestamp: now,
        type: type,
        propertyTitle: property?.title,
      );
      _localMessages.putIfAbsent(chatId, () => []).add(message);

      await newRef.set(message.toMap());

      final senderThread = ChatThread(
        chatId: chatId,
        otherUserId: recipient.uid,
        otherUserName: recipient.username,
        otherUserEmail: recipient.email,
        otherUserPhotoUrl: recipient.photoUrl,
        otherUserRole: recipient.role.toShortString(),
        lastMessage: text,
        lastTimestamp: now,
        propertyId: property?.id,
        propertyTitle: property?.title,
      );
      final recipientThread = ChatThread(
        chatId: chatId,
        otherUserId: sender.uid,
        otherUserName: sender.username,
        otherUserEmail: sender.email,
        otherUserPhotoUrl: sender.photoUrl,
        otherUserRole: sender.role.toShortString(),
        lastMessage: text,
        lastTimestamp: now,
        propertyId: property?.id,
        propertyTitle: property?.title,
      );

      _localUserChats.putIfAbsent(sender.uid, () => {})[chatId] = senderThread;
      _localUserChats.putIfAbsent(recipient.uid, () => {})[chatId] =
          recipientThread;

      await _dbRef
          .child('user_chats')
          .child(sender.uid)
          .child(chatId)
          .set(senderThread.toMap());
      await _dbRef
          .child('user_chats')
          .child(recipient.uid)
          .child(chatId)
          .set(recipientThread.toMap());

      return message;
    } catch (_) {
      final message = ChatMessage(
        id: msgId,
        senderId: sender.uid,
        text: text,
        timestamp: now,
        type: type,
        propertyTitle: property?.title,
      );
      if (!(_localMessages[chatId]?.any((m) => m.id == msgId) ?? false)) {
        _localMessages.putIfAbsent(chatId, () => []).add(message);
      }
      return message;
    }
  }

  // Write an in-app notification record for [recipientId]; surfaced to the
  // recipient by NotificationService's RTDB listener / unread check.
  Future<void> sendBookingNotification({
    required String recipientId,
    required String title,
    required String body,
    String? propertyId,
    String? bookingId,
    String screen = 'owner_dashboard',
  }) async {
    if (recipientId.isEmpty) return;
    try {
      final notifRef = _dbRef.child('notifications').child(recipientId).push();
      await notifRef.set({
        'title': title,
        'body': body,
        if (propertyId != null) 'propertyId': propertyId,
        if (bookingId != null) 'bookingId': bookingId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'read': false,
        'screen': screen,
      });
    } catch (_) {}
  }

  // Send notification to property owner when a tour is booked
  Future<void> sendOwnerNotification({
    required String ownerId,
    required String title,
    required String body,
    required String propertyId,
  }) async {
    await sendBookingNotification(
      recipientId: ownerId,
      title: title,
      body: body,
      propertyId: propertyId,
    );
  }

  // --- Tour bookings ---
  // Mirror the chat fallback pattern: keep an in-memory copy so bookings
  // made while Firebase is unreachable/demo still appear in-session.

  Future<BookingModel> createBooking(BookingModel booking) async {
    try {
      final newRef = _dbRef.child('bookings').push();
      final docId =
          newRef.key ?? 'booking_${DateTime.now().millisecondsSinceEpoch}';
      final created = BookingModel(
        id: docId,
        clientId: booking.clientId,
        clientName: booking.clientName,
        ownerId: booking.ownerId,
        ownerName: booking.ownerName,
        propertyId: booking.propertyId,
        propertyTitle: booking.propertyTitle,
        propertyImageUrl: booking.propertyImageUrl,
        dateMs: booking.dateMs,
        timeSlot: booking.timeSlot,
        status: booking.status,
        createdAt: booking.createdAt,
      );
      _localBookings.add(created);
      await newRef.set(created.toMap());
      return created;
    } catch (_) {
      final fallback = BookingModel(
        id: booking.id.isNotEmpty
            ? booking.id
            : 'booking_${DateTime.now().microsecondsSinceEpoch}',
        clientId: booking.clientId,
        clientName: booking.clientName,
        ownerId: booking.ownerId,
        ownerName: booking.ownerName,
        propertyId: booking.propertyId,
        propertyTitle: booking.propertyTitle,
        propertyImageUrl: booking.propertyImageUrl,
        dateMs: booking.dateMs,
        timeSlot: booking.timeSlot,
        status: booking.status,
        createdAt: booking.createdAt,
      );
      if (!_localBookings.any((b) => b.id == fallback.id)) {
        _localBookings.add(fallback);
      }
      return fallback;
    }
  }

  Future<List<BookingModel>> _fetchBookingsWhere(
    bool Function(BookingModel booking) matches,
  ) async {
    final Map<String, BookingModel> merged = {};
    for (final booking in _localBookings) {
      if (matches(booking)) merged[booking.id] = booking;
    }
    try {
      final snapshot = await _dbRef.child('bookings').get();
      if (snapshot.exists && snapshot.value is Map) {
        final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
        map.forEach((key, value) {
          if (value is Map) {
            final booking = BookingModel.fromMap(
              Map<String, dynamic>.from(value),
              key.toString(),
            );
            if (matches(booking)) merged[booking.id] = booking;
          }
        });
      }
    } catch (_) {}
    final list = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<BookingModel>> getBookingsForClient(String clientId) {
    if (clientId.isEmpty) return Future.value(const []);
    return _fetchBookingsWhere((b) => b.clientId == clientId);
  }

  Future<List<BookingModel>> getBookingsForOwner(String ownerId) {
    if (ownerId.isEmpty) return Future.value(const []);
    return _fetchBookingsWhere((b) => b.ownerId == ownerId);
  }

  Future<bool> updateBookingStatus(
    String bookingId,
    BookingStatus status,
  ) async {
    final index = _localBookings.indexWhere((b) => b.id == bookingId);
    if (index != -1) {
      _localBookings[index] = _localBookings[index].copyWith(status: status);
    }
    try {
      await _dbRef
          .child('bookings')
          .child(bookingId)
          .update({'status': status.toShortString()});
      return true;
    } catch (_) {
      return index != -1;
    }
  }

  Future<void> saveUserFcmToken(String uid, String token) async {
    try {
      await _dbRef.child('users').child(uid).update({'fcmToken': token});
    } catch (_) {}
  }
}
