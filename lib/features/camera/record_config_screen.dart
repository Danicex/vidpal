import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/services.dart';
import '../../core/validators.dart';
import '../../widgets/feedback.dart';
import '../../widgets/states.dart';
import 'script.dart';
import 'script_store.dart';

/// Video settings: create videos and write the scripts that belong to each.
class RecordConfigScreen extends StatefulWidget {
  const RecordConfigScreen({super.key});

  @override
  State<RecordConfigScreen> createState() => _RecordConfigScreenState();
}

class _RecordConfigScreenState extends State<RecordConfigScreen> {
  final _store = ScriptStore.instance;
  String? _generatingFor; // id of the video the AI is writing for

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
    bool multiline = true,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TextForm(
      label: label,
      button: button,
      initial: initial,
      multiline: multiline,
    ),
  );

  /// The + button: a new video, or a script for the current one.
  Future<void> _add() async {
    final video = _store.selected;
    if (video == null) return _editVideo();
    final action = await showModalBottomSheet<Future<void> Function()>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, action) in [
              (Icons.video_call_outlined, 'New video', _editVideo),
              (
                Icons.note_add_outlined,
                'Add script to "${video.title}"',
                () => _editScript(video),
              ),
              (
                Icons.auto_awesome,
                'AI script for "${video.title}"',
                () => _generate(video),
              ),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                enabled: label == 'New video' || _generatingFor == null,
                onTap: () => Navigator.pop(context, action),
              ),
          ],
        ),
      ),
    );
    await action?.call();
  }

  Future<void> _editVideo([Video? video]) async {
    final title = await _ask(
      label: 'Video title',
      button: video == null ? 'Create video' : 'Save',
      initial: video?.title ?? '',
      multiline: false,
    );
    if (title == null) return;
    await _run(
      () => video == null
          ? _store.addVideo(title)
          : _store.renameVideo(video.id, title),
    );
  }

  Future<void> _deleteVideo(Video video) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${video.title}"?',
      message: 'Its scripts are deleted too. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) await _run(() => _store.deleteVideo(video.id));
  }

  Future<void> _editScript(Video video, [Script? script]) async {
    final text = await _ask(
      label: 'Script',
      button: 'Save',
      initial: script?.content ?? '',
    );
    if (text == null) return;
    await _run(
      () => script == null
          ? _store.addScripts(video.id, [text])
          : _store.updateScript(script.id, text),
    );
  }

  Future<void> _deleteScript(Script script) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete script?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) await _run(() => _store.deleteScript(script.id));
  }

  Future<void> _generate(Video video) async {
    final prompt = await _ask(
      label: 'What is this video about?',
      button: 'Generate',
      initial: video.title,
    );
    if (prompt == null || !mounted) return;
    setState(() => _generatingFor = video.id);
    await _run(() async {
      final reply = await api.post('/generate_script', {
        'prompt': prompt,
      }, timeout: const Duration(seconds: 60)); // AI replies can be slow.
      final scripts = parseGeneratedScripts(reply);
      if (scripts.isEmpty) throw ApiException('The AI returned no script');
      await _store.addScripts(video.id, scripts);
    });
    if (mounted) setState(() => _generatingFor = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My videos')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add video or script',
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _store.videos.isEmpty
            ? const MessageView(
                icon: Icons.video_library_outlined,
                title: 'No videos yet',
                message: 'Tap + to create one, then add its scripts.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppStyle.spacing,
                  AppStyle.spacing,
                  AppStyle.spacing,
                  88,
                ),
                // Newest first.
                children: [
                  for (final video in _store.videos.reversed) _videoCard(video),
                ],
              ),
      ),
    );
  }

  Widget _videoCard(Video video) {
    final selected = video.id == _store.selected?.id;
    final count = video.scripts.length;
    final generating = _generatingFor == video.id;
    return Card(
      key: ValueKey(video.id),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(video.id),
        initiallyExpanded: selected,
        shape: const Border(),
        leading: IconButton(
          tooltip: selected ? 'Showing on camera' : 'Show on camera',
          isSelected: selected,
          icon: const Icon(Icons.radio_button_unchecked),
          selectedIcon: const Icon(Icons.radio_button_checked),
          onPressed: () => _run(() => _store.select(video.id)),
        ),
        title: Text(video.title),
        subtitle: Text(
          '$count ${count == 1 ? 'scene' : 'scenes'}'
          '${selected ? ' · on camera' : ''}',
        ),
        children: [
          if (generating) const LinearProgressIndicator(),
          for (final (i, script) in video.scripts.indexed)
            ListTile(
              title: Text('Scene ${i + 1}'),
              subtitle: Text(
                script.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => _editScript(video, script),
              trailing: IconButton(
                tooltip: 'Delete script',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _deleteScript(script),
              ),
            ),
          OverflowBar(
            alignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => _editScript(video),
                icon: const Icon(Icons.add),
                label: const Text('Script'),
              ),
              TextButton.icon(
                onPressed: _generatingFor == null
                    ? () => _generate(video)
                    : null,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('AI'),
              ),
              TextButton(
                onPressed: () => _editVideo(video),
                child: const Text('Rename'),
              ),
              TextButton(
                onPressed: generating ? null : () => _deleteVideo(video),
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TextForm extends StatefulWidget {
  const _TextForm({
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
