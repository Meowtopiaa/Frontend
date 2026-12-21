import 'package:flutter/services.dart';

/// Jembatan ke Native Share Sheet perangkat (Android Intent Chooser / iOS UIActivityViewController)
/// tanpa bergantung pada plugin eksternal tambahan.
class NativeShareService {
  NativeShareService._();

  static const MethodChannel _channel = MethodChannel('meowtopia/native_share');

  static Future<bool> shareImage({
    required String filePath,
    required String text,
    String title = 'Bagikan dari Meowtopia',
    String? target,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('shareImage', {
        'filePath': filePath,
        'text': text,
        'title': title,
        if (target != null) 'target': target,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> shareText({
    required String text,
    String title = 'Bagikan dari Meowtopia',
    String? target,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'title': title,
        if (target != null) 'target': target,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
