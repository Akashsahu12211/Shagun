// Run once after `flutter create`:  dart run tool/setup_android.dart
// Adds INTERNET + CAMERA permissions, https <queries> and dev-time cleartext HTTP to AndroidManifest.xml.
import 'dart:io';

void main() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stderr.writeln('android/app/src/main/AndroidManifest.xml not found. Run `flutter create` first.');
    exit(1);
  }
  var xml = file.readAsStringSync();
  if (xml.contains('android.permission.INTERNET') && xml.contains('usesCleartextTraffic')) {
    stdout.writeln('Manifest already configured.');
    return;
  }
  const block = '''
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
    </queries>
    <application android:usesCleartextTraffic="true"''';
  xml = xml.replaceFirst('<application', block);
  file.writeAsStringSync(xml);
  stdout.writeln('AndroidManifest.xml updated. (usesCleartextTraffic is for local dev only - remove for release.)');
}
