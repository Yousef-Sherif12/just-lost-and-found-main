import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/chat_screen.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ChatRoomTile extends StatelessWidget {
  final String chatRoomId;
  final Map<String, dynamic> chatData;
  final String currentUserId;
  final String otherUserId;
  final Map<String, dynamic> otherUserData;

  const ChatRoomTile({
    super.key,
    required this.chatRoomId,
    required this.chatData,
    required this.currentUserId,
    required this.otherUserId,
    required this.otherUserData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String otherUserName =
        otherUserData['name'] ?? "chat_list.default_user".tr();
    final String otherUserImage = otherUserData['profileImage'] ?? "";
    final String lastSenderId = chatData['lastMessageSenderId'] ?? "";
    final bool isRead = chatData['isRead'] ?? true;
    final bool hasUnreadMessages = (lastSenderId != currentUserId) && !isRead;

    final String timeString = _formatTimestamp(
      chatData['timestamp'] as Timestamp?,
    );

    String prefix = "";
    if (lastSenderId == currentUserId) {
      prefix = "chat_list.you_prefix".tr();
    } else if (lastSenderId.isNotEmpty) {
      final firstName = otherUserName.split(" ")[0];
      prefix = "$firstName: ";
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: hasUnreadMessages
            ? theme.popupMenuTheme.color
            : theme.brightness == Brightness.dark
            ? theme.cardColor
            : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.grey.shade200,
          backgroundImage: otherUserImage.isNotEmpty
              ? CachedNetworkImageProvider(otherUserImage)
              : null,
          child: otherUserImage.isEmpty
              ? const Icon(Icons.person, color: Colors.grey, size: 28)
              : null,
        ),
        title: Text(
          otherUserName,
          style: TextStyle(
            fontWeight: hasUnreadMessages ? FontWeight.w900 : FontWeight.bold,
            color: theme.primaryColor,
            fontSize: 16,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            "$prefix${chatData['lastMessage'] ?? ''}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: hasUnreadMessages
                  ? theme.textTheme.titleMedium!.color
                  : Colors.grey.shade600,
              fontWeight: hasUnreadMessages
                  ? FontWeight.bold
                  : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (timeString.isNotEmpty)
              Text(
                timeString,
                style: TextStyle(
                  color: hasUnreadMessages
                      ? theme.primaryColor
                      : Colors.grey.shade500,
                  fontSize: 11,
                  fontWeight: hasUnreadMessages
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            if (hasUnreadMessages) ...[
              const SizedBox(height: 6),
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: ThemeManager.primaryBlue,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
        onTap: () {
          if (hasUnreadMessages) {
            FirebaseFirestore.instance
                .collection('chat_rooms')
                .doc(chatRoomId)
                .update({'isRead': true});
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                receiverId: otherUserId,
                receiverName: otherUserName,
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return "";
    DateTime msgDate = timestamp.toDate();
    DateTime now = DateTime.now();

    int hour = msgDate.hour > 12
        ? msgDate.hour - 12
        : (msgDate.hour == 0 ? 12 : msgDate.hour);
    String amPm = msgDate.hour >= 12 ? "PM" : "AM";
    String minute = msgDate.minute.toString().padLeft(2, '0');
    String timeOnly = "$hour:$minute $amPm";

    DateTime justMsgDate = DateTime(msgDate.year, msgDate.month, msgDate.day);
    DateTime justNow = DateTime(now.year, now.month, now.day);
    int differenceInDays = justNow.difference(justMsgDate).inDays;

    if (differenceInDays == 0) return timeOnly;
    if (differenceInDays == 1) return "chat_list.yesterday".tr();
    return "${msgDate.day}/${msgDate.month}/${msgDate.year}";
  }
}
