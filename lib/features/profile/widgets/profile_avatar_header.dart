import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ProfileAvatarHeader extends StatelessWidget {
  final double radius;
  final bool isUploading;
  final XFile? localImageFile;
  final String? networkImageUrl;
  final VoidCallback onPickImage;

  const ProfileAvatarHeader({
    super.key,
    this.radius = 85,
    required this.isUploading,
    required this.localImageFile,
    required this.networkImageUrl,
    required this.onPickImage,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ThemeManager.primaryYellow, width: 8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: Colors.grey[300],
            child: isUploading
                ? const CircularProgressIndicator(
                    color: ThemeManager.primaryBlue,
                  )
                : localImageFile != null
                ? ClipOval(
                    child: Image.file(
                      File(localImageFile!.path),
                      width: radius * 2,
                      height: radius * 2,
                      fit: BoxFit.cover,
                    ),
                  )
                : (networkImageUrl != null && networkImageUrl!.isNotEmpty)
                ? ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: networkImageUrl!,
                      width: radius * 2,
                      height: radius * 2,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          const CircularProgressIndicator(),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.person, size: 60),
                    ),
                  )
                : const Icon(Icons.person, size: 60, color: Colors.grey),
          ),
        ),
        GestureDetector(
          onTap: onPickImage,
          child: Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: ThemeManager.primaryYellow,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: const Icon(
              Icons.edit,
              color: ThemeManager.primaryBlue,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}
