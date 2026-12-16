import 'package:flutter_test/flutter_test.dart';
import 'package:reale_state/models/booking_model.dart';
import 'package:reale_state/screens/bookings/bookings_screen.dart';

BookingModel _booking(
  String id,
  DateTime date,
  BookingStatus status, {
  String timeSlot = '10:00 AM',
  int createdAt = 0,
}) {
  return BookingModel(
    id: id,
    clientId: 'client_1',
    ownerId: 'owner_1',
    propertyId: 'prop_1',
    dateMs: DateTime(date.year, date.month, date.day).millisecondsSinceEpoch,
    timeSlot: timeSlot,
    status: status,
    createdAt: createdAt,
  );
}

void main() {
  group('partitionBookings', () {
    final now = DateTime(2026, 12, 16, 9, 0);

    test('future pending/confirmed are upcoming, soonest first', () {
      final bookings = [
        _booking('b_later', DateTime(2026, 12, 20), BookingStatus.pending),
        _booking('b_soon', DateTime(2026, 12, 17), BookingStatus.confirmed),
        _booking('b_today', DateTime(2026, 12, 16), BookingStatus.pending),
      ];

      final result = partitionBookings(bookings, now);

      expect(
        result.upcoming.map((b) => b.id),
        ['b_today', 'b_soon', 'b_later'],
      );
      expect(result.history, isEmpty);
    });

    test('past, declined, and cancelled go to history, newest first', () {
      final bookings = [
        _booking('b_past', DateTime(2026, 12, 10), BookingStatus.confirmed),
        _booking('b_future_declined', DateTime(2026, 12, 25), BookingStatus.declined),
        _booking('b_future_cancelled', DateTime(2026, 12, 22), BookingStatus.cancelled),
        _booking('b_upcoming', DateTime(2026, 12, 18), BookingStatus.pending),
      ];

      final result = partitionBookings(bookings, now);

      expect(result.upcoming.map((b) => b.id), ['b_upcoming']);
      expect(
        result.history.map((b) => b.id),
        ['b_future_declined', 'b_future_cancelled', 'b_past'],
      );
    });

    test('same-day upcoming bookings order by time slot', () {
      final bookings = [
        _booking(
          'b_pm',
          DateTime(2026, 12, 17),
          BookingStatus.pending,
          timeSlot: '05:30 PM',
        ),
        _booking(
          'b_am',
          DateTime(2026, 12, 17),
          BookingStatus.pending,
          timeSlot: '10:00 AM',
        ),
      ];

      final result = partitionBookings(bookings, now);

      expect(result.upcoming.map((b) => b.id), ['b_am', 'b_pm']);
    });
  });
}
