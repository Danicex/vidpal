/// Cuts long text into bits short enough to memorize in one go.
///
/// - A blank line always starts a new bit.
/// - Whole sentences are grouped while they fit in [maxWords].
/// - A longer sentence is cut at commas, semicolons, colons or dashes,
///   and only as a last resort between words.
List<String> chunkText(String text, {int maxWords = 25}) {
  assert(maxWords > 0);
  final chunks = <String>[];
  final clean = text.replaceAll(RegExp(r'\r\n?'), '\n');

  for (final paragraph in clean.split(RegExp(r'\n\s*\n'))) {
    final current = <String>[]; // words of the bit being built

    void flush() {
      if (current.isEmpty) return;
      chunks.add(current.join(' '));
      current.clear();
    }

    void add(List<String> words) {
      if (current.length + words.length > maxWords) flush();
      current.addAll(words);
    }

    for (final sentence in paragraph.trim().split(_sentenceEnd)) {
      final words = _words(sentence);
      if (words.length <= maxWords) {
        add(words);
        continue;
      }
      for (final clause in sentence.split(_clauseEnd)) {
        final parts = _words(clause);
        // Even sized pieces, so no single word is left on its own.
        final pieces = (parts.length / maxWords).ceil();
        for (var i = 0; i < pieces; i++) {
          add(
            parts.sublist(
              parts.length * i ~/ pieces,
              parts.length * (i + 1) ~/ pieces,
            ),
          );
        }
      }
    }
    flush();
  }
  return chunks;
}

// The space after . ! ? … (and any closing quote or bracket).
final _sentenceEnd = RegExp(r'''(?<=[.!?…]["'”’)\]]*)\s+''');
// The space after , ; : or a dash.
final _clauseEnd = RegExp(r'(?<=[,;:—–])\s+');

List<String> _words(String text) =>
    text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
