import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/clerk_action.dart';
import '../../core/services.dart';
import '../../core/theme.dart';
import '../../widgets/feedback.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again.',
      confirmLabel: 'Sign out',
    );
    if (!ok || !context.mounted) return;
    await runClerk(context, (auth) => auth.signOut());
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final auth = ClerkAuth.of(context, listen: false);
    // Check first, so we never wipe data and then fail to delete the account.
    if (!auth.env.user.actions.deleteSelf ||
        auth.user?.deleteSelfEnabled == false) {
      showToast(
        context,
        'Account deletion is turned off for this app',
        error: true,
      );
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Delete account?',
      message: 'Your account and data will be permanently removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await api.delete('/me'); // 1. your server removes the user's data
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.message, error: true);
      return;
    }
    if (!context.mounted) return;
    // 2. Clerk removes the account
    await runClerk(context, (auth) => auth.deleteUser());
    if (context.mounted && auth.user != null) {
      showToast(
        context,
        'Data removed, but the account remains. Try again.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppStyle.spacing),
        children: [
          const Text('Theme'),
          const SizedBox(height: 8),
          ValueListenableBuilder(
            valueListenable: themeMode,
            builder: (context, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {mode},
              onSelectionChanged: (s) => saveThemeMode(s.first),
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => _signOut(context),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: error),
            title: Text('Delete account', style: TextStyle(color: error)),
            onTap: () => _deleteAccount(context),
          ),
        ],
      ),
    );
  }
}
