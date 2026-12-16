import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';

enum BookingsView { client, owner }

/// Splits bookings into Upcoming (today or later, still actionable:
/// pending/confirmed) and History (past, declined, or cancelled).
/// Upcoming is soonest-first; History is most-recent-first.
({List<BookingModel> upcoming, List<BookingModel> history}) partitionBookings(
  List<BookingModel> bookings,
  DateTime now,
) {
  final startOfToday = DateTime(now.year, now.month, now.day);
  bool isUpcoming(BookingModel b) =>
      !DateTime.fromMillisecondsSinceEpoch(b.dateMs).isBefore(startOfToday) &&
      !b.isDeclined &&
      !b.isCancelled;

  final upcoming = bookings.where(isUpcoming).toList()
    ..sort((a, b) {
      final byDate = a.dateMs.compareTo(b.dateMs);
      return byDate != 0 ? byDate : a.timeSlot.compareTo(b.timeSlot);
    });
  final history = bookings.where((b) => !isUpcoming(b)).toList()
    ..sort((a, b) => b.dateMs.compareTo(a.dateMs));
  return (upcoming: upcoming, history: history);
}

/// Tour bookings list. [BookingsView.client] shows the signed-in user's own
/// tour requests ("My Tours"); [BookingsView.owner] shows requests received
/// for the signed-in owner's properties ("Tour Requests").
class BookingsScreen extends StatefulWidget {
  final BookingsView view;

  const BookingsScreen({super.key, required this.view});
  const BookingsScreen.myTours({super.key}) : view = BookingsView.client;
  const BookingsScreen.tourRequests({super.key}) : view = BookingsView.owner;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  late Future<List<BookingModel>> _bookingsFuture;

  bool get _isOwnerView => widget.view == BookingsView.owner;

  @override
  void initState() {
    super.initState();
    _bookingsFuture = _loadBookings();
  }

  Future<List<BookingModel>> _loadBookings() {
    final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (uid.isEmpty) return Future.value(const []);
    final db = DatabaseService();
    return _isOwnerView ? db.getBookingsForOwner(uid) : db.getBookingsForClient(uid);
  }

  Future<void> _refresh() async {
    setState(() => _bookingsFuture = _loadBookings());
    await _bookingsFuture;
  }

