import '../camera/script.dart';

/// A background or sound: a URL from the app, or a file on this phone.
class Pick {
  const Pick.url(this.name, String this.url) : path = null;
  const Pick.file(this.name, String this.path) : url = null;

  final String name;
  final String? url;
  final String? path;

  Map<String, dynamic> toJson() => {
    'source': url == null ? 'local' : 'url',
    'name': name,
    if (url != null) 'url': url,
    if (path != null) 'path': path,
  };
}

/// Everything chosen on the video settings screen.
class VideoSetting {
  // Audio
  bool removeNoise = true;
  Pick? bgSound;
  bool soundEffects = true;

  // Video
  Pick? background;
  bool autoColorGrade = false;
  Pick? filter;
  bool captions = true;
  String captionStyle = 'karaoke'; // minimal, karaoke, dynamic
  String visualType = 'graphics'; // graphics, animated, stock
  String aspectRatio = '9:16'; // 9:16, 16:9, 1:1
  String quality = '1080p'; // 720p, 1080p, 4k

  /// The body of `POST /video`.
  Map<String, dynamic> toJson(Video video) => {
    'video_id': video.id,
    'title': video.title,
    'scripts': [for (final script in video.scripts) script.toMap()],
    'audio': {
      'remove_noise': removeNoise,
      'bg_sound': bgSound?.toJson(),
      'sound_effects': soundEffects,
    },
    'video': {
      'background': background?.toJson(),
      'color_grade': autoColorGrade ? 'auto' : 'custom',
      'filter': autoColorGrade ? null : filter?.toJson(),
      'captions': captions,
      'caption_style': captions ? captionStyle : null,
      'visual_type': visualType,
      'aspect_ratio': aspectRatio,
      'quality': quality,
    },
  };
}
