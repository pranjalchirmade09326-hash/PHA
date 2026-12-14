import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Uses the browser's Web Speech API (`SpeechRecognition` / `webkitSpeechRecognition`)
/// to transcribe spoken health queries into text.
Future<void> startBrowserVoiceInput({
  required ValueChanged<String> onTranscript,
  required VoidCallback onError,
}) async {
  try {
    final JSObject win = web.window as JSObject;
    final JSAny? ctor = win.getProperty('SpeechRecognition'.toJS) ??
        win.getProperty('webkitSpeechRecognition'.toJS);
    if (ctor == null || ctor.isUndefinedOrNull) {
      onError();
      return;
    }

    final JSObject recognition =
        (ctor as JSFunction).callAsConstructor<JSObject>();
    recognition.setProperty('lang'.toJS, 'en-US'.toJS);
    recognition.setProperty('interimResults'.toJS, false.toJS);
    recognition.setProperty('maxAlternatives'.toJS, 1.toJS);

    recognition.setProperty(
      'onresult'.toJS,
      ((JSObject event) {
        try {
          final results = event.getProperty('results'.toJS) as JSObject?;
          final firstList = results?.getProperty('0'.toJS) as JSObject?;
          final firstAlt = firstList?.getProperty('0'.toJS) as JSObject?;
          final transcript =
              (firstAlt?.getProperty('transcript'.toJS) as JSString?)?.toDart;
          if (transcript != null && transcript.trim().isNotEmpty) {
            onTranscript(transcript.trim());
          } else {
            onError();
          }
        } catch (_) {
          onError();
        }
      }).toJS,
    );

    recognition.setProperty(
      'onerror'.toJS,
      ((JSAny? _) => onError()).toJS,
    );

    recognition.callMethod('start'.toJS);
  } catch (_) {
    onError();
  }
}
