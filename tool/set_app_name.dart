// Sets the app name in all three places at once:
//   lib/config/app_config.dart, Android label, iOS display name.
//
// Usage:  dart run tool/set_app_name.dart "My App"
import 'dart:io';

void main(List<String> args) {
  if (args.isEmpty || args.first.trim().isEmpty) {
    stderr.writeln('Usage: dart run tool/set_app_name.dart "My App"');
    exit(64);
  }
  final name = args.join(' ').trim();
  if (name.length > 30) {
    stderr.writeln(
      'Keep the name at 30 characters or fewer (App Store limit).',
    );
    exit(64);
  }
  final xml = name
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final dart = name
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$');

  final old = RegExp(
    r"const appName = '(.*)';",
  ).firstMatch(File('lib/config/app_config.dart').readAsStringSync())?[1];

  _edit(
    'lib/config/app_config.dart',
    RegExp(r"const appName = '.*';"),
    "const appName = '$dart';",
  );
  _edit(
    'android/app/src/main/AndroidManifest.xml',
    RegExp(r'android:label="[^"]*"'),
    'android:label="$xml"',
  );
  _edit(
    'ios/Runner/Info.plist',
    RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
    null,
    (m) => '${m[1]}$xml${m[2]}',
  );
  _edit(
    'ios/Runner/Info.plist',
    RegExp(r'(<key>CFBundleName</key>\s*<string>)[^<]*(</string>)'),
    null,
    (m) => '${m[1]}${xml.length > 15 ? xml.substring(0, 15) : xml}${m[2]}',
  );
  // Public pages (privacy policy, support).
  if (old != null && old.isNotEmpty) {
    for (final f in Directory(
      'docs',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.html'))) {
      f.writeAsStringSync(f.readAsStringSync().replaceAll(old, xml));
      stdout.writeln('Updated ${f.path}');
    }
  }
  stdout.writeln('App name set to "$name".');
}

void _edit(String path, RegExp re, String? to, [String Function(Match m)? f]) {
  final file = File(path);
  final text = file.readAsStringSync();
  if (!re.hasMatch(text)) {
    stderr.writeln('Could not find the name in $path');
    exit(1);
  }
  file.writeAsStringSync(
    f != null ? text.replaceFirstMapped(re, f) : text.replaceFirst(re, to!),
  );
  stdout.writeln('Updated $path');
}
