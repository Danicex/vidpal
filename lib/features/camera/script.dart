/// A video the creator is planning. Its scripts are its scenes, in order.
class Video {
  const Video({required this.id, required this.title, this.scripts = const []});

  final String id;
  final String title;
  final List<Script> scripts;
}

/// One script (a "scene" on the camera screen).
class Script {
  const Script({
    required this.id,
    required this.videoId,
    required this.content,
  });

  factory Script.fromMap(Map<String, dynamic> map) => Script(
    id: map['script_id'] as String,
    videoId: map['video_id'] as String,
    content: map['content'] as String,
  );

  final String id;
  final String videoId;
  final String content;

  Map<String, dynamic> toMap() => {
    'script_id': id,
    'video_id': videoId,
    'content': content,
  };
}

/// Reads the reply of `POST /generate_script`. Accepts
/// `{"scripts": [...]}` where each entry is text or `{"content": text}`,
/// or a single `{"content": text}`. Returns an empty list for anything else.
List<String> parseGeneratedScripts(Object? reply) {
  if (reply is! Map) return const [];
  final list = reply['scripts'] ?? [reply];
  if (list is! List) return const [];
  return [
    for (final entry in list)
      if ((entry is Map ? entry['content'] : entry) case final String text
          when text.trim().isNotEmpty)
        text.trim(),
  ];
}
