import 'package:flutter_test/flutter_test.dart';
import 'package:vidpal/features/camera/script.dart';
import 'package:vidpal/features/camera/script_chunker.dart';
import 'package:vidpal/features/camera/video_format.dart';

void main() {
  test('crops a 1080x1920 recording to each frame size', () {
    expect(centeredCrop(1080, 1920, VideoFormat.portrait.ratio), (
      x: 0,
      y: 0,
      width: 1080,
      height: 1920,
    ));
    expect(centeredCrop(1080, 1920, VideoFormat.feed.ratio), (
      x: 0,
      y: 285,
      width: 1080,
      height: 1350,
    ));
    expect(centeredCrop(1080, 1920, VideoFormat.youtube.ratio), (
      x: 0,
      y: 656,
      width: 1080,
      height: 608,
    ));
  });

  test('cuts text into memorizable bits', () {
    expect(chunkText('  \n\n '), isEmpty);
    expect(chunkText('One two. Three four! Five?', maxWords: 4), [
      'One two. Three four!',
      'Five?',
    ]);
    expect(chunkText('Intro\r\n\r\nBody line one\r\nline two'), [
      'Intro',
      'Body line one line two',
    ]);
    expect(chunkText('a b c, d e f', maxWords: 3), ['a b c,', 'd e f']);
    expect(chunkText('a b c d e f g', maxWords: 3), ['a b', 'c d', 'e f g']);
  });

  test('reads generated scripts', () {
    expect(
      parseGeneratedScripts({
        'scripts': [
          'one',
          {'content': ' two '},
          '',
          5,
        ],
      }),
      ['one', 'two'],
    );
    expect(parseGeneratedScripts({'content': 'solo'}), ['solo']);
    expect(parseGeneratedScripts(null), isEmpty);
  });
}
