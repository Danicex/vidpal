/// A picture or sound the creator can pick.
class Asset {
  const Asset(this.name, this.url);

  final String name;
  final String url;
}

// URLs come from config/dev.json. The defaults are mock data.

const backgrounds = [
  Asset(
    'Landscape',
    String.fromEnvironment(
      'BG_LANDSCAPE_URL',
      defaultValue: 'https://picsum.photos/seed/landscape/300/240',
    ),
  ),
  Asset(
    'Gradient',
    String.fromEnvironment(
      'BG_GRADIENT_URL',
      defaultValue: 'https://picsum.photos/seed/gradient/300/240',
    ),
  ),
  Asset(
    'Studio',
    String.fromEnvironment(
      'BG_STUDIO_URL',
      defaultValue: 'https://picsum.photos/seed/studio/300/240',
    ),
  ),
];

const colorFilters = [
  Asset(
    'Cinematic',
    String.fromEnvironment(
      'FILTER_CINEMATIC_URL',
      defaultValue: 'https://picsum.photos/seed/cinematic/300/240',
    ),
  ),
  Asset(
    'Warm',
    String.fromEnvironment(
      'FILTER_WARM_URL',
      defaultValue: 'https://picsum.photos/seed/warm/300/240',
    ),
  ),
  Asset(
    'Cool',
    String.fromEnvironment(
      'FILTER_COOL_URL',
      defaultValue: 'https://picsum.photos/seed/cool/300/240',
    ),
  ),
  Asset(
    'Vintage',
    String.fromEnvironment(
      'FILTER_VINTAGE_URL',
      defaultValue: 'https://picsum.photos/seed/vintage/300/240',
    ),
  ),
];

const bgSounds = [
  Asset(
    'Chill',
    String.fromEnvironment(
      'SOUND_CHILL_URL',
      defaultValue: 'https://example.com/audio/chill.mp3',
    ),
  ),
  Asset(
    'Upbeat',
    String.fromEnvironment(
      'SOUND_UPBEAT_URL',
      defaultValue: 'https://example.com/audio/upbeat.mp3',
    ),
  ),
  Asset(
    'Cinematic',
    String.fromEnvironment(
      'SOUND_CINEMATIC_URL',
      defaultValue: 'https://example.com/audio/cinematic.mp3',
    ),
  ),
];
