import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// What the Android manifest must say for the game to play as it was drawn.
/// The manifest is read as text: nothing in a test runs it.
void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('a phone turned on its side keeps the game upright', () {
    // Every screen is laid out for portrait. Android 16 ignores this on
    // tablets and unfolded phones, where portrait layouts still fit
    expect(manifest, contains('android:screenOrientation="portrait"'));
  });

  test('the launcher shows the game as Pachinko', () {
    expect(manifest, contains('android:label="Pachinko"'));
  });
}
