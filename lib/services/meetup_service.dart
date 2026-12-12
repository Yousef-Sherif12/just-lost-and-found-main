import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_lost_and_found/services/app_secrets.dart';

class MeetupService {
  static const int karmaRewardPoints = 5;
  static const String _oneSignalAppId = '19db0b3f-b29e-493f-8fa2-01dfa2ca1a76';
  static const String _oneSignalRestKey = AppSecrets.oneSignalRestKey;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String getChatRoomId(String userId1, String userId2) {
    final ids = [userId1, userId2]..sort();
    return ids.join('_');
  }

  /// Resolves who should receive the Karma points (the helper returning the item)
  /// based on the attached post if available.
  static String? inferHelperId({
    required String currentUserId,
    required String otherUserId,
    Map<String, dynamic>? postData,
  }) {
    if (postData == null) return null;
    final String? postOwnerId = postData['userId'] as String?;
    final String? status = postData['status'] as String?;
    if (postOwnerId == null || status == null) return null;

    if (status == 'Found') {
      // The person who posted "Found" is returning the item.
      return postOwnerId;
    } else if (status == 'Lost') {
      // The person contacting the "Lost" post owner is returning the item.
      return postOwnerId == currentUserId ? otherUserId : currentUserId;
    }
    return null;
  }

