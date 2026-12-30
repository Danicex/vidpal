// Give a new app its name and ID. Run after setup:
//   dart run tool/rename.dart "My App" com.mycompany.myapp
import 'dart:io';

void edit(String path, RegExp pattern, String Function(Match) replace) {
  final file = File(path);
  if (!file.existsSync()) {
    stdout.writeln('Skipped (not found): $path');
    return;
  }
  final text = file.readAsStringSync();
  if (!pattern.hasMatch(text)) {
    stderr.writeln('WARNING: nothing to change in $path');
    return;
  }
  file.writeAsStringSync(text.replaceAllMapped(pattern, replace));
  stdout.writeln('Updated $path');
}

void main(List<String> args) {
  if (args.length != 2 ||
      !RegExp(r'^[A-Za-z0-9 _-]+$').hasMatch(args[0]) ||
      !RegExp(r'^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$').hasMatch(args[1])) {
    stderr.writeln(
      'Usage: dart run tool/rename.dart "My App" com.company.app\n'
      'Name: letters, numbers, spaces, - and _. ID: lowercase with dots.',
    );
    exit(64);
  }
  final [name, id] = args;

  edit(
    'lib/config/app_config.dart',
    RegExp(r"appName = '[^']*'"),
    (_) => "appName = '$name'",
  );
  edit(
    'android/app/src/main/AndroidManifest.xml',
    RegExp(r'android:label="[^"]*"'),
    (_) => 'android:label="$name"',
  );
  for (final gradle in ['build.gradle.kts', 'build.gradle']) {
    if (File('android/app/$gradle').existsSync()) {
      edit(
        'android/app/$gradle',
        RegExp(r'''(applicationId\s*=?\s*)["'][^"']+["']'''),
        (m) => '${m[1]}"$id"',
      );
    }
  }
  edit(
    'ios/Runner/Info.plist',
    RegExp(r'(<key>CFBundle(?:Display)?Name</key>\s*<string>)[^<]*'),
    (m) => '${m[1]}$name',
  );
  edit(
    'ios/Runner.xcodeproj/project.pbxproj',
    RegExp(r'(PRODUCT_BUNDLE_IDENTIFIER = )[^;]*?(\.RunnerTests)?;'),
    (m) => '${m[1]}$id${m[2] ?? ''};',
  );
}
