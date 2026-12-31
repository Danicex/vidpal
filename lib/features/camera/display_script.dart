import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_style.dart';
import '../../widgets/glass_surface.dart';
import 'script.dart';

/// The glassy teleprompter card shown on top of the live camera.
/// `<` goes back a scene, `>` goes forward.
class ScriptCard extends StatefulWidget {
  const ScriptCard({super.key, required this.scripts});

  final List<Script> scripts;

  @override
  State<ScriptCard> createState() => _ScriptCardState();
}

class _ScriptCardState extends State<ScriptCard> {
  int _index = 0;

  @override
  void didUpdateWidget(ScriptCard old) {
    super.didUpdateWidget(old);
    final last = widget.scripts.length - 1;
    if (_index > last) _index = last < 0 ? 0 : last;
  }

  @override
  Widget build(BuildContext context) {
    final scripts = widget.scripts;
    final script = scripts.isEmpty ? null : scripts[_index];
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
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous scene',
                  color: Colors.white,
                  disabledColor: Colors.white30,
                  iconSize: 28,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: _index > 0 ? () => setState(() => _index--) : null,
                ),
                Expanded(
                  child: Text(
                    script == null ? 'No script' : 'Scene ${_index + 1}',
                    textAlign: TextAlign.center,
                    style: style.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next scene',
                  color: Colors.white,
                  disabledColor: Colors.white30,
                  iconSize: 28,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _index < scripts.length - 1
                      ? () => setState(() => _index++)
                      : null,
                ),
              ],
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
                  script?.content ?? 'Tap the list icon above to add a script.',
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