  /// Schedules a meetup between [currentUserId] and [otherUserId], posts a meetup
  /// card into the chat room, and schedules OneSignal push notifications for both
  /// participants at [scheduledAt].
  Future<String> scheduleMeetup({
    required String otherUserId,
    required String otherUserName,
    required DateTime scheduledAt,
    required String location,
    required String helperId,
    String? postId,
    String? postTitle,
  }) async {
    final currentUser = _auth.currentUser!;
    final String currentUserId = currentUser.uid;
    final String chatRoomId = getChatRoomId(currentUserId, otherUserId);

    // Fetch current user name from Firestore for accuracy
    String currentUserName = currentUser.displayName ?? 'User';
    try {
      final userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null && (data['name'] as String?)?.isNotEmpty == true) {
          currentUserName = data['name'];
        }
      }
    } catch (_) {}

    final String helperName =
        helperId == currentUserId ? currentUserName : otherUserName;
    final String receiverId =
        helperId == currentUserId ? otherUserId : currentUserId;

    // Schedule OneSignal notifications for the exact meetup time (for both users)
    final List<String> scheduledNotificationIds = [];
    final formattedTime = DateFormat('dd/MM HH:mm').format(scheduledAt);

    final idForCurrent = await _sendOneSignalNotification(
      targetUserId: currentUserId,
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      titleEn: 'UniFind Meetup Time!',
      titleAr: 'حان موعد اللقاء في UniFind!',
      bodyEn:
          'Did you meet $otherUserName ($location)? Confirm to complete handover & +$karmaRewardPoints Karma.',
      bodyAr:
          'هل قابلت $otherUserName ($location)؟ أكد الآن لإتمام التسليم واحتساب $karmaRewardPoints نقاط كارما.',
      sendAfterUtc: scheduledAt.toUtc(),
      extraData: {
        'type': 'meetup_reminder',
        'senderId': otherUserId,
        'senderName': otherUserName,
      },
    );
    if (idForCurrent != null) scheduledNotificationIds.add(idForCurrent);

    final idForOther = await _sendOneSignalNotification(
      targetUserId: otherUserId,
      otherUserId: currentUserId,
      otherUserName: currentUserName,
      titleEn: 'UniFind Meetup Time!',
      titleAr: 'حان موعد اللقاء في UniFind!',
      bodyEn:
          'Did you meet $currentUserName ($location)? Confirm to complete handover & +$karmaRewardPoints Karma.',
      bodyAr:
          'هل قابلت $currentUserName ($location)؟ أكد الآن لإتمام التسليم واحتساب $karmaRewardPoints نقاط كارما.',
      sendAfterUtc: scheduledAt.toUtc(),
      extraData: {
        'type': 'meetup_reminder',
        'senderId': currentUserId,
        'senderName': currentUserName,
      },
    );
    if (idForOther != null) scheduledNotificationIds.add(idForOther);

    final meetupRef = _firestore.collection('meetups').doc();
    await meetupRef.set({
      'chatRoomId': chatRoomId,
      'postId': postId,
      'postTitle': postTitle,
      'participants': [currentUserId, otherUserId],
      'userNames': {
        currentUserId: currentUserName,
        otherUserId: otherUserName,
      },
      'createdBy': currentUserId,
      'helperId': helperId,
      'helperName': helperName,
      'receiverId': receiverId,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'location': location,
      'status': 'scheduled',
      'pointsAwarded': false,
      'pointsAmount': karmaRewardPoints,
      'notifiedAtTime': false,
      'oneSignalIds': scheduledNotificationIds,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Insert meetup message card into the chat stream
    await _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .add({
      'senderId': currentUserId,
      'receiverId': otherUserId,
      'type': 'meetup',
      'meetupId': meetupRef.id,
      'message': '📅 $formattedTime',
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
    });

    await _firestore.collection('chat_rooms').doc(chatRoomId).set({
      'users': [currentUserId, otherUserId],
      'lastMessage': '📅 Meetup: $formattedTime',
      'timestamp': FieldValue.serverTimestamp(),
      'lastMessageSenderId': currentUserId,
      'isRead': false,
      'activeMeetupId': meetupRef.id,
    }, SetOptions(merge: true));

    // Create immediate in-app notification for the other user
    try {
      await _firestore.collection('notifications').add({
        'userId': otherUserId,
        'type': 'meetup_scheduled',
        'meetupId': meetupRef.id,
        'postId': postId ?? '',
        'otherUserId': currentUserId,
        'otherUserName': currentUserName,
        'location': location,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving meetup_scheduled notification: $e');
    }

    // Notify the other user immediately that a meetup was scheduled
    await _sendOneSignalNotification(
      targetUserId: otherUserId,
      otherUserId: currentUserId,
      otherUserName: currentUserName,
      titleEn: currentUserName,
      titleAr: currentUserName,
      bodyEn: 'Scheduled a meetup on $formattedTime ($location)',
      bodyAr: 'حدد موعد لقاء في $formattedTime ($location)',
      extraData: {
        'type': 'meetup_scheduled',
        'meetupId': meetupRef.id,
        'senderId': currentUserId,
        'senderName': currentUserName,
      },
    );

    return meetupRef.id;
  }

  /// Checks all scheduled meetups for [userId] that have reached their
  /// scheduled time and generates in-app notifications for BOTH participants once.
  Future<void> checkAndTriggerDueNotificationsForUser(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('meetups')
          .where('participants', arrayContains: userId)
          .get();

      final now = DateTime.now();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        if (data['status'] != 'scheduled') continue;
        final bool notifiedAtTime = data['notifiedAtTime'] ?? false;
        final Timestamp? scheduledTs = data['scheduledAt'] as Timestamp?;
        if (notifiedAtTime || scheduledTs == null) continue;

        final scheduledAt = scheduledTs.toDate();
        if (now.isBefore(scheduledAt)) continue;

        await _firestore.runTransaction((transaction) async {
          final freshSnap = await transaction.get(doc.reference);
          if (!freshSnap.exists) return;
          final fresh = freshSnap.data() as Map<String, dynamic>;
          if ((fresh['notifiedAtTime'] ?? false) == true ||
              fresh['status'] != 'scheduled') {
            return;
          }

          transaction.update(doc.reference, {'notifiedAtTime': true});

          final List participants = fresh['participants'] ?? [];
          final Map userNames = fresh['userNames'] ?? {};
          final String location = fresh['location'] ?? '';
          final String helperId = fresh['helperId'] ?? '';
          final String helperName = fresh['helperName'] ?? '';
          final String? postId = fresh['postId'];

          if (participants.length == 2) {
            final String u1 = participants[0].toString();
            final String u2 = participants[1].toString();
            final String u1Name = userNames[u1]?.toString() ?? 'User';
            final String u2Name = userNames[u2]?.toString() ?? 'User';

            final notif1Ref = _firestore.collection('notifications').doc();
            transaction.set(notif1Ref, {
              'userId': u1,
              'type': 'meetup_due',
              'meetupId': doc.id,
              'postId': postId ?? '',
              'otherUserId': u2,
              'otherUserName': u2Name,
              'helperId': helperId,
              'helperName': helperName,
              'location': location,
              'scheduledAt': scheduledTs,
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            });

            final notif2Ref = _firestore.collection('notifications').doc();
            transaction.set(notif2Ref, {
              'userId': u2,
              'type': 'meetup_due',
              'meetupId': doc.id,
              'postId': postId ?? '',
              'otherUserId': u1,
              'otherUserName': u1Name,
              'helperId': helperId,
              'helperName': helperName,
              'location': location,
              'scheduledAt': scheduledTs,
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        });
      }
    } catch (e) {
      debugPrint('Error checking due meetups: $e');
    }
  }

  /// Atomically confirms the meetup succeeded, marks it completed, and awards
  /// +5 Karma points to the helper (once only).
  Future<bool> confirmMeetupSuccess(String meetupId) async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return false;

    String? helperId;
    String? helperName;
    String? postId;
    String? chatRoomId;
    List<dynamic> participants = [];

    final bool awarded = await _firestore.runTransaction((transaction) async {
      final meetupRef = _firestore.collection('meetups').doc(meetupId);
      final meetupSnap = await transaction.get(meetupRef);
      if (!meetupSnap.exists) return false;

      final data = meetupSnap.data()!;
      if (data['status'] == 'completed' || data['pointsAwarded'] == true) {
        return false;
      }

      helperId = data['helperId'] as String?;
      helperName = data['helperName'] as String?;
      postId = data['postId'] as String?;
      chatRoomId = data['chatRoomId'] as String?;
      participants = List<dynamic>.from(data['participants'] ?? []);

      transaction.update(meetupRef, {
        'status': 'completed',
        'pointsAwarded': true,
        'confirmedBy': currentUserId,
        'confirmedAt': FieldValue.serverTimestamp(),
      });

      if (helperId != null && helperId!.isNotEmpty) {
        final helperRef = _firestore.collection('users').doc(helperId);
        transaction.set(
          helperRef,
          {'karmaPoints': FieldValue.increment(karmaRewardPoints)},
          SetOptions(merge: true),
        );
      }

      return true;
    });

    if (!awarded) return false;

    // Best-effort follow-up updates outside the transaction
    try {
      if (postId != null && postId!.isNotEmpty) {
        await _firestore
            .collection('posts')
            .doc(postId)
            .update({'isResolved': true});
      }
    } catch (e) {
      debugPrint('Could not auto-resolve linked post: $e');
    }

    try {
      // Mark meetup_due notifications as read for this meetup
      final notifSnap = await _firestore
          .collection('notifications')
          .where('meetupId', isEqualTo: meetupId)
          .get();
      for (final d in notifSnap.docs) {
        await d.reference.update({'isRead': true});
      }

      if (helperId != null && helperId!.isNotEmpty) {
        await _firestore.collection('notifications').add({
          'userId': helperId,
          'type': 'karma_earned',
          'meetupId': meetupId,
          'postId': postId ?? '',
          'points': karmaRewardPoints,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final otherId = participants.firstWhere(
          (p) => p.toString() != helperId,
          orElse: () => '',
        );

        await _sendOneSignalNotification(
          targetUserId: helperId!,
          otherUserId: otherId.toString(),
          otherUserName: helperName ?? 'UniFind',
          titleEn: '+$karmaRewardPoints Karma Points Earned!',
          titleAr: 'حصلت على +$karmaRewardPoints نقاط كارما!',
          bodyEn:
              'Thank you for helping return a lost item! +$karmaRewardPoints Karma points added to your profile.',
          bodyAr:
              'شكراً لمساعدتك في إرجاع الغرض! تمت إضافة $karmaRewardPoints نقاط كارما إلى حسابك.',
          extraData: {
            'type': 'karma_earned',
            'meetupId': meetupId,
          },
        );
      }

      if (chatRoomId != null) {
        await _firestore.collection('chat_rooms').doc(chatRoomId).set({
          'lastMessage':
              '✅ Meetup completed (+$karmaRewardPoints Karma)',
          'timestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Follow-up meetup completion error: $e');
    }

    return true;
  }

  /// Marks a due meetup as not met (missed). No Karma points are awarded.
  Future<void> markMeetupMissed(String meetupId) async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    await _firestore.collection('meetups').doc(meetupId).update({
      'status': 'missed',
      'pointsAwarded': false,
      'confirmedBy': currentUserId,
      'confirmedAt': FieldValue.serverTimestamp(),
    });

    try {
      final notifSnap = await _firestore
          .collection('notifications')
          .where('meetupId', isEqualTo: meetupId)
          .get();
      for (final d in notifSnap.docs) {
        await d.reference.update({'isRead': true});
      }
    } catch (_) {}
  }

  /// Cancels an upcoming scheduled meetup and attempts to cancel any scheduled
  /// OneSignal notifications.
  Future<void> cancelMeetup(String meetupId) async {
    final doc = await _firestore.collection('meetups').doc(meetupId).get();
    if (!doc.exists) return;

    final data = doc.data()!;
    final List oneSignalIds = data['oneSignalIds'] ?? [];

    await doc.reference.update({
      'status': 'cancelled',
      'cancelledBy': _auth.currentUser?.uid,
      'cancelledAt': FieldValue.serverTimestamp(),
    });

    for (final id in oneSignalIds) {
      try {
        await http.delete(
          Uri.parse(
            'https://onesignal.com/api/v1/notifications/$id?app_id=$_oneSignalAppId',
          ),
          headers: {'Authorization': 'Basic $_oneSignalRestKey'},
        );
      } catch (_) {}
    }
  }

  Stream<QuerySnapshot> streamChatMeetups(String chatRoomId) {
    return _firestore
        .collection('meetups')
        .where('chatRoomId', isEqualTo: chatRoomId)
        .snapshots();
  }

  Stream<DocumentSnapshot> streamMeetup(String meetupId) {
    return _firestore.collection('meetups').doc(meetupId).snapshots();
  }

  Future<String?> _sendOneSignalNotification({
    required String targetUserId,
    required String otherUserId,
    required String otherUserName,
    required String titleEn,
    required String titleAr,
    required String bodyEn,
    required String bodyAr,
    DateTime? sendAfterUtc,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      final Map<String, dynamic> payload = {
        'app_id': _oneSignalAppId,
        'target_channel': 'push',
        'include_aliases': {
          'external_id': [targetUserId],
        },
        'headings': {'en': titleEn, 'ar': titleAr},
        'contents': {'en': bodyEn, 'ar': bodyAr},
        'data': {
          'senderId': otherUserId,
          'senderName': otherUserName,
          ...?extraData,
        },
      };

      if (sendAfterUtc != null &&
          sendAfterUtc.isAfter(DateTime.now().toUtc())) {
        payload['send_after'] =
            '${sendAfterUtc.toIso8601String().split('.').first}Z';
      }

      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Basic $_oneSignalRestKey',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['id'] != null) {
          return decoded['id'].toString();
        }
      } else {
        debugPrint('OneSignal error: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('Error sending OneSignal meetup notification: $e');
    }
    return null;
  }
}
