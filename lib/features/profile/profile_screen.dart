import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_lost_and_found/features/posts/my_posts_screen.dart';
import 'package:just_lost_and_found/features/profile/widgets/karma_points_card.dart';
import 'package:just_lost_and_found/features/profile/widgets/profile_avatar_header.dart';
import 'package:just_lost_and_found/features/profile/widgets/profile_settings_box.dart';
import 'package:just_lost_and_found/helpers/theme_provider.dart';
import 'package:just_lost_and_found/services/cloudinary_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? user = FirebaseAuth.instance.currentUser;
  final ImagePicker _picker = ImagePicker();
  XFile? _imageFile;
  bool isUploading = false;
  String? _firestoreProfileImageUrl =
      FirebaseAuth.instance.currentUser?.photoURL;

  @override
  void initState() {
    super.initState();
    _refreshUser();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    if (user != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .get();
        if (doc.exists && mounted) {
          setState(() {
            _firestoreProfileImageUrl =
                (doc.data() as Map<String, dynamic>)['profileImage'];
          });
        }
      } catch (e) {
        debugPrint("Error fetching user data: $e");
      }
    }
  }

  Future<void> _refreshUser() async {
    await user?.reload();
    if (mounted) {
      setState(() {
        user = FirebaseAuth.instance.currentUser;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? selectedImage = await _picker.pickImage(
        source: ImageSource.gallery,
      );
      if (selectedImage != null) {
        setState(() {
          _imageFile = selectedImage;
        });
        await uploadToCloudinary();
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> uploadToCloudinary() async {
    if (_imageFile == null) return;
    setState(() {
      isUploading = true;
    });
    try {
      Cloudinary cloudinary = Cloudinary();
      String? imageUrl = await cloudinary.uploadToCloudinary(
        File(_imageFile!.path),
      );
      if (imageUrl != null && user != null) {
        await user!.updatePhotoURL(imageUrl);
        await user!.reload();
        await _refreshUser();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .update({'profileImage': imageUrl});
        if (mounted) {
          setState(() {
            _firestoreProfileImageUrl = imageUrl;
          });
        }
      }
    } catch (e) {
      debugPrint("Upload error: $e");
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final String userName =
        user?.displayName ?? "profile_screen.student_name".tr();
    final String userEmail = user?.email ?? "email@nmu.edu.eg";

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      children: [
                        Container(
                          height: 180,
                          width: double.infinity,
                          color: theme.brightness == Brightness.dark
                              ? ThemeManager.darkCard
                              : ThemeManager.primaryBlue,
                          alignment: Alignment.topCenter,
                          padding: const EdgeInsets.only(top: 50),
                        ),
                        Expanded(
                          child: Container(
                            color: theme.scaffoldBackgroundColor,
                            width: double.infinity,
                            child: Column(
                              children: [
                                const SizedBox(height: 95),
                                Text(
                                  userName,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: theme.primaryColor,
                                  ),
                                ),
                                Text(userEmail),
                                const SizedBox(height: 18),
                                KarmaPointsCard(userId: user?.uid),
                                const SizedBox(height: 22),
                                _buildSectionHeader(
                                  "profile_screen.my_posts".tr(),
                                ),
                                _buildMenuItem(
                                  context,
                                  Icons.post_add,
                                  "profile_screen.view_all".tr(),
                                  () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const MyPostsScreen(),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 20),
                                _buildSectionHeader(
                                  "profile_screen.settings".tr(),
                                ),
                                ProfileSettingsBox(themeProvider: themeProvider),
                                const Spacer(),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      top: 180 - 100,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: ProfileAvatarHeader(
                          radius: 85,
                          isUploading: isUploading,
                          localImageFile: _imageFile,
                          networkImageUrl: _firestoreProfileImageUrl,
                          onPickImage: _pickImage,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 30, bottom: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          style: TextStyle(
            color: theme.primaryColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(30),
        ),
        child: ListTile(
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          leading: Icon(icon),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            color: ThemeManager.primaryYellow,
            size: 18,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
