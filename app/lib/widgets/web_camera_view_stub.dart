import 'package:flutter/material.dart';

/// Fallback camera viewfinder when running outside a browser.
class LiveCameraView extends StatelessWidget {
  const LiveCameraView({super.key, required this.fallback});

  final Widget fallback;

  @override
  Widget build(BuildContext context) => fallback;
}
