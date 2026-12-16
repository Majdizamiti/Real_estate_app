import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/booking_model.dart';
import '../../../models/property_model.dart';
import '../../../models/user_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/chat_provider.dart';
import '../../../services/database_service.dart';
import '../../../services/notification_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/formatters.dart';

/// Time slots offered for tour bookings (shared by every entry point).
const List<String> bookingTimeSlots = [
  '10:00 AM',
  '12:30 PM',
  '03:00 PM',
  '05:30 PM',
];

/// Shows the unified tour-booking sheet for [property]/[owner] and returns
/// the created booking, or null if cancelled/declined validation.
///
/// On confirm this: persists a pending `BookingModel`, posts a `schedule`
/// message into the client↔owner chat thread, writes a notification record
/// for the owner, and shows a local confirmation to the client. It does
/// not show an interstitial ad — booking is a conversion moment.
Future<BookingModel?> showBookTourSheet(
  BuildContext context, {
  required PropertyModel property,
  required UserModel owner,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final currentUser =
      Provider.of<AuthProvider>(context, listen: false).user;
  if (currentUser == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Please log in to book a tour.')),
    );
    return null;
  }
  if (currentUser.uid == property.ownerId || currentUser.uid == owner.uid) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('You cannot book a tour for your own property.'),
      ),
    );
    return null;
  }
  final chatProvider = Provider.of<ChatProvider>(context, listen: false);
  final db = DatabaseService();

  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  String selectedTime = bookingTimeSlots.first;
  bool submitting = false;

  return showModalBottomSheet<BookingModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.inputBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Schedule Property Visit',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick a day and time to visit with ${owner.username}.',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: submitting
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 60)),
                          );
                          if (picked != null) {
                            setSheetState(() => selectedDate = picked);
                          }
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          formatDate(context, selectedDate),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: bookingTimeSlots.map((slot) {
                    final active = selectedTime == slot;
                    return ChoiceChip(
                      label: Text(
                        slot,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: active ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      selected: active,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.inputBackground,
                      onSelected: submitting
                          ? null
                          : (_) => setSheetState(() => selectedTime = slot),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            setSheetState(() => submitting = true);
                            final dateLabel =
                                formatDate(sheetContext, selectedDate);

                            final created = await db.createBooking(
                              BookingModel(
                                id: '',
                                clientId: currentUser.uid,
                                clientName: currentUser.username,
                                ownerId: owner.uid,
                                ownerName: owner.username,
                                propertyId: property.id,
                                propertyTitle: property.title,
                                propertyImageUrl: property.imageUrl,
                                dateMs: DateTime(
                                  selectedDate.year,
                                  selectedDate.month,
                                  selectedDate.day,
                                ).millisecondsSinceEpoch,
                                timeSlot: selectedTime,
                                createdAt:
                                    DateTime.now().millisecondsSinceEpoch,
                              ),
                            );

                            // Best effort: record the request in chat too.
                            try {
                              final thread = await chatProvider.openChat(
                                currentUser: currentUser,
                                otherUser: owner,
                                property: property,
                              );
                              await chatProvider.sendMessage(
                                chatId: thread.chatId,
                                sender: currentUser,
                                recipient: owner,
                                text:
                                    'Visit requested for "${property.title}" on $dateLabel at $selectedTime',
                                type: 'schedule',
                                property: property,
                              );
                            } catch (_) {}

                            await db.sendBookingNotification(
                              recipientId: owner.uid,
                              title: 'New tour requested',
                              body:
                                  '${currentUser.username} requested a tour of "${property.title}" on $dateLabel at $selectedTime.',
                              propertyId: property.id,
                              bookingId: created.id,
                            );

                            NotificationService().showNotification(
                              title: 'Tour requested',
                              body:
                                  'Your tour request for "${property.title}" was sent to the owner.',
                              payload: 'home',
                            );

                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext, created);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Confirm & Send Request',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
