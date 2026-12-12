import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/chat_screen.dart';
import 'package:just_lost_and_found/helpers/date_helper.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class MeetupDueNotificationCard extends StatefulWidget {
  final String notifId;
  final Map<String, dynamic> data;
  final MeetupService meetupService;

  const MeetupDueNotificationCard({
    super.key,
    required this.notifId,
    required this.data,
    required this.meetupService,
  });

  @override
  State<MeetupDueNotificationCard> createState() =>
      _MeetupDueNotificationCardState();
}

class _MeetupDueNotificationCardState extends State<MeetupDueNotificationCard> {
  bool _isActionLoading = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.data;
    final bool isRead = data['isRead'] ?? false;
    final Timestamp? createdAt = data['createdAt'] as Timestamp?;
    final String meetupId = data['meetupId'] ?? '';
    final String otherUserId = data['otherUserId'] ?? '';
    final String otherUserName = data['otherUserName'] ?? 'User';
    final String location = data['location'] ?? 'Building 1';
    final String helperName = data['helperName'] ?? otherUserName;

    return StreamBuilder<DocumentSnapshot>(
      stream: meetupId.isNotEmpty
          ? widget.meetupService.streamMeetup(meetupId)
          : null,
      builder: (ctx, meetupSnap) {
        String meetupStatus = 'scheduled';
        if (meetupSnap.hasData && meetupSnap.data!.exists) {
          meetupStatus =
              (meetupSnap.data!.data() as Map<String, dynamic>)['status'] ??
              'scheduled';
        }
        final bool isPendingAction = meetupStatus == 'scheduled';

        return GestureDetector(
          onTap: () async {
            if (!isRead) {
              await FirebaseFirestore.instance
                  .collection('notifications')
                  .doc(widget.notifId)
                  .update({'isRead': true});
            }
            if (otherUserId.isNotEmpty && context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    receiverId: otherUserId,
                    receiverName: otherUserName,
                  ),
                ),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPendingAction
                    ? ThemeManager.secondary
                    : Colors.grey.shade300,
                width: isPendingAction ? 1.6 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: ThemeManager.secondary.withOpacity(0.14),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: ThemeManager.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "notifications.meetup_due_msg".tr(
                              args: [otherUserName, "locations.$location".tr()],
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            createdAt != null
                                ? DateHelper.getTimeAgo(createdAt)
                                : "notifications.just_now".tr(),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isPendingAction) ...[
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isActionLoading
                              ? null
                              : () => _handleConfirmYes(meetupId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ThemeManager.successGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 16,
                          ),
                          label: Text(
                            "meetup.yes_met_btn".tr(
                              args: ['${MeetupService.karmaRewardPoints}'],
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isActionLoading
                              ? null
                              : () => _handleConfirmNo(meetupId),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ThemeManager.errorRed,
                            side: const BorderSide(
                              color: ThemeManager.errorRed,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: Text(
                            "meetup.no_not_met_btn".tr(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    meetupStatus == 'completed'
                        ? "meetup.status_completed".tr(
                            args: [
                              helperName,
                              '${MeetupService.karmaRewardPoints}',
                            ],
                          )
                        : "meetup.status_missed".tr(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: meetupStatus == 'completed'
                          ? ThemeManager.successGreen
                          : ThemeManager.errorRed,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleConfirmYes(String meetupId) async {
    setState(() => _isActionLoading = true);
    try {
      final awarded = await widget.meetupService.confirmMeetupSuccess(meetupId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              awarded
                  ? "meetup.snack_confirmed_karma".tr(
                      args: ['${MeetupService.karmaRewardPoints}'],
                    )
                  : "meetup.snack_already_confirmed".tr(),
            ),
            backgroundColor: ThemeManager.successGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleConfirmNo(String meetupId) async {
    setState(() => _isActionLoading = true);
    try {
      await widget.meetupService.markMeetupMissed(meetupId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("meetup.snack_missed".tr()),
            backgroundColor: ThemeManager.mutedText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }
}
