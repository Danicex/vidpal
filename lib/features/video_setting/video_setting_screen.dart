import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/services.dart';
import '../../core/theme.dart';
import '../../widgets/feedback.dart';
import '../../widgets/glass_surface.dart';
import '../camera/record_config_screen.dart';
import '../camera/script.dart';
import '../camera/script_actions.dart';
import '../camera/script_store.dart';
import 'video_assets.dart';
import 'video_setting.dart';

// Colors derived from the style file.
final _accent = Color.lerp(AppStyle.primary, Colors.white, 0.4)!;
final _line = Colors.white.withValues(alpha: 0.14);
final _fill = Colors.white.withValues(alpha: 0.05);
final _muted = Colors.white.withValues(alpha: 0.6);

/// Scripts, audio and video options for the selected video.
class VideoSettingScreen extends StatelessWidget {
  const VideoSettingScreen({super.key});

  @override
  Widget build(BuildContext context) => Theme(
    data: buildTheme(Brightness.dark), // The design is dark only.
    child: const _SettingView(),
  );
}

class _SettingView extends StatefulWidget {
  const _SettingView();

  @override
  State<_SettingView> createState() => _SettingViewState();
}

class _SettingViewState extends State<_SettingView> {
  final _store = ScriptStore.instance;
  final _setting = VideoSetting()
    ..filter = Pick.url(colorFilters.first.name, colorFilters.first.url);
  bool _generating = false;
  bool _sending = false;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (e) {
      debugPrint('Video setting failed: $e');
      if (mounted) showToast(context, 'Something went wrong', error: true);
    }
  }

  // ---------- Scripts ----------

  Future<String?> _ask(
    String label,
    String button, {
    String initial = '',
    bool multiline = true,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ScriptTextForm(
      label: label,
      button: button,
      initial: initial,
      multiline: multiline,
    ),
  );

  /// The selected video's id. Asks for a title first if there is no video.
  Future<String?> _videoId() async {
    final video = _store.selected;
    if (video != null) return video.id;
    final title = await _ask('Video title', 'Create video', multiline: false);
    if (title == null) return null;
    return _store.addVideo(title);
  }

  Future<void> _addScene() => _run(() async {
    final id = await _videoId();
    if (id == null || !mounted) return;
    final text = await _ask('Script', 'Save');
    if (text != null) await _store.addText(id, text);
  });

  Future<void> _importText() => _run(() async {
    final id = await _videoId();
    if (id == null) return;
    final text = await pickTextFile();
    if (text != null) await _store.addText(id, text);
  });

  Future<void> _generate() => _run(() async {
    final id = await _videoId();
    if (id == null || !mounted) return;
    final prompt = await _ask(
      'What is this video about?',
      'Generate',
      initial: _store.selected?.title ?? '',
    );
    if (prompt == null || !mounted) return;
    setState(() => _generating = true);
    try {
      await _store.addScripts(id, await requestScripts(prompt));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  });

  Future<void> _editScene(Script script) => _run(() async {
    final text = await _ask('Script', 'Save', initial: script.content);
    if (text != null) await _store.updateScript(script.id, text);
  });

  Future<void> _deleteScene(Script script) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete script?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok) await _run(() => _store.deleteScript(script.id));
  }

  // ---------- Audio and background ----------

  Future<void> _pickTrack() async {
    final track = await showModalBottomSheet<Asset>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final track in bgSounds)
              ListTile(
                leading: const Icon(Icons.music_note),
                title: Text(track.name),
                onTap: () => Navigator.pop(context, track),
              ),
          ],
        ),
      ),
    );
    if (track != null && mounted) {
      setState(() => _setting.bgSound = Pick.url(track.name, track.url));
    }
  }

  Future<void> _importAudio() => _run(() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Audio',
          extensions: ['mp3', 'm4a', 'wav', 'aac'],
          mimeTypes: ['audio/*'],
          uniformTypeIdentifiers: ['public.audio'],
        ),
      ],
    );
    if (file != null && mounted) {
      setState(() => _setting.bgSound = Pick.file(file.name, file.path));
    }
  });

  Future<void> _customBackground() => _run(() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() => _setting.background = Pick.file(image.name, image.path));
    }
  });

  // ---------- Send ----------

  Map<String, dynamic>? _json() {
    final video = _store.selected;
    if (video == null || video.scripts.isEmpty) {
      showToast(context, 'Add at least one scene first', error: true);
      return null;
    }
    return _setting.toJson(video);
  }

  Future<void> _send() async {
    final body = _json();
    if (body == null) return;
    setState(() => _sending = true);
    await _run(() async {
      debugPrint('POST /video ${jsonEncode(body)}');
      await api.post('/video', body);
      if (mounted) showToast(context, 'Video settings sent');
    });
    if (mounted) setState(() => _sending = false);
  }

  void _showJson() {
    final body = _json();
    if (body == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppStyle.spacing),
          child: SelectableText(
            const JsonEncoder.withIndent('  ').convert(body),
          ),
        ),
      ),
    );
  }

  // ---------- Layout ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(
            text: 'Video ',
            children: [
              TextSpan(
                text: 'Settings',
                style: TextStyle(color: _accent),
              ),
            ],
          ),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz),
            onSelected: (value) {
              if (value == 'json') return _showJson();
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RecordConfigScreen(),
                ),
              );
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'videos', child: Text('My videos')),
              PopupMenuItem(value: 'json', child: Text('View JSON')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppStyle.spacing),
          child: FilledButton(
            onPressed: _sending || _generating ? null : _send,
            child: Text(_sending ? 'Sending...' : 'Save video'),
          ),
        ),
      ),
      body: DecoratedBox(
        // A soft glow, so the glass has something to blur.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.2,
            colors: [
              AppStyle.primary.withValues(alpha: 0.22),
              AppStyle.darkBackground,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppStyle.spacing),
          child: Column(
            children: [
              ListenableBuilder(
                listenable: _store,
                builder: (context, _) => _scripts(),
              ),
              const SizedBox(height: AppStyle.spacing),
              _audio(),
              const SizedBox(height: AppStyle.spacing),
              _video(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scripts() {
    final scenes = _store.selected?.scripts ?? const <Script>[];
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppStyle.radius + 6),
      tintOpacity: 0.06,
      borderOpacity: 0.22,
      child: _Section(
        title: 'Scripts',
        badge: scenes.isEmpty
            ? 'No scenes'
            : '${scenes.length} ${scenes.length == 1 ? 'scene' : 'scenes'}'
                  ' • Ready',
        children: [
          if (_generating) const LinearProgressIndicator(),
          for (final (i, script) in scenes.indexed) ...[
            Row(
              children: [
                _Badge('Scene ${i + 1}', color: _accent),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit scene',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _editScene(script),
                ),
                IconButton(
                  tooltip: 'Delete scene',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => _deleteScene(script),
                ),
              ],
            ),
            Text(script.content, style: const TextStyle(height: 1.5)),
            Divider(height: 28, color: _line),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(Icons.add, 'Add Scene', _addScene),
              _chip(Icons.description_outlined, 'Import .txt', _importText),
              _chip(
                Icons.auto_awesome_outlined,
                'AI Generate',
                _generating ? null : _generate,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, VoidCallback? onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: _fill,
          side: BorderSide(color: _line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppStyle.radius - 4),
          ),
        ),
      );

  Widget _audio() {
    final sound = _setting.bgSound;
    return _card(
      _Section(
        icon: Icons.music_note_outlined,
        title: 'Audio Settings',
        children: [
          _toggle(
            'Remove Audio BG Noise',
            _setting.removeNoise,
            (v) => _setting.removeNoise = v,
          ),
          Divider(height: 24, color: _line),
          const _Label('Add BG Sound'),
          Row(
            children: [
              _soundTile(
                Icons.music_note_outlined,
                'In-App Sound',
                sound?.url != null ? sound!.name : 'Select tracks',
                sound?.url != null,
                _pickTrack,
              ),
              const SizedBox(width: 12),
              _soundTile(
                Icons.upload_outlined,
                'Import from Local',
                sound?.path != null ? sound!.name : 'Upload audio',
                sound?.path != null,
                _importAudio,
              ),
            ],
          ),
          if (sound != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _setting.bgSound = null),
                child: const Text('Remove sound'),
              ),
            ),
          Divider(height: 24, color: _line),
          _toggle(
            'Add Sound Effects',
            _setting.soundEffects,
            (v) => _setting.soundEffects = v,
          ),
        ],
      ),
    );
  }

  Widget _video() {
    final background = _setting.background;
    return _card(
      _Section(
        icon: Icons.videocam_outlined,
        title: 'Video Settings',
        children: [
          const _Label('Change Background'),
          SizedBox(
            height: 70,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _thumb(
                  selected: background == null,
                  onTap: () => setState(() => _setting.background = null),
                  child: const Icon(Icons.hide_image_outlined),
                ),
                for (final asset in backgrounds)
                  _thumb(
                    selected: background?.url == asset.url,
                    onTap: () => setState(
                      () => _setting.background = Pick.url(asset.name, asset.url),
                    ),
                    child: _picture(asset),
                  ),
                _thumb(
                  selected: background?.path != null,
                  onTap: _customBackground,
                  child: background?.path != null
                      ? Image.file(File(background!.path!), fit: BoxFit.cover)
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [Icon(Icons.add), Text('Custom')],
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppStyle.spacing),
          const _Label('Color & Grading'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Auto Color Grade')),
                ButtonSegment(value: false, label: Text('Custom Filter')),
              ],
              selected: {_setting.autoColorGrade},
              onSelectionChanged: (s) =>
                  setState(() => _setting.autoColorGrade = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: _accent,
                selectedForegroundColor: Colors.white,
              ),
            ),
          ),
          if (!_setting.autoColorGrade) ...[
            const SizedBox(height: 12),
            _row([
              for (final asset in colorFilters)
                _Option(
                  height: 70,
                  padding: 0,
                  selected: _setting.filter?.url == asset.url,
                  onTap: () => setState(
                    () => _setting.filter = Pick.url(asset.name, asset.url),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _picture(asset),
                      Container(
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.only(bottom: 6),
                        color: Colors.black26,
                        child: Text(
                          asset.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
            ]),
          ],
          const SizedBox(height: 8),
          _toggle('Captions', _setting.captions, (v) => _setting.captions = v),
          if (_setting.captions) ...[
            const _Label('Caption Style'),
            _choices(
              {
                'minimal': ('Minimal', Icons.notes),
                'karaoke': ('Karaoke', Icons.subtitles),
                'dynamic': ('Dynamic', Icons.auto_awesome_motion),
              },
              _setting.captionStyle,
              (v) => _setting.captionStyle = v,
            ),
            const SizedBox(height: AppStyle.spacing),
          ],
          const _Label('Visual Type'),
          for (final (value, label) in const [
            ('graphics', 'Graphics Visuals'),
            ('animated', 'Animated Visuals'),
            ('stock', 'Stock Visuals'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Option(
                selected: _setting.visualType == value,
                onTap: () => setState(() => _setting.visualType = value),
                child: Row(
                  children: [
                    Icon(
                      _setting.visualType == value
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _setting.visualType == value ? _accent : _muted,
                    ),
                    const SizedBox(width: 8),
                    Text(label),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          const _Label('Aspect Ratio'),
          _choices(
            {
              '9:16': ('9:16', Icons.crop_portrait),
              '16:9': ('16:9', Icons.crop_landscape),
              '1:1': ('1:1', Icons.crop_square),
            },
            _setting.aspectRatio,
            (v) => _setting.aspectRatio = v,
          ),
          const SizedBox(height: AppStyle.spacing),
          const _Label('Video Quality'),
          _row([
            for (final (value, label, note) in const [
              ('720p', '720p', null),
              ('1080p', '1080p', null),
              ('4k', '4K', 'Ultra HD'),
            ])
              _Option(
                height: 60,
                selected: _setting.quality == value,
                onTap: () => setState(() => _setting.quality = value),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (note != null)
                      Text(note, style: TextStyle(fontSize: 10, color: _muted)),
                  ],
                ),
              ),
          ]),
        ],
      ),
    );
  }

  // ---------- Small pieces ----------

  Widget _card(Widget child) => Container(
    decoration: BoxDecoration(
      color: AppStyle.darkSurface,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(AppStyle.radius + 6),
    ),
    child: child,
  );

  Widget _toggle(String label, bool value, ValueChanged<bool> set) => Row(
    children: [
      Expanded(child: Text(label)),
      Switch(
        value: value,
        onChanged: (v) => setState(() => set(v)),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? _accent : _fill,
        ),
      ),
    ],
  );

  Widget _soundTile(
    IconData icon,
    String title,
    String subtitle,
    bool selected,
    VoidCallback onTap,
  ) => Expanded(
    child: _Option(
      height: 66,
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: _accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _thumb({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: SizedBox(
      width: 70,
      child: _Option(
        height: 70,
        padding: 0,
        selected: selected,
        onTap: onTap,
        child: child,
      ),
    ),
  );

  Widget _picture(Asset asset) => Image.network(
    asset.url,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported_outlined),
  );

  /// Equal width items side by side.
  Widget _row(List<Widget> items) => Row(
    children: [
      for (final (i, item) in items.indexed) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(child: item),
      ],
    ],
  );

  Widget _choices(
    Map<String, (String, IconData)> options,
    String selected,
    ValueChanged<String> set,
  ) => _row([
    for (final MapEntry(key: value, value: (label, icon)) in options.entries)
      _Option(
        height: 68,
        selected: selected == value,
        onTap: () => setState(() => set(value)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected == value ? _accent : _muted),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
  ]);
}

/// A card body that opens and closes when its header is tapped.
class _Section extends StatefulWidget {
  const _Section({
    required this.title,
    required this.children,
    this.icon,
    this.badge,
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;
  final String? badge;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(AppStyle.spacing),
              child: Row(
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: _accent),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (widget.badge != null) _Badge(widget.badge!),
                  const Spacer(),
                  Icon(_open ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppStyle.spacing,
                0,
                AppStyle.spacing,
                AppStyle.spacing,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.children,
              ),
            ),
        ],
      ),
    );
  }
}

/// A bordered tile that lights up when selected.
class _Option extends StatelessWidget {
  const _Option({
    required this.selected,
    required this.onTap,
    required this.child,
    this.height = 48,
    this.padding = 10,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double height;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppStyle.radius - 4);
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: padding),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? _accent.withValues(alpha: 0.18) : _fill,
          borderRadius: radius,
        ),
        // Drawn on top, so pictures do not hide the border.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected ? _accent : _line,
            width: selected ? 2 : 1,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color?.withValues(alpha: 0.18) ?? _fill,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, color: color ?? _muted),
    ),
  );
}
