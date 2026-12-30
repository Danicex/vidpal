import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/clerk_action.dart';
import '../../core/validators.dart';
import '../../widgets/feedback.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _user = ClerkAuth.of(context, listen: false).user;
  late final _first = TextEditingController(text: _user?.firstName ?? '');
  late final _last = TextEditingController(text: _user?.lastName ?? '');

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runClerk(
      context,
      (auth) => auth.updateUser(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
      ),
    );
    if (!ok || !mounted) return;
    showToast(context, 'Profile saved');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final validator = Validators.all([
      Validators.required,
      Validators.maxLength(50),
    ]);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppStyle.spacing),
          children: [
            TextFormField(
              controller: _first,
              decoration: const InputDecoration(labelText: 'First name'),
              textCapitalization: TextCapitalization.words,
              validator: validator,
            ),
            const SizedBox(height: AppStyle.spacing),
            TextFormField(
              controller: _last,
              decoration: const InputDecoration(labelText: 'Last name'),
              textCapitalization: TextCapitalization.words,
              validator: validator,
            ),
            const SizedBox(height: AppStyle.spacing),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