  String get _title => _isOwnerView ? 'Tour Requests' : 'My Tours';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: < Title
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.maybePop(context),
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _title,
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: FutureBuilder<List<BookingModel>>(
                  future: _bookingsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: AppColors.primary),
                      );
                    }
                    final bookings = snapshot.data ?? const <BookingModel>[];
                    if (bookings.isEmpty) {
                      return _buildEmptyState();
                    }
                    final sections = partitionBookings(bookings, DateTime.now());
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      color: AppColors.primary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          if (sections.upcoming.isNotEmpty) ...[
                            _sectionHeader('Upcoming'),
                            ...sections.upcoming.map(_bookingCard),
                          ],
                          if (sections.history.isNotEmpty) ...[
                            _sectionHeader('History'),
                            ...sections.history.map(_bookingCard),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isOwnerView
                  ? Icons.inbox_rounded
                  : Icons.event_available_outlined,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isOwnerView ? 'No Tour Requests' : 'No Tours Yet',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _isOwnerView
                ? 'When clients request a tour of your properties,\nit will appear here.'
                : 'When you book a tour for a property,\nit will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingCard(BookingModel booking) {
    final imageUrl = booking.propertyImageUrl;
    final dateLabel = formatDate(
      context,
      DateTime.fromMillisecondsSinceEpoch(booking.dateMs),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: (imageUrl != null && imageUrl.isNotEmpty)
                ? Image.network(
                    imageUrl,
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _imagePlaceholder(),
                  )
                : _imagePlaceholder(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        booking.propertyTitle.isNotEmpty
                            ? booking.propertyTitle
                            : 'Property tour',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(booking),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isOwnerView
                      ? 'Client: ${booking.clientName}'
                      : 'Owner: ${booking.ownerName}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 13,
                      color: AppColors.accentOrange,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$dateLabel at ${booking.timeSlot}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                ..._actionsFor(booking),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 90,
      height: 90,
      color: Colors.grey.shade300,
      child: const Icon(Icons.apartment, size: 30, color: Colors.grey),
    );
  }

  Widget _statusChip(BookingModel booking) {
    final (label, foreground, background) = switch (booking.status) {
      BookingStatus.pending => (
          'Pending',
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
        ),
      BookingStatus.confirmed => (
          'Confirmed',
          const Color(0xFF16A34A),
          const Color(0xFFDCFCE7),
        ),
      BookingStatus.declined => (
          'Declined',
          const Color(0xFFDC2626),
          const Color(0xFFFEE2E2),
        ),
      BookingStatus.cancelled => (
          'Cancelled',
          const Color(0xFF64748B),
          const Color(0xFFE2E8F0),
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }

  List<Widget> _actionsFor(BookingModel booking) {
    if (booking.isDeclined || booking.isCancelled) return const [];

    final buttons = <Widget>[];
    if (_isOwnerView && booking.isPending) {
      buttons.add(
        ElevatedButton(
          onPressed: () => _changeStatus(booking, BookingStatus.confirmed),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            'Confirm',
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      );
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        OutlinedButton(
          onPressed: () => _changeStatus(booking, BookingStatus.declined),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Decline',
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    if (booking.isPending || booking.isConfirmed) {
      buttons.add(
        TextButton(
          onPressed: () => _changeStatus(booking, BookingStatus.cancelled),
          style: TextButton.styleFrom(
            foregroundColor: Colors.redAccent,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          ),
          child: Text(
            _isOwnerView ? 'Cancel tour' : 'Cancel request',
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    if (buttons.isEmpty) return const [];
    return [
      const SizedBox(height: 10),
      Wrap(alignment: WrapAlignment.start, children: buttons),
    ];
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Keep',
              style: GoogleFonts.poppins(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              confirmLabel,
              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _changeStatus(BookingModel booking, BookingStatus status) async {
    final dateLabel = formatDate(
      context,
      DateTime.fromMillisecondsSinceEpoch(booking.dateMs),
    );

    if (status == BookingStatus.declined || status == BookingStatus.cancelled) {
      final confirmed = await _confirmAction(
        title: status == BookingStatus.declined
            ? 'Decline tour request?'
            : 'Cancel tour?',
        message:
            'This will cancel the tour of "${booking.propertyTitle}" on $dateLabel at ${booking.timeSlot}. The other party will be notified.',
        confirmLabel: status == BookingStatus.declined ? 'Decline' : 'Cancel tour',
      );
      if (!confirmed || !mounted) return;
    }

    final db = DatabaseService();
    final success = await db.updateBookingStatus(booking.id, status);
    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update this tour. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Notify the other party.
    final String title;
    final String body;
    final String recipientId;
    final String screen;
    if (_isOwnerView) {
      recipientId = booking.clientId;
      screen = 'my_tours';
      title = switch (status) {
        BookingStatus.confirmed => 'Tour confirmed',
        BookingStatus.declined => 'Tour declined',
        _ => 'Tour cancelled',
      };
      body =
          'The owner ${status == BookingStatus.confirmed ? 'confirmed' : status == BookingStatus.declined ? 'declined' : 'cancelled'} your tour of "${booking.propertyTitle}" on $dateLabel at ${booking.timeSlot}.';
    } else {
      recipientId = booking.ownerId;
      screen = 'tour_requests';
      title = 'Tour cancelled';
      body =
          '${booking.clientName} cancelled the tour of "${booking.propertyTitle}" on $dateLabel at ${booking.timeSlot}.';
    }
    await db.sendBookingNotification(
      recipientId: recipientId,
      title: title,
      body: body,
      propertyId: booking.propertyId,
      bookingId: booking.id,
      screen: screen,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tour ${status.toShortString()}.'),
        backgroundColor: Colors.green,
      ),
    );
    setState(() => _bookingsFuture = _loadBookings());
  }
}
