import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_style.dart';
import '../../widgets/glass_surface.dart';
import 'script.dart';

/// The glassy teleprompter card shown on top of the live camera.
/// The screen decides which scene it shows.
class ScriptCard extends StatelessWidget {
  const ScriptCard({super.key, required this.video, required this.index});

  /// The video being recorded, or null if none has been created.
  final Video? video;

  /// Position of the scene to show.
  final int index;

  @override
  Widget build(BuildContext context) {
    final video = this.video;
    final script = video == null || video.scripts.isEmpty
        ? null
        : video.scripts[index];
    final style = GoogleFonts.poppins(
      color: Colors.white,
      shadows: const [Shadow(blurRadius: 6, color: Colors.black38)],
    );

    return GlassSurface(
      borderRadius: BorderRadius.circular(24),
      blur: 16,
      tintOpacity: 0.16,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  if (video != null)
                    Text(
                      video.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.copyWith(fontSize: 12),
                    ),
                  Text(
                    script == null ? 'No script' : 'Scene ${index + 1}',
                    style: style.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.white.withValues(alpha: 0.18),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey(script?.id),
              padding: const EdgeInsets.symmetric(
                horizontal: AppStyle.spacing + 4,
                vertical: AppStyle.spacing,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  script?.content ??
                      (video == null
                          ? 'Tap the list icon above to create a video.'
                          : 'Tap the list icon above to add a script.'),
                  style: style.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
