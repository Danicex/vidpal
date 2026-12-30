import 'dart:io';

import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_style.dart';
import '../../core/clerk_action.dart';
import '../../widgets/animations.dart';
import '../../widgets/feedback.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _changePhoto(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null || !context.mounted) return;
      final ok = await runClerk(
        context,
        (auth) => auth.updateUserImage(File(picked.path)),
      );
      if (ok && context.mounted) showToast(context, 'Photo updated');
    } catch (_) {
      if (context.mounted) {
        showToast(
          context,
          'Could not open the photo. Check permissions.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ClerkAuth.of(context).user;
    final theme = Theme.of(context);
    if (user == null) return const SizedBox.shrink();

    final url = user.imageUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppStyle.spacing),
        children: [
          FadeSlideIn(
            child: Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    foregroundImage: url != null && url.isNotEmpty
                        ? NetworkImage(url)
                        : null,
                    child: const Icon(Icons.person, size: 56),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IconButton.filled(
                      tooltip: 'Change photo',
                      icon: const Icon(Icons.camera_alt, size: 20),
                      onPressed: () => _changePhoto(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppStyle.spacing),
          FadeSlideIn(
            index: 1,
            child: Column(
              children: [
                Text(
                  user.hasName ? user.name : 'No name yet',
                  style: theme.textTheme.headlineSmall,
                ),
                if (user.email != null) Text(user.email!),
              ],
            ),
          ),
          const SizedBox(height: AppStyle.spacing * 2),
          FadeSlideIn(
            index: 2,
            child: FilledButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Edit profile'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const EditProfileScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
