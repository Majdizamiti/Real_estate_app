import 'package:flutter_test/flutter_test.dart';
import 'package:reale_state/models/booking_model.dart';
import 'package:reale_state/services/database_service.dart';

BookingModel _booking({
  String id = '',
  String clientId = 'client_1',
  String ownerId = 'owner_1',
  BookingStatus status = BookingStatus.pending,
}) {
  return BookingModel(
    id: id,
    clientId: clientId,
    clientName: 'Test Client',
    ownerId: ownerId,
    ownerName: 'Test Owner',
    propertyId: 'prop_1',
    propertyTitle: 'Deluxe Apartment',
    propertyImageUrl: 'https://example.com/a.jpg',
    dateMs: DateTime(2026, 12, 20).millisecondsSinceEpoch,
    timeSlot: '10:00 AM',
    status: status,
    createdAt: 1700000000000,
  );
}

void main() {
  group('BookingModel', () {
    test('round-trips through toMap/fromMap', () {
      final booking = _booking(id: 'booking_1');
      final restored = BookingModel.fromMap(booking.toMap(), booking.id);

      expect(restored.clientId, 'client_1');
      expect(restored.ownerId, 'owner_1');
      expect(restored.propertyTitle, 'Deluxe Apartment');
      expect(restored.dateMs, booking.dateMs);
      expect(restored.timeSlot, '10:00 AM');
      expect(restored.status, BookingStatus.pending);
      expect(restored.isPending, isTrue);
    });

    test('unknown or missing status parses as pending', () {
      final unknown = BookingModel.fromMap(
        {'clientId': 'c', 'status': 'something-else'},
        'b1',
      );
      final missing = BookingModel.fromMap({'clientId': 'c'}, 'b2');

      expect(unknown.status, BookingStatus.pending);
      expect(missing.status, BookingStatus.pending);
    });

    test('statuses serialize to their short strings', () {
      expect(
        BookingStatus.confirmed.toShortString(),
        'confirmed',
      );
      expect(
        BookingStatusExtension.fromString('declined'),
        BookingStatus.declined,
      );
      expect(
        BookingStatusExtension.fromString('CANCELLED'),
        BookingStatus.cancelled,
      );
    });
  });

  // No Firebase app in tests: DatabaseService keeps bookings in its
  // in-memory fallback, which is exactly the demo/offline path.
  group('DatabaseService bookings (local fallback)', () {
    test('create assigns an id and lists by client and owner', () async {
      final db = DatabaseService();
      final created = await db.createBooking(
        _booking(clientId: 'client_local_a', ownerId: 'owner_local_a'),
      );

      expect(created.id, isNotEmpty);

      final forClient = await db.getBookingsForClient('client_local_a');
      expect(forClient.map((b) => b.id), contains(created.id));

      final forOwner = await db.getBookingsForOwner('owner_local_a');
      expect(forOwner.map((b) => b.id), contains(created.id));

      final forOther = await db.getBookingsForClient('client_other');
      expect(forOther.map((b) => b.id), isNot(contains(created.id)));
    });

    test('updateBookingStatus updates the stored booking', () async {
      final db = DatabaseService();
      final created = await db.createBooking(
        _booking(clientId: 'client_local_b', ownerId: 'owner_local_b'),
      );

      final updated = await db.updateBookingStatus(
        created.id,
        BookingStatus.confirmed,
      );
      expect(updated, isTrue);

      final bookings = await db.getBookingsForOwner('owner_local_b');
      final stored = bookings.firstWhere((b) => b.id == created.id);
      expect(stored.status, BookingStatus.confirmed);
      expect(stored.isConfirmed, isTrue);
    });
  });
}
