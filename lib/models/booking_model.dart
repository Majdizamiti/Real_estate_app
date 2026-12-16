enum BookingStatus { pending, confirmed, declined, cancelled }

extension BookingStatusExtension on BookingStatus {
  String toShortString() {
    switch (this) {
      case BookingStatus.pending:
        return 'pending';
      case BookingStatus.confirmed:
        return 'confirmed';
      case BookingStatus.declined:
        return 'declined';
      case BookingStatus.cancelled:
        return 'cancelled';
    }
  }

  static BookingStatus fromString(String? statusStr) {
    switch (statusStr?.toLowerCase()) {
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'declined':
        return BookingStatus.declined;
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'pending':
      default:
        return BookingStatus.pending;
    }
  }
}

/// A property tour request created by a client and acted on by the owner.
/// Stored under `bookings/<id>` in the Realtime Database.
class BookingModel {
  final String id;
  final String clientId;
  final String clientName;
  final String ownerId;
  final String ownerName;
  final String propertyId;
  final String propertyTitle;
  final String? propertyImageUrl;

  /// Epoch milliseconds of the visit day (time of day is [timeSlot]).
  final int dateMs;
  final String timeSlot;
  final BookingStatus status;
  final int createdAt;

  BookingModel({
    required this.id,
    required this.clientId,
    this.clientName = '',
    required this.ownerId,
    this.ownerName = '',
    required this.propertyId,
    this.propertyTitle = '',
    this.propertyImageUrl,
    required this.dateMs,
    required this.timeSlot,
    this.status = BookingStatus.pending,
    required this.createdAt,
  });

  bool get isPending => status == BookingStatus.pending;
  bool get isConfirmed => status == BookingStatus.confirmed;
  bool get isDeclined => status == BookingStatus.declined;
  bool get isCancelled => status == BookingStatus.cancelled;

  BookingModel copyWith({BookingStatus? status}) {
    return BookingModel(
      id: id,
      clientId: clientId,
      clientName: clientName,
      ownerId: ownerId,
      ownerName: ownerName,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      propertyImageUrl: propertyImageUrl,
      dateMs: dateMs,
      timeSlot: timeSlot,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clientId': clientId,
      'clientName': clientName,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      if (propertyImageUrl != null && propertyImageUrl!.isNotEmpty)
        'propertyImageUrl': propertyImageUrl,
      'dateMs': dateMs,
      'timeSlot': timeSlot,
      'status': status.toShortString(),
      'createdAt': createdAt,
    };
  }

  factory BookingModel.fromMap(Map<String, dynamic> map, String docId) {
    return BookingModel(
      id: docId,
      clientId: map['clientId']?.toString() ?? '',
      clientName: map['clientName']?.toString() ?? '',
      ownerId: map['ownerId']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? '',
      propertyId: map['propertyId']?.toString() ?? '',
      propertyTitle: map['propertyTitle']?.toString() ?? '',
      propertyImageUrl: map['propertyImageUrl']?.toString(),
      dateMs: (map['dateMs'] as num?)?.toInt() ?? 0,
      timeSlot: map['timeSlot']?.toString() ?? '',
      status: BookingStatusExtension.fromString(
        map['status']?.toString(),
      ),
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}
