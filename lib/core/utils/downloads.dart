import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../errors/failures.dart';

/// Saving files to the phone's Downloads folder and opening them (Android;
/// MainActivity handles the `smart_spend/files` channel).
abstract final class Downloads {
  static const _channel = MethodChannel('smart_spend/files');

  /// Payload prefix of a "download finished" notification.
  static const _prefix = 'open-file|';

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Copies [file] into Downloads/SmartSpend and returns its address (a
  /// content:// URI), or null when the phone can't do it (other platforms,
  /// Android 9 and older) — the caller then falls back to sharing.
  static Future<String?> save(File file, {required String name, required String mime}) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('saveToDownloads', {'path': file.path, 'name': name, 'mime': mime});
    } catch (e, s) {
      ErrorHandler.log(e, s, 'downloads.save');
      return null;
    }
  }

  /// Opens a saved file in whatever app handles its type. False when no app
  /// on the phone can open it.
  static Future<bool> open(String uri, String mime) async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('open', {'uri': uri, 'mime': mime}) ?? false;
    } catch (e, s) {
      ErrorHandler.log(e, s, 'downloads.open');
      return false;
    }
  }

  static String payload(String uri, String mime) => '$_prefix$mime|$uri';

  /// If [payload] is from a finished-download notification, opens the file
  /// and returns true; otherwise false (it is an in-app route).
  static bool handleTap(String? payload) {
    if (payload == null || !payload.startsWith(_prefix)) return false;
    final rest = payload.substring(_prefix.length), i = rest.indexOf('|');
    if (i > 0) open(rest.substring(i + 1), rest.substring(0, i));
    return true;
  }
}
