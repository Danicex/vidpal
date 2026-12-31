import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/services.dart';
import '../../core/validators.dart';
import '../../widgets/feedback.dart';
import '../../widgets/states.dart';
import 'script.dart';
import 'script_store.dart';

/// Video settings: add, edit, delete and AI-generate scripts.
class RecordConfigScreen extends StatefulWidget {
  const RecordConfigScreen({super.key});

  @override
  State<RecordConfigScreen> createState() => _RecordConfigScreenState();
}

class _RecordConfigScreenState extends State<RecordConfigScreen> {
  final _store = ScriptStore.instance;
  bool _generating = false;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (e) {
      debugPrint('Script change failed: $e');
      if (mounted) showToast(context, 'Could not save', error: true);
    }
  }

  Future<String?> _ask({
    required String label,
    required String button,
    String initial = '',
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TextForm(label: label, button: button, initial: initial),
  );

  Future<void> _edit([Script? script]) async {
    final text = await _ask(
      label: 'Script',
      button: 'Save',
      initial: script?.content ?? '',
    );
    if (text == null) return;
    await _run(
      () =>
          script == null ? _store.add([text]) : _store.update(script.id, text),
    );
  }

  Future<void> _delete(Script script) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete script?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) await _run(() => _store.delete(script.id));
  }

  Future<void> _generate() async {
    final prompt = await _ask(
      label: 'What is your video about?',
      button: 'Generate',
    );
    if (prompt == null || !mounted) return;
    setState(() => _generating = true);
    await _run(() async {
      final reply = await api.post('/generate_script', {
        'prompt': prompt,
      }, timeout: const Duration(seconds: 60)); // AI replies can be slow.
      final scripts = parseGeneratedScripts(reply);
      if (scripts.isEmpty) throw ApiException('The AI returned no script');
      await _store.add(scripts);
    });
    if (mounted) setState(() => _generating = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video settings'),
        bottom: _generating
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
        actions: [
          TextButton.icon(
            onPressed: _generating ? null : _generate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('AI script'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add script',
        onPressed: _edit,
        child: const Icon(Icons.add),
      ),
      body: ValueListenableBuilder(
        valueListenable: _store.scripts,
        builder: (context, scripts, _) => scripts.isEmpty
            ? const MessageView(
                icon: Icons.description_outlined,
                title: 'No scripts yet',
                message: 'Tap + to write one, or generate one with AI.',
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppStyle.spacing,
                  AppStyle.spacing,
                  AppStyle.spacing,
                  88,
                ),
                itemCount: scripts.length,
                itemBuilder: (context, i) => Card(
                  child: ListTile(
                    title: Text('Scene ${i + 1}'),
                    subtitle: Text(
                      scripts[i].content,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _edit(scripts[i]),
                    trailing: IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(scripts[i]),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _TextForm extends StatefulWidget {
  const _TextForm({
    required this.label,
    required this.button,
    required this.initial,
  });

  final String label;
  final String button;
  final String initial;

  @override
  State<_TextForm> createState() => _TextFormState();
}

class _TextFormState extends State<_TextForm> {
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
              minLines: 3,
              maxLines: 8,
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
