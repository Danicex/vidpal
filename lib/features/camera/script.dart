/// One script (a "scene" on the camera screen).
class Script {
  const Script({required this.id, required this.content});

  factory Script.fromMap(Map<String, dynamic> map) =>
      Script(id: map['script_id'] as String, content: map['content'] as String);

  final String id;
  final String content;

  Map<String, dynamic> toMap() => {'script_id': id, 'content': content};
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
