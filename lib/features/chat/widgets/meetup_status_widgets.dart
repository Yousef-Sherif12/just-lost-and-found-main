import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ActiveMeetupBanner extends StatelessWidget {
  final String chatRoomId;
  final String receiverName;
  final MeetupService meetupService;
  final bool isProcessing;
  final void Function(String meetupId) onConfirmYes;
  final void Function(String meetupId) onConfirmNo;
  final void Function(String meetupId) onCancel;

  const ActiveMeetupBanner({
    super.key,
    required this.chatRoomId,
    required this.receiverName,
    required this.meetupService,
    required this.isProcessing,
    required this.onConfirmYes,
    required this.onConfirmNo,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: meetupService.streamChatMeetups(chatRoomId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          return data['status'] == 'scheduled';
        }).toList();

        if (docs.isEmpty) return const SizedBox.shrink();

        docs.sort((a, b) {
          final tA =
              (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          final tB =
              (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          if (tA == null && tB == null) return 0;
          if (tA == null) return 1;
          if (tB == null) return -1;
          return tB.compareTo(tA);
        });

        final doc = docs.first;
        final data = doc.data() as Map<String, dynamic>;
        final Timestamp? ts = data['scheduledAt'] as Timestamp?;
        if (ts == null) return const SizedBox.shrink();

        final DateTime scheduledAt = ts.toDate();
        final bool isDue = !DateTime.now().isBefore(scheduledAt);
        final String location = data['location'] ?? 'Building 1';
        final String helperName = data['helperName'] ?? receiverName;
        final String formatted = DateFormat('dd/MM • hh:mm a').format(
          scheduledAt,
        );

        final theme = Theme.of(context);
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDue ? ThemeManager.secondary : ThemeManager.softHighlight,
              width: isDue ? 1.8 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDue ? ThemeManager.secondary : ThemeManager.primary)
                    .withOpacity(0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color:
                          (isDue
                                  ? ThemeManager.secondary
                                  : ThemeManager.primary)
                              .withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDue
                          ? Icons.notifications_active_rounded
                          : Icons.event_available_rounded,
                      color: isDue
                          ? ThemeManager.secondary
                          : ThemeManager.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDue
                              ? "meetup.did_you_meet_question".tr()
                              : "meetup.scheduled_banner_title".tr(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "$formatted • ${"locations.$location".tr()}",
                          style: const TextStyle(
                            fontSize: 12,
                            color: ThemeManager.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isDue)
                    TextButton(
                      onPressed: isProcessing ? null : () => onCancel(doc.id),
                      child: Text(
                        "meetup.cancel_btn".tr(),
                        style: const TextStyle(
                          color: ThemeManager.errorRed,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                "meetup.karma_hint_person".tr(
                  args: [helperName, '${MeetupService.karmaRewardPoints}'],
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: ThemeManager.secondaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isDue) ...[
                const SizedBox(height: 12),
                _MeetupConfirmationButtons(
                  isProcessing: isProcessing,
                  onYes: () => onConfirmYes(doc.id),
                  onNo: () => onConfirmNo(doc.id),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class MeetupMessageCard extends StatelessWidget {
  final String meetupId;
  final String receiverName;
  final MeetupService meetupService;
  final bool isProcessing;
  final void Function(String meetupId) onConfirmYes;
  final void Function(String meetupId) onConfirmNo;

  const MeetupMessageCard({
    super.key,
    required this.meetupId,
    required this.receiverName,
    required this.meetupService,
    required this.isProcessing,
    required this.onConfirmYes,
    required this.onConfirmNo,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<DocumentSnapshot>(
      stream: meetupService.streamMeetup(meetupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final String status = data['status'] ?? 'scheduled';
        final Timestamp? ts = data['scheduledAt'] as Timestamp?;
        final DateTime scheduledAt = ts?.toDate() ?? DateTime.now();
        final bool isDue =
            status == 'scheduled' && !DateTime.now().isBefore(scheduledAt);
        final String location = data['location'] ?? 'Building 1';
        final String helperName = data['helperName'] ?? receiverName;
        final String formatted = DateFormat(
          'dd/MM/yyyy • hh:mm a',
        ).format(scheduledAt);

        Color badgeColor;
        String statusText;
        IconData statusIcon;

        switch (status) {
          case 'completed':
            badgeColor = ThemeManager.successGreen;
            statusText = "meetup.status_completed".tr(
              args: [helperName, '${MeetupService.karmaRewardPoints}'],
            );
            statusIcon = Icons.verified_rounded;
            break;
          case 'missed':
            badgeColor = ThemeManager.errorRed;
            statusText = "meetup.status_missed".tr();
            statusIcon = Icons.event_busy_rounded;
            break;
          case 'cancelled':
            badgeColor = ThemeManager.mutedText;
            statusText = "meetup.status_cancelled".tr();
            statusIcon = Icons.close_rounded;
            break;
          default:
            badgeColor = isDue ? ThemeManager.secondary : ThemeManager.primary;
            statusText = isDue
                ? "meetup.status_due".tr()
                : "meetup.status_upcoming".tr();
            statusIcon = isDue
                ? Icons.notifications_active_rounded
                : Icons.schedule_rounded;
        }

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: badgeColor.withOpacity(0.45),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: badgeColor.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(statusIcon, color: badgeColor, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "meetup.card_title".tr(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        Text(
                          formatted,
                          style: const TextStyle(
                            fontSize: 12,
                            color: ThemeManager.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: ThemeManager.secondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "locations.$location".tr(),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              if (isDue) ...[
                const SizedBox(height: 10),
                Text(
                  "meetup.did_you_meet_question".tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                const SizedBox(height: 8),
                _MeetupConfirmationButtons(
                  isProcessing: isProcessing,
                  onYes: () => onConfirmYes(meetupId),
                  onNo: () => onConfirmNo(meetupId),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MeetupConfirmationButtons extends StatelessWidget {
  final bool isProcessing;
  final VoidCallback onYes;
  final VoidCallback onNo;

  const _MeetupConfirmationButtons({
    required this.isProcessing,
    required this.onYes,
    required this.onNo,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isProcessing ? null : onYes,
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeManager.successGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: Text(
              "meetup.yes_met_btn".tr(
                args: ['${MeetupService.karmaRewardPoints}'],
              ),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isProcessing ? null : onNo,
            style: OutlinedButton.styleFrom(
              foregroundColor: ThemeManager.errorRed,
              side: const BorderSide(color: ThemeManager.errorRed),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.cancel_outlined, size: 18),
            label: Text(
              "meetup.no_not_met_btn".tr(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
