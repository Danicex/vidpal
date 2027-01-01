import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/services.dart';
import '../../core/validators.dart';
import 'script.dart';

/// Lets the user pick a .txt file and returns its text, or null if cancelled.
Future<String?> pickTextFile() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Text',
        extensions: ['txt'],
        mimeTypes: ['text/plain'],
        uniformTypeIdentifiers: ['public.plain-text'], // iOS needs this.
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > 200 * 1024) {
    throw ApiException('That file is too big (200 KB at most)');
  }
  final String text;
  try {
    text = utf8.decode(await file.readAsBytes());
  } on FormatException {
    throw ApiException('Save the file as UTF-8 text and try again');
  }
  if (text.trim().isEmpty) throw ApiException('That file is empty');
  return text;
}

/// Asks the AI to write scripts about [prompt].
Future<List<String>> requestScripts(String prompt) async {
  final reply = await api.post('/generate_script', {
    'prompt': prompt,
  }, timeout: const Duration(seconds: 60)); // AI replies can be slow.
  final scripts = parseGeneratedScripts(reply);
  if (scripts.isEmpty) throw ApiException('The AI returned no script');
  return scripts;
}

class ScriptTextForm extends StatefulWidget {
  const ScriptTextForm({
    super.key,
    required this.label,
    required this.button,
    required this.initial,
    required this.multiline,
  });

  final String label;
  final String button;
  final String initial;
  final bool multiline;

  @override
  State<ScriptTextForm> createState() => _ScriptTextFormState();
}

class _ScriptTextFormState extends State<ScriptTextForm> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _text.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppStyle.spacing,
        0,
        AppStyle.spacing,
        MediaQuery.viewInsetsOf(context).bottom + AppStyle.spacing,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _text,
              autofocus: true,
              minLines: widget.multiline ? 3 : 1,
              maxLines: widget.multiline ? 8 : 1,
              onFieldSubmitted: (_) => _submit(),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: widget.label),
              validator: Validators.required,
            ),
            const SizedBox(height: AppStyle.spacing),
            FilledButton(onPressed: _submit, child: Text(widget.button)),
          ],
        ),
      ),
    );
  }
}
