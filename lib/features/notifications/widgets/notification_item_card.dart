import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/chat_screen.dart';
import 'package:just_lost_and_found/features/posts/post_details.dart';
import 'package:just_lost_and_found/helpers/date_helper.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class NotificationItemCard extends StatelessWidget {
  final String notifId;
  final Map<String, dynamic> data;

  const NotificationItemCard({
    super.key,
    required this.notifId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isRead = data['isRead'] ?? false;
    final String postId = data['postId'] ?? '';
    final String type = data['type'] ?? '';
    final Timestamp? createdAt = data['createdAt'] as Timestamp?;
    final int daysPassed = data['daysPassed'] ?? 5;

    String displayMessage = data['message'] ?? '';
    if (type == 'lost') {
      displayMessage = "notifications.lost_prompt".tr(
        namedArgs: {
          'item': data['itemName'] ?? '',
          'days': daysPassed.toString(),
        },
      );
    } else if (type == 'found') {
      displayMessage = "notifications.found_prompt".tr(
        namedArgs: {
          'item': data['itemName'] ?? '',
          'days': daysPassed.toString(),
        },
      );
    } else if (type == 'karma_earned') {
      final int pts =
          (data['points'] as num?)?.toInt() ?? MeetupService.karmaRewardPoints;
      displayMessage = "notifications.karma_earned_msg".tr(args: ['$pts']);
    } else if (type == 'meetup_scheduled') {
      final String otherName = data['otherUserName'] ?? 'User';
      final String loc = data['location'] ?? 'Building 1';
      final Timestamp? schedTs = data['scheduledAt'] as Timestamp?;
      final String formattedTime = schedTs != null
          ? DateFormat('dd/MM • hh:mm a').format(schedTs.toDate())
          : '';
      displayMessage = "notifications.meetup_scheduled_msg".tr(
        args: [otherName, formattedTime, "locations.$loc".tr()],
      );
    }

    return GestureDetector(
      onTap: () async {
        if (!isRead) {
          await FirebaseFirestore.instance
              .collection('notifications')
              .doc(notifId)
              .update({'isRead': true});
        }

        if (type == 'meetup_scheduled') {
          final String otherId = data['otherUserId'] ?? '';
          final String otherName = data['otherUserName'] ?? 'User';
          if (otherId.isNotEmpty && context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ChatScreen(receiverId: otherId, receiverName: otherName),
              ),
            );
          }
          return;
        }

        if (postId.isNotEmpty && context.mounted) {
          final postDoc = await FirebaseFirestore.instance
              .collection('posts')
              .doc(postId)
              .get();
          if (postDoc.exists && context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PostDetailsScreen(
                  post: postDoc.data() as Map<String, dynamic>,
                  postId: postId,
                ),
              ),
            );
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isRead
              ? theme.brightness == Brightness.dark
                    ? theme.cardColor
                    : Colors.grey.shade200
              : theme.popupMenuTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: isRead
              ? null
              : Border.all(color: ThemeManager.primaryYellow, width: 1.5),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: isRead
                ? Colors.grey[200]
                : ThemeManager.primaryBlue.withOpacity(0.1),
            child: Icon(
              type == 'karma_earned'
                  ? Icons.workspace_premium_rounded
                  : Icons.notifications_active,
              color: isRead ? Colors.grey : ThemeManager.primaryYellow,
            ),
          ),
          title: Text(
            displayMessage,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
            ),
          ),
          subtitle: Text(
            createdAt != null
                ? DateHelper.getTimeAgo(createdAt)
                : "notifications.just_now".tr(),
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
      ),
    );
  }
}
