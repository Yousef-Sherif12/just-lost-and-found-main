import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/chat_screen.dart';
import 'package:just_lost_and_found/features/notifications/notification_screen.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';
import '../services/notifications-handler.dart';
import '../features/chat/chat_list_screen.dart';
import '../features/posts/explore_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/posts/add_post_screen.dart';

class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({Key? key}) : super(key: key);

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
  int _currentIndex = 0;
  final MeetupService _meetupService = MeetupService();
  Timer? _meetupCheckTimer;
  bool _isProcessingMeetup = false;

  List<Widget> get pages => [
    const ExplorePage(postStatus: 'Lost'),
    const ExplorePage(postStatus: 'Found'),
    const ChatListScreen(),
    const ProfileScreen(),
  ];

  List<String> get pageTitles => [
    "main_layout.page_titles.lost".tr(),
    "main_layout.page_titles.found".tr(),
    "main_layout.page_titles.messages".tr(),
    "main_layout.page_titles.profile".tr(),
  ];

  Widget _buildNavItem(
    IconData icon,
    String label,
    int index, {
    bool hasUnread = false,
  }) {
    final theme = Theme.of(context);
    final activeColor = theme.brightness == Brightness.dark
        ? ThemeManager.secondary
        : ThemeManager.primary;
    final inactiveColor = ThemeManager.mutedText;

    Widget iconWidget = Icon(
      icon,
      size: 28,
      color: _currentIndex == index ? activeColor : inactiveColor,
    );

    if (hasUnread) {
      iconWidget = Badge(
        backgroundColor: Colors.redAccent,
        smallSize: 10,
        offset: const Offset(2, -2),
        child: iconWidget,
      );
    }
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconWidget,

          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: _currentIndex == index
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: _currentIndex == index ? activeColor : inactiveColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    NotificationHandler.syncCurrentUser();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generatePeriodicNotifications(context);
      _checkDueMeetups();
    });
    _meetupCheckTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _checkDueMeetups();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _meetupCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkDueMeetups() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await _meetupService.checkAndTriggerDueNotificationsForUser(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    NotificationHandler.setup(context);
    context.locale;
    return Scaffold(
      backgroundColor: theme.cardColor,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        titleSpacing: 20,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ThemeManager.primaryGradient,
          ),
        ),

        title: (_currentIndex == 0 || _currentIndex == 1)
            ? Row(
                children: [
                  Image.asset("assets/images/logo.png", height: 42),
                  const SizedBox(width: 8),
                  const Text(
                    "UniFind",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ThemeManager.secondaryDark.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ThemeManager.secondary,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      _currentIndex == 0
                          ? "main_layout.nav.lost".tr()
                          : "main_layout.nav.found".tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            : Text(
                pageTitles[_currentIndex],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        centerTitle: (_currentIndex == 0 || _currentIndex == 1) ? false : true,
        actions: [
          if (_currentIndex == 0 || _currentIndex == 1) ...[
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('notifications')
                  .where(
                    'userId',
                    isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                  )
                  .snapshots(),
              builder: (context, snapshot) {
                int unreadCount = 0;
                if (snapshot.hasData) {
                  unreadCount = snapshot.data!.docs
                      .where(
                        (d) =>
                            (d.data() as Map<String, dynamic>)['isRead'] ==
                            false,
                      )
                      .length;
                }

                return IconButton(
                  icon: unreadCount > 0
                      ? Badge(
                          backgroundColor: Colors.redAccent,
                          label: Text(
                            unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                          child: const Icon(Icons.notifications_rounded),
                        )
                      : const Icon(Icons.notifications_rounded),
                  color: Colors.white,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationsScreen(),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          _buildGlobalDueMeetupBanner(),
          Expanded(child: pages[_currentIndex]),
        ],
      ),

      floatingActionButton: SizedBox(
        height: 55,
        width: 55,
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddPost()),
            );
          },
          backgroundColor: ThemeManager.secondary,
          child: const Icon(Icons.add, size: 35, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomAppBar(
          elevation: 25,
          shadowColor: Colors.black,
          //  surfaceTintColor: Colors.white,
          color: theme.navigationBarTheme.backgroundColor,
          shape: const CircularNotchedRectangle(),
          notchMargin: 10,
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                Expanded(
                  child: _buildNavItem(
                    Icons.search_rounded,
                    "main_layout.nav.lost".tr(),
                    0,
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    Icons.inventory_2_outlined,
                    "main_layout.nav.found".tr(),
                    1,
                  ),
                ),
                const SizedBox(width: 60),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chat_rooms')
                        .where(
                          'users',
                          arrayContains: FirebaseAuth.instance.currentUser?.uid,
                        )
                        .snapshots(),
                    builder: (context, snapshot) {
                      bool hasUnread = false;

                      if (snapshot.hasData) {
                        final currentUserId =
                            FirebaseAuth.instance.currentUser?.uid;
                        for (var doc in snapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          if (data['isRead'] == false &&
                              data['lastMessageSenderId'] != currentUserId) {
                            hasUnread = true;
                            break;
                          }
                        }
                      }

                      return _buildNavItem(
                        Icons.chat,
                        "main_layout.nav.messages".tr(),
                        2,
                        hasUnread: hasUnread,
                      );
                    },
                  ),
                ),

                Expanded(
                  child: _buildNavItem(
                    Icons.person,
                    "main_layout.nav.profile".tr(),
                    3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _generatePeriodicNotifications(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('posts')
          .where('userId', isEqualTo: user.uid)
          .where('isResolved', isEqualTo: false)
          .get();

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final lastNotifiedAt = (data['lastNotifiedAt'] as Timestamp?)?.toDate();

        final checkDate = lastNotifiedAt ?? createdAt;
        final difference = DateTime.now().difference(checkDate).inDays;

        if (difference >= 5) {
          String title = data['title'] ?? 'عنصر';
          String status = data['status'] ?? 'Lost';

          int totalDaysPassed = DateTime.now().difference(createdAt).inDays;

          await FirebaseFirestore.instance.collection('notifications').add({
            'userId': user.uid,
            'postId': doc.id,
            'type': status == 'Lost' ? 'lost' : 'found',
            'itemName': title,
            'daysPassed': totalDaysPassed,
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
          await FirebaseFirestore.instance
              .collection('posts')
              .doc(doc.id)
              .update({'lastNotifiedAt': FieldValue.serverTimestamp()});
        }
      }
    } catch (e) {
      debugPrint("Error generating notifications: $e");
    }
  }

  Widget _buildGlobalDueMeetupBanner() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('meetups')
          .where('participants', arrayContains: currentUserId)
          .snapshots(),
      builder: (ctx, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final now = DateTime.now();
        final dueDocs = snapshot.data!.docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          if (data['status'] != 'scheduled') return false;
          final ts = data['scheduledAt'] as Timestamp?;
          return ts != null && !now.isBefore(ts.toDate());
        }).toList();

        if (dueDocs.isEmpty) return const SizedBox.shrink();

        dueDocs.sort((a, b) {
          final tA =
              (a.data() as Map<String, dynamic>)['scheduledAt'] as Timestamp;
          final tB =
              (b.data() as Map<String, dynamic>)['scheduledAt'] as Timestamp;
          return tB.compareTo(tA);
        });

        final doc = dueDocs.first;
        final data = doc.data() as Map<String, dynamic>;
        final List participants = data['participants'] ?? [];
        final Map userNames = data['userNames'] ?? {};
        final String otherUserId = participants
            .firstWhere(
              (id) => id.toString() != currentUserId,
              orElse: () => '',
            )
            .toString();
        final String otherUserName =
            userNames[otherUserId]?.toString() ?? 'User';
        final String location = data['location'] ?? 'Building 1';
        final String helperName = data['helperName'] ?? otherUserName;

        final theme = Theme.of(context);
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThemeManager.secondary, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: ThemeManager.secondary.withOpacity(0.15),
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
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: ThemeManager.secondary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "meetup.global_due_title".tr(args: [otherUserName]),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  ),
                  if (otherUserId.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              receiverId: otherUserId,
                              receiverName: otherUserName,
                            ),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        "meetup.open_chat_btn".tr(),
                        style: const TextStyle(
                          color: ThemeManager.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                "${"locations.$location".tr()} • ${"meetup.karma_hint_person".tr(args: [helperName, '${MeetupService.karmaRewardPoints}'])}",
                style: const TextStyle(
                  fontSize: 11,
                  color: ThemeManager.mutedText,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessingMeetup
                          ? null
                          : () async {
                              setState(() => _isProcessingMeetup = true);
                              try {
                                final awarded = await _meetupService
                                    .confirmMeetupSuccess(doc.id);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        awarded
                                            ? "meetup.snack_confirmed_karma".tr(
                                                args: [
                                                  '${MeetupService.karmaRewardPoints}',
                                                ],
                                              )
                                            : "meetup.snack_already_confirmed"
                                                  .tr(),
                                      ),
                                      backgroundColor:
                                          ThemeManager.successGreen,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _isProcessingMeetup = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ThemeManager.successGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 16),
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
                      onPressed: _isProcessingMeetup
                          ? null
                          : () async {
                              setState(() => _isProcessingMeetup = true);
                              try {
                                await _meetupService.markMeetupMissed(doc.id);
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
                                if (mounted) {
                                  setState(() => _isProcessingMeetup = false);
                                }
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ThemeManager.errorRed,
                        side: const BorderSide(color: ThemeManager.errorRed),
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
            ],
          ),
        );
      },
    );
  }
}
