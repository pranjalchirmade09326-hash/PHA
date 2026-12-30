import 'dart:convert';
import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:flutter/material.dart';

/// Builds A2UI v1.0 JSON message streams for PHA agent surfaces and renders
/// them natively via `a2ui_core` + `a2ui_flutter` across the trust boundary.
class PhaA2uiPayloads {
  PhaA2uiPayloads._();

  static const String _basicCatalogId = BasicCatalog.v1_0Id;

  static List<Map<String, dynamic>> _buildCardSurface({
    required String surfaceId,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required String actionName,
    String buttonVariant = 'primary',
  }) =>
      [
        {
          'version': '1.0',
          'createSurface': {
            'surfaceId': surfaceId,
            'catalogId': _basicCatalogId,
          },
        },
        {
          'version': '1.0',
          'updateComponents': {
            'surfaceId': surfaceId,
            'components': [
              {
                'id': 'root',
                'component': 'Card',
                'child': '${surfaceId}_col',
              },
              {
                'id': '${surfaceId}_col',
                'component': 'Column',
                'children': [
                  '${surfaceId}_title',
                  '${surfaceId}_body',
                  '${surfaceId}_btn',
                ],
              },
              {
                'id': '${surfaceId}_title',
                'component': 'Text',
                'text': '**$title**',
              },
              {
                'id': '${surfaceId}_body',
                'component': 'Text',
                'text': subtitle,
                'variant': 'caption',
              },
              {
                'id': '${surfaceId}_btn',
                'component': 'Button',
                'variant': buttonVariant,
                'child': '${surfaceId}_btn_text',
                'action': {
                  'event': {'name': actionName},
                },
              },
              {
                'id': '${surfaceId}_btn_text',
                'component': 'Text',
                'text': buttonLabel,
              },
            ],
          },
        },
      ];

  static List<Map<String, dynamic>> sleepRecoverySurface({
    required String title,
    required String subtitle,
  }) =>
      _buildCardSurface(
        surfaceId: 'pha_sleep_recovery',
        title: title,
        subtitle: subtitle,
        buttonLabel: 'Open Sleep Analysis',
        actionName: 'open_sleep_tab',
        buttonVariant: 'default',
      );

  static List<Map<String, dynamic>> fhirConfirmSurface({
    required String title,
    required String subtitle,
    required bool saved,
  }) =>
      _buildCardSurface(
        surfaceId: 'pha_fhir_confirm',
        title: title,
        subtitle: subtitle,
        buttonLabel:
            saved ? 'Saved to Health Record ✓' : 'Save to Health Record',
        actionName: 'confirm_fhir_save',
        buttonVariant: saved ? 'default' : 'primary',
      );

  static List<Map<String, dynamic>> emergencySurface({
    required String title,
    required String subtitle,
    required String emergencyNumber,
  }) =>
      _buildCardSurface(
        surfaceId: 'pha_emergency_escalate',
        title: title,
        subtitle: subtitle,
        buttonLabel: 'Call $emergencyNumber Now',
        actionName: 'call_emergency',
        buttonVariant: 'primary',
      );
}

class PhaA2uiSurfaceWidget extends StatefulWidget {
  const PhaA2uiSurfaceWidget({
    super.key,
    required this.messages,
    required this.onAction,
  });

  final List<Map<String, dynamic>> messages;
  final ValueChanged<String> onAction;

  @override
  State<PhaA2uiSurfaceWidget> createState() => _PhaA2uiSurfaceWidgetState();
}

class _PhaA2uiSurfaceWidgetState extends State<PhaA2uiSurfaceWidget> {
  late final MessageProcessor<ComponentImplementation> _processor;
  SurfaceModel<ComponentImplementation>? _surfaceModel;

  @override
  void initState() {
    super.initState();
    _processor = MessageProcessor<ComponentImplementation>(
      catalogs: [basicCatalog()],
    );

    _processor.model.onSurfaceCreated.subscribe((createdSurface) {
      if (mounted) {
        setState(() => _surfaceModel = createdSurface);
      }
    });

    _processor.model.onAction.subscribe((action) {
      widget.onAction(action.name);
    });

    _feedMessages(widget.messages);
  }

  @override
  void didUpdateWidget(covariant PhaA2uiSurfaceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (jsonEncode(widget.messages) != jsonEncode(oldWidget.messages)) {
      _processor.dispose();
      _processor = MessageProcessor<ComponentImplementation>(
        catalogs: [basicCatalog()],
      );
      _processor.model.onSurfaceCreated.subscribe((createdSurface) {
        if (mounted) {
          setState(() => _surfaceModel = createdSurface);
        }
      });
      _processor.model.onAction.subscribe((action) {
        widget.onAction(action.name);
      });
      _feedMessages(widget.messages);
    }
  }

  void _feedMessages(List<Map<String, dynamic>> rawMessages) {
    _processor.processMessages(rawMessages);
  }

  @override
  Widget build(BuildContext context) {
    if (_surfaceModel == null) {
      return const SizedBox.shrink();
    }
    return A2uiSurface(
      key: ObjectKey(_surfaceModel),
      surface: _surfaceModel!,
    );
  }
}
