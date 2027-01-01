import 'package:flutter_test/flutter_test.dart';
import 'package:vidpal/features/camera/script.dart';
import 'package:vidpal/features/video_setting/video_setting.dart';

void main() {
  test('turns the settings into JSON', () {
    const video = Video(
      id: 'v1',
      title: 'Lions',
      scripts: [Script(id: 's1', videoId: 'v1', content: 'Hello')],
    );
    final setting = VideoSetting()
      ..filter = const Pick.url('Warm', 'https://example.com/warm.jpg')
      ..bgSound = const Pick.file('a.mp3', '/tmp/a.mp3');

    final json = setting.toJson(video);
    expect(json['scripts'], [
      {'script_id': 's1', 'video_id': 'v1', 'content': 'Hello'},
    ]);
    expect(json['audio']['bg_sound'], {
      'source': 'local',
      'name': 'a.mp3',
      'path': '/tmp/a.mp3',
    });
    expect(json['video']['filter']['url'], 'https://example.com/warm.jpg');

    setting.autoColorGrade = true;
    expect(setting.toJson(video)['video']['filter'], isNull);
  });
}
