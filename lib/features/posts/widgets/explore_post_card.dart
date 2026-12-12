import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/posts/post_details.dart';
import 'package:just_lost_and_found/helpers/date_helper.dart';
import 'package:just_lost_and_found/helpers/explore_options.dart';
import 'package:just_lost_and_found/helpers/post_actions_helper.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ExplorePostCard extends StatelessWidget {
  final FocusNode focusNode;
  final Map<String, dynamic> post;
  final String docId;
  final String title;
  final String status;
  final String description;
  final dynamic createdAt;
  final List<dynamic> images;
  final String? userId;
  final String category;

  const ExplorePostCard({
    super.key,
    required this.focusNode,
    required this.post,
    required this.docId,
    required this.title,
    required this.status,
    required this.description,
    required this.createdAt,
    required this.images,
    required this.userId,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final bool isArabicDesc = RegExp(r'[\u0600-\u06FF]').hasMatch(description);

    return GestureDetector(
      onTap: () {
        focusNode.unfocus();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PostDetailsScreen(post: post, postId: docId),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              images.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        images[0],
                        height: 90,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 90,
                            color: Colors.grey,
                            child: const Center(
                              child: Icon(
                                Icons.image_outlined,
                                color: Colors.grey,
                                size: 20,
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 90,
                        color: Colors.grey.shade400,
                        child: Center(
                          child: Icon(
                            categoryIcons.icons[category],
                            color: Colors.grey.shade200,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title.length > 18
                          ? "${title.substring(0, 18)}... "
                          : title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateHelper.getTimeAgo(createdAt),
                      style: const TextStyle(fontSize: 9, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Directionality(
                textDirection: isArabicDesc
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: Center(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12, height: 1.4),
                      children: [
                        TextSpan(
                          text: description.length > 28
                              ? "${description.substring(0, 28)}... "
                              : description,
                          style: TextStyle(
                            color: theme.textTheme.titleMedium!.color,
                          ),
                        ),
                        if (description.length > 28)
                          TextSpan(
                            text: "explore_page.see_more".tr(),
                            style: TextStyle(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: status == 'Lost'
                          ? ThemeManager.errorRed
                          : ThemeManager.secondaryDark,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status == 'Found'
                          ? "main_layout.filter.found".tr().toUpperCase()
                          : "main_layout.filter.lost".tr().toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  if (currentUserId == userId)
                    SizedBox(
                      height: 22,
                      child: PopupMenuButton<String>(
                        color: theme.popupMenuTheme.color,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.more_horiz, size: 24),
                        onSelected: (value) {
                          if (value == 'resolved') {
                            PostActionsHelper.markAsResolved(context, docId);
                          } else if (value == 'edit') {
                            PostActionsHelper.editPost(context, docId, post);
                          } else if (value == 'delete') {
                            PostActionsHelper.deletePost(context, docId);
                          }
                        },
                        itemBuilder: (BuildContext context) => [
                          PopupMenuItem(
                            value: 'resolved',
                            child: ListTile(
                              leading: const Icon(
                                Icons.check_circle_outline,
                                color: Colors.green,
                              ),
                              title: Text(
                                "post_actions.mark_resolved_title".tr(),
                              ),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              leading: const Icon(
                                Icons.edit,
                                color: Colors.blue,
                              ),
                              title: Text("home_page.edit".tr()),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              leading: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              title: Text("post_actions.delete_title".tr()),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
