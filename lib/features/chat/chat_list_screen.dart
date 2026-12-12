import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/chat/widgets/chat_room_tile.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chat_rooms')
            .where('users', arrayContains: currentUserId)
            .snapshots(),
        builder: (context, streamSnapshot) {
          if (streamSnapshot.hasError) {
            return Center(child: Text("chat_list.error_fetching".tr()));
          }
          if (streamSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: ThemeManager.primaryBlue),
            );
          }

          if (!streamSnapshot.hasData || streamSnapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "chat_list.no_messages".tr(),
                    style: const TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                ],
              ),
            );
          }

          final chats = streamSnapshot.data!.docs.toList();
          chats.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;

            final Timestamp? timeA = aData['timestamp'] as Timestamp?;
            final Timestamp? timeB = bData['timestamp'] as Timestamp?;

            if (timeA == null && timeB == null) return 0;
            if (timeA == null) return 1;
            if (timeB == null) return -1;

            return timeB.compareTo(timeA);
          });

          List<Future<DocumentSnapshot>> userFutures = [];
          for (var chatDoc in chats) {
            final chatData = chatDoc.data() as Map<String, dynamic>;
            final List users = chatData['users'] ?? [];
            final String otherUserId = users.firstWhere(
              (id) => id != currentUserId,
              orElse: () => "",
            );

            if (otherUserId.isNotEmpty) {
              userFutures.add(
                FirebaseFirestore.instance
                    .collection('users')
                    .doc(otherUserId)
                    .get(),
              );
            }
          }

          return FutureBuilder<List<DocumentSnapshot>>(
            future: Future.wait(userFutures),
            builder: (context, futureSnapshot) {
              if (futureSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: ThemeManager.primaryBlue,
                  ),
                );
              }

              if (!futureSnapshot.hasData) return const SizedBox.shrink();

              final usersData = {
                for (var doc in futureSnapshot.data!)
                  doc.id: doc.data() as Map<String, dynamic>?,
              };

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final chatDoc = chats[index];
                  final chatData = chatDoc.data() as Map<String, dynamic>;
                  final List users = chatData['users'] ?? [];

                  final String otherUserId = users.firstWhere(
                    (id) => id != currentUserId,
                    orElse: () => "",
                  );

                  if (otherUserId.trim().isEmpty) {
                    return const SizedBox.shrink();
                  }

                  final userData = usersData[otherUserId];
                  if (userData == null) return const SizedBox.shrink();

                  return ChatRoomTile(
                    chatRoomId: chatDoc.id,
                    chatData: chatData,
                    currentUserId: currentUserId,
                    otherUserId: otherUserId,
                    otherUserData: userData,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
