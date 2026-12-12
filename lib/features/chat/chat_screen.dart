import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_lost_and_found/features/chat/widgets/chat_message_bubble.dart';
import 'package:just_lost_and_found/features/chat/widgets/meetup_status_widgets.dart';
import 'package:just_lost_and_found/features/chat/widgets/schedule_meetup_sheet.dart';
import 'package:just_lost_and_found/services/chat_service.dart';
import 'package:just_lost_and_found/services/cloudinary_service.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/notifications-handler.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final Map<String, dynamic>? postData;

  const ChatScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    this.postData,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  final MeetupService _meetupService = MeetupService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, dynamic>? _attachedPost;
  Map<String, dynamic>? _latestPostInChat;
  bool _isUploadingImage = false;
  bool _isProcessingMeetupAction = false;
  File? _selectedImageFile;
  Timer? _dueCheckTimer;

  String get _chatRoomId =>
      _meetupService.getChatRoomId(_auth.currentUser!.uid, widget.receiverId);

  @override
  void initState() {
    super.initState();
    _attachedPost = widget.postData;
    _latestPostInChat = widget.postData;
    NotificationHandler.currentActiveChatId = widget.receiverId;
    _meetupService.checkAndTriggerDueNotificationsForUser(
      _auth.currentUser!.uid,
    );
    _dueCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        _meetupService.checkAndTriggerDueNotificationsForUser(
          _auth.currentUser!.uid,
        );
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _dueCheckTimer?.cancel();
    NotificationHandler.currentActiveChatId = null;
    _messageController.dispose();
    super.dispose();
  }

  Future<void> sendMessage() async {
    if (_messageController.text.trim().isEmpty && _selectedImageFile == null) {
      return;
    }

    String msgText = _messageController.text.trim();
    String? imageUrl;

    if (_selectedImageFile != null) {
      setState(() => _isUploadingImage = true);
      try {
        Cloudinary cloudinary = Cloudinary();
        imageUrl = await cloudinary.uploadToCloudinary(_selectedImageFile!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Error uploading image"),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isUploadingImage = false);
        }
        return;
      }
    }

    await _chatService.sendMessage(
      widget.receiverId,
      msgText,
      postAttachment: _attachedPost,
      imageUrl: imageUrl,
    );

    _messageController.clear();
    if (mounted) {
      setState(() {
        _attachedPost = null;
        _selectedImageFile = null;
        _isUploadingImage = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 70,
    );

    if (pickedFile != null && mounted) {
      setState(() {
        _selectedImageFile = File(pickedFile.path);
      });
    }
  }

  void _showImageOptions() {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: ThemeManager.primaryBlue,
                ),
                title: Text(
                  "add_post.take_a_photo".tr(),
                  style: TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: ThemeManager.primaryBlue,
                ),
                title: Text(
                  "add_post.choose_from_gallery".tr(),
                  style: TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openScheduleMeetupSheet() async {
    final scheduled = await ScheduleMeetupSheet.show(
      context,
      currentUserId: _auth.currentUser!.uid,
      receiverId: widget.receiverId,
      receiverName: widget.receiverName,
      linkedPost: _latestPostInChat,
      meetupService: _meetupService,
    );

    if (scheduled == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("meetup.snack_scheduled".tr()),
          backgroundColor: ThemeManager.secondary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleConfirmMeetupYes(String meetupId) async {
    setState(() => _isProcessingMeetupAction = true);
    try {
      final awarded = await _meetupService.confirmMeetupSuccess(meetupId);
      if (!mounted) return;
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: ThemeManager.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingMeetupAction = false);
    }
  }

  Future<void> _handleConfirmMeetupNo(String meetupId) async {
    setState(() => _isProcessingMeetupAction = true);
    try {
      await _meetupService.markMeetupMissed(meetupId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("meetup.snack_missed".tr()),
          backgroundColor: ThemeManager.mutedText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingMeetupAction = false);
    }
  }

  Future<void> _handleCancelMeetup(String meetupId) async {
    setState(() => _isProcessingMeetupAction = true);
    try {
      await _meetupService.cancelMeetup(meetupId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("meetup.snack_cancelled".tr()),
          backgroundColor: ThemeManager.mutedText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingMeetupAction = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: Colors.white,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.receiverName,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: TextButton.icon(
              onPressed: _openScheduleMeetupSheet,
              style: TextButton.styleFrom(
                backgroundColor: ThemeManager.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: const Icon(Icons.event_available_rounded, size: 18),
              label: Text(
                "meetup.btn_short".tr(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          ActiveMeetupBanner(
            chatRoomId: _chatRoomId,
            receiverName: widget.receiverName,
            meetupService: _meetupService,
            isProcessing: _isProcessingMeetupAction,
            onConfirmYes: _handleConfirmMeetupYes,
            onConfirmNo: _handleConfirmMeetupNo,
            onCancel: _handleCancelMeetup,
          ),
          Expanded(child: _buildMessageList()),
          if (_isUploadingImage)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4.0),
              child: LinearProgressIndicator(color: ThemeManager.primaryYellow),
            ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _chatService.getMessages(
        _auth.currentUser!.uid,
        widget.receiverId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("chat_screen.error_fetching".tr()));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: ThemeManager.primaryBlue),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "chat_screen.say_hi".tr(),
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          );
        }

        final messages = snapshot.data!.docs;
        for (final doc in messages) {
          final msgData = doc.data() as Map<String, dynamic>;
          if (msgData['postAttachment'] != null && _latestPostInChat == null) {
            _latestPostInChat = Map<String, dynamic>.from(
              msgData['postAttachment'],
            );
            break;
          }
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          bool needsRoomUpdate = false;
          for (var doc in messages) {
            final msgData = doc.data() as Map<String, dynamic>;
            if (msgData['senderId'] != _auth.currentUser!.uid &&
                msgData['isRead'] == false) {
              doc.reference.update({'isRead': true});
              needsRoomUpdate = true;
            }
          }

          if (needsRoomUpdate) {
            FirebaseFirestore.instance
                .collection('chat_rooms')
                .doc(_chatRoomId)
                .update({'isRead': true});
          }
        });

        return ListView.builder(
          reverse: true,
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final data = messages[index].data() as Map<String, dynamic>;
            if (data['type'] == 'meetup' && data['meetupId'] != null) {
              return MeetupMessageCard(
                meetupId: data['meetupId'].toString(),
                receiverName: widget.receiverName,
                meetupService: _meetupService,
                isProcessing: _isProcessingMeetupAction,
                onConfirmYes: _handleConfirmMeetupYes,
                onConfirmNo: _handleConfirmMeetupNo,
              );
            }
            return ChatMessageBubble(
              data: data,
              currentUserId: _auth.currentUser!.uid,
            );
          },
        );
      },
    );
  }

  Widget _buildMessageInput() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_selectedImageFile != null)
            Stack(
              children: [
                Container(
                  margin: const EdgeInsets.only(
                    bottom: 10,
                    left: 12,
                    right: 12,
                    top: 8,
                  ),
                  height: 120,
                  width: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: FileImage(_selectedImageFile!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                if (!_isUploadingImage)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedImageFile = null),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          SafeArea(
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  color: ThemeManager.primaryBlue,
                  onPressed: _isUploadingImage ? null : _showImageOptions,
                ),
                IconButton(
                  icon: const Icon(Icons.event_available_rounded),
                  color: ThemeManager.secondary,
                  tooltip: "meetup.schedule_title".tr(),
                  onPressed: _isUploadingImage
                      ? null
                      : _openScheduleMeetupSheet,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      fillColor: theme.cardColor,
                      hintText: "chat_screen.type_message_hint".tr(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    color: ThemeManager.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _isUploadingImage ? null : sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
