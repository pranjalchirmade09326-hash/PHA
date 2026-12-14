import 'package:flutter/foundation.dart';

/// Fallback voice input when running outside a browser.
Future<void> startBrowserVoiceInput({
  required ValueChanged<String> onTranscript,
  required VoidCallback onError,
}) async {
  onError();
}
