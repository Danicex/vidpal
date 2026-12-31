import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import 'video_format.dart';

/// Crops a recording to [format] and saves it to the phone's gallery.
///
/// The camera always records its full frame, so cropping happens afterwards.
/// Returns false if cropping failed and the full frame was saved instead,
/// so a take is never lost.
Future<bool> saveRecording(String path, VideoFormat format) async {
  var output = path;
  var cropped = true;
  try {
    final size = (await ProVideoEditor.instance.getMetadata(
      EditorVideo.file(path),
    )).resolution;
    final width = size.width.round();
    final height = size.height.round();
    final crop = centeredCrop(width, height, format.ratio);
    // Skip the re-encode when the camera already gave us the right shape.
    if (width - crop.width > 2 || height - crop.height > 2) {
      final folder = await getTemporaryDirectory();
      final target =
          '${folder.path}/vidpal_${DateTime.now().millisecondsSinceEpoch}.mp4';
      await ProVideoEditor.instance.renderVideoToFile(
        target,
        VideoRenderData(
          videoSegments: [VideoSegment(video: EditorVideo.file(path))],
          transform: ExportTransform(
            x: crop.x,
            y: crop.y,
            width: crop.width,
            height: crop.height,
          ),
        ),
      );
      output = target;
    }
  } catch (_) {
    cropped = false;
  }

  if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
    throw Exception('Allow gallery access to save videos.');
  }
  await Gal.putVideo(output);
  return cropped;
}
