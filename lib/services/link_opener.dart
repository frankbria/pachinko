import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens a web page in the phone's browser.
///
/// The Android side is a few lines in `MainActivity.kt` that hand the address
/// to whatever app opens links. The game itself makes no connection, so it
/// needs no internet permission.
class LinkOpener {
  const LinkOpener._();

  /// The channel `MainActivity.kt` answers on.
  @visibleForTesting
  static const MethodChannel channel =
      MethodChannel('com.noatak.pachinko/links');

  /// Whether the browser took [address]. False when the phone has no app that
  /// opens links, and on a platform with no answer on the other side, such as
  /// the browser demo.
  static Future<bool> open(String address) async {
    try {
      return await channel.invokeMethod<bool>('open', address) ?? false;
    } on PlatformException catch (error) {
      debugPrint('Could not open $address: $error');
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
