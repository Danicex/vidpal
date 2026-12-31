// Run once after unzipping:  dart run tool/setup.dart
// (If Dart complains about packages, run `flutter pub get` first.)
import 'dart:io';

Future<void> run(String command, List<String> args) async {
  final process = await Process.start(
    command,
    args,
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );
  if (await process.exitCode != 0) exit(1);
}

void patch(String path, String marker, String after, String add) {
  final file = File(path);
  if (!file.existsSync()) return;
  final text = file.readAsStringSync();
  if (text.contains(marker)) return;
  final at = text.indexOf(after);
  if (at < 0) {
    stderr.writeln('Could not patch $path. Add this yourself:\n$add');
    return;
  }
  file.writeAsStringSync(
    text.replaceRange(at + after.length, at + after.length, add),
  );
}

Future<void> main() async {
  // Creates the android/ and ios/ folders. Existing files are kept.
  await run('flutter', [
    'create',
    '.',
    '--platforms=android,ios',
    '--org',
    'com.example',
    '--project-name',
    'vidpal',
  ]);
  await run('flutter', ['pub', 'get']);

  const manifest = 'android/app/src/main/AndroidManifest.xml';
  patch(
    manifest,
    'android.permission.INTERNET',
    'xmlns:android="http://schemas.android.com/apk/res/android">',
    '\n    <uses-permission android:name="android.permission.INTERNET" />',
  );
  for (final name in ['CAMERA', 'RECORD_AUDIO']) {
    patch(
      manifest,
      'android.permission.$name',
      'xmlns:android="http://schemas.android.com/apk/res/android">',
      '\n    <uses-permission android:name="android.permission.$name" />',
    );
  }
  for (final (key, text) in [
    ('NSMicrophoneUsageDescription', 'Used to record sound for your videos.'),
    ('NSPhotoLibraryAddUsageDescription', 'Used to save your videos.'),
  ]) {
    patch(
      'ios/Runner/Info.plist',
      key,
      '<dict>',
      '\n\t<key>$key</key>\n\t<string>$text</string>',
    );
  }
  patch(
    'ios/Runner/Info.plist',
    'NSPhotoLibraryUsageDescription',
    '<dict>',
    '\n\t<key>NSPhotoLibraryUsageDescription</key>'
        '\n\t<string>Used to set your profile photo.</string>'
        '\n\t<key>NSCameraUsageDescription</key>'
        '\n\t<string>Used to take your profile photo.</string>',
  );

  await run('dart', ['run', 'flutter_launcher_icons']);
  stdout.writeln('\nDone. Add your Clerk key to config/dev.json.');
}
