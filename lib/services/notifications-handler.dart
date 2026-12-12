import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/chat_screen.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

class NotificationHandler {
  static String? pendingChatId;
  static String? pendingChatName;

  static String? currentActiveChatId;

  static Future<void> initialize() async {
    OneSignal.initialize("19db0b3f-b29e-493f-8fa2-01dfa2ca1a76");
    OneSignal.Notifications.requestPermission(true);

    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      final data = event.notification.additionalData;
      final String? type = data?['type']?.toString();
      if (data != null &&
          data['senderId'] == currentActiveChatId &&
          type != 'meetup_reminder' &&
          type != 'karma_earned') {
        event.preventDefault();
      }
    });

    OneSignal.Notifications.addClickListener((event) {
      final data = event.notification.additionalData;
      if (data != null && data['senderId'] != null) {
        pendingChatId = data['senderId'];
        pendingChatName = data['senderName'];
      }
    });

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      OneSignal.login(currentUser.uid);
    }
  }

  static Future<void> syncCurrentUser() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await OneSignal.login(currentUser.uid);
        await OneSignal.Notifications.requestPermission(true);
      }
    } catch (_) {}
  }

  static void setup(BuildContext context) {
    _handleNotificationNavigation(context);

    OneSignal.Notifications.addClickListener((event) {
      final data = event.notification.additionalData;
      if (data != null && data['senderId'] != null) {
        pendingChatId = data['senderId'];
        pendingChatName = data['senderName'];
        _handleNotificationNavigation(context);
      }
    });
  }

  static void _handleNotificationNavigation(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pendingChatId != null) {
        String chatId = pendingChatId!;
        String chatName = pendingChatName ?? "User";

        pendingChatId = null;
        pendingChatName = null;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                ChatScreen(receiverId: chatId, receiverName: chatName),
          ),
        );
      }
    });
  }
}
