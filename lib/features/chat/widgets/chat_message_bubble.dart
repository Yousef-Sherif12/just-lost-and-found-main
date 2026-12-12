import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/posts/post_details.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ChatMessageBubble extends StatelessWidget {
  final Map<String, dynamic> data;
  final String currentUserId;

  const ChatMessageBubble({
    super.key,
    required this.data,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMe = data['senderId'] == currentUserId;
    final Map<String, dynamic>? attachedProduct = data['postAttachment'];
    final bool isRead = data['isRead'] ?? false;
    final String? imageUrl = data['imageUrl'];
    final String msgText = data['message'] ?? '';
    final String timeString = _formatTimestamp(
      data['timestamp'] as Timestamp?,
    );

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        padding: const EdgeInsets.only(left: 12, right: 12, top: 10, bottom: 8),
        decoration: BoxDecoration(
          color: isMe ? ThemeManager.primaryBlue : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (attachedProduct != null)
              _buildPostAttachment(context, attachedProduct, isMe),
            if (imageUrl != null && imageUrl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: 220,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 220,
                      height: 220,
                      color: Colors.grey[300],
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.error),
                  ),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                if (msgText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: 12.0,
                      bottom: 2.0,
                    ),
                    child: Text(
                      msgText,
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeString,
                      style: TextStyle(
                        color: isMe ? Colors.white70 : Colors.black54,
                        fontSize: 11,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.done_all,
                        size: 15,
                        color: isRead
                            ? ThemeManager.primaryYellow
                            : Colors.white70,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostAttachment(
    BuildContext context,
    Map<String, dynamic> attachedProduct,
    bool isMe,
  ) {
    return StreamBuilder<DocumentSnapshot>(
      stream: attachedProduct['postId'] != null
          ? FirebaseFirestore.instance
                .collection('posts')
                .doc(attachedProduct['postId'])
                .snapshots()
          : null,
      builder: (context, snapshot) {
        bool isDeleted = false;
        bool isResolved = false;
        Map<String, dynamic> livePostData = attachedProduct;

        if (snapshot.connectionState == ConnectionState.active) {
          if (!snapshot.hasData || !snapshot.data!.exists) {
            isDeleted = true;
          } else {
            livePostData = snapshot.data!.data() as Map<String, dynamic>;
            isResolved = livePostData['isResolved'] ?? false;
          }
        }

        return GestureDetector(
          onTap: () {
            if (isDeleted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("chat_screen.snack_post_deleted".tr()),
                  backgroundColor: ThemeManager.errorRed,
                ),
              );
              return;
            }
            if (isResolved) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("chat_screen.snack_post_resolved".tr()),
                  backgroundColor: ThemeManager.successGreen,
                ),
              );
              return;
            }
            if (attachedProduct['postId'] != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PostDetailsScreen(
                    post: livePostData,
                    postId: attachedProduct['postId'],
                  ),
                ),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDeleted
                  ? Colors.grey.shade500
                  : (isMe ? Colors.white.withOpacity(0.9) : Colors.white),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: isDeleted
                      ? Container(
                          width: 45,
                          height: 45,
                          color: Colors.grey.shade400,
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        )
                      : (livePostData['images'] != null &&
                                (livePostData['images'] as List).isNotEmpty
                            ? Image.network(
                                livePostData['images'][0],
                                width: 45,
                                height: 45,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 45,
                                height: 45,
                                color: Colors.grey[300],
                                child: const Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 24,
                                  color: Colors.grey,
                                ),
                              )),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDeleted
                          ? "chat_screen.post_deleted_title".tr()
                          : (livePostData['title'] ??
                                'chat_screen.default_item_title'.tr()),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDeleted
                            ? Colors.grey.shade600
                            : ThemeManager.primaryBlue,
                        fontSize: 13,
                        decoration: isDeleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (!isDeleted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isResolved
                              ? Colors.blueGrey.withOpacity(0.2)
                              : (livePostData['status'] == 'Found'
                                    ? Colors.green.withOpacity(0.2)
                                    : Colors.red.withOpacity(0.2)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isResolved
                              ? "chat_screen.resolved_status".tr()
                              : (livePostData['status'] ?? ''),
                          style: TextStyle(
                            color: isResolved
                                ? Colors.blueGrey[800]
                                : (livePostData['status'] == 'Found'
                                      ? Colors.green[800]
                                      : Colors.red[800]),
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
    if (differenceInDays == 1) {
      return "chat_screen.yesterday_time".tr(args: [timeOnly]);
    }
    return "${msgDate.day}/${msgDate.month}/${msgDate.year}, $timeOnly";
  }
}
