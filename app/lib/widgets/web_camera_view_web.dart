import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Live browser webcam viewfinder using `navigator.mediaDevices.getUserMedia`,
/// falling back to [fallback] if camera permission is denied or unavailable.
class LiveCameraView extends StatefulWidget {
  const LiveCameraView({super.key, required this.fallback});

  final Widget fallback;

  @override
  State<LiveCameraView> createState() => _LiveCameraViewState();
}

class _LiveCameraViewState extends State<LiveCameraView> {
  web.MediaStream? _stream;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final constraints = web.MediaStreamConstraints(video: true.toJS);
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;
      if (!mounted) {
        _stopStream(stream);
        return;
      }
      setState(() {
        _stream = stream;
        _ready = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  void _stopStream(web.MediaStream? stream) {
    if (stream == null) return;
    final tracks = stream.getTracks().toDart;
    for (final track in tracks) {
      track.stop();
    }
  }

  @override
  void dispose() {
    _stopStream(_stream);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || !_ready || _stream == null) {
      return widget.fallback;
    }

    return HtmlElementView.fromTagName(
      tagName: 'video',
      onElementCreated: (Object element) {
        final video = element as web.HTMLVideoElement;
        video.autoplay = true;
        video.muted = true;
        video.playsInline = true;
        video.style.width = '100%';
        video.style.height = '100%';
        video.style.objectFit = 'cover';
        video.srcObject = _stream;
      },
    );
  }
}
