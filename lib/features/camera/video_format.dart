/// The frame sizes (aspect ratios) a creator can pick.
enum VideoFormat {
  portrait('9:16', 9 / 16),
  feed('4:5', 4 / 5),
  youtube('16:9', 16 / 9);

  const VideoFormat(this.label, this.ratio);

  final String label;

  /// Width divided by height.
  final double ratio;
}

/// The biggest centered area of a [width] x [height] video that has [ratio].
/// Sizes are even numbers, which video encoders require.
({int x, int y, int width, int height}) centeredCrop(
  int width,
  int height,
  double ratio,
) {
  int even(double v) => v.round() & ~1;
  final tooWide = width / height > ratio;
  final w = tooWide ? even(height * ratio) : width & ~1;
  final h = tooWide ? height & ~1 : even(width / ratio);
  return (x: (width - w) ~/ 2, y: (height - h) ~/ 2, width: w, height: h);
}
