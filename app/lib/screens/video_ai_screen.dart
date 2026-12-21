import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../features/health_records/models/health_record_models.dart';
import '../features/health_records/providers/health_records_provider.dart';
import '../features/health_records/widgets/fhir_review_sheet.dart';
import '../providers/app_providers.dart';
import '../theme/pha_theme.dart';
import '../widgets/web_camera_view.dart';

class VideoSnapshotResult {
  const VideoSnapshotResult({
    required this.modeLabel,
    required this.title,
    required this.summary,
  });

  final String modeLabel;
  final String title;
  final String summary;
}

class VideoAiScreen extends ConsumerStatefulWidget {
  const VideoAiScreen({super.key, this.initialMode = 0});

  final int initialMode;

  @override
  ConsumerState<VideoAiScreen> createState() => _VideoAiScreenState();
}

class _VideoAiScreenState extends ConsumerState<VideoAiScreen> {
  late int _mode; // 0: Symptom Check, 1: Review Meds, 2: Lab Report
  bool _muted = false;
  String? _sessionId;

  static const _modes = ['Symptom Check', 'Review Meds', 'Lab Report'];

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _initVideoSession();
  }

  Future<void> _initVideoSession() async {
    final res = await PhaApiClient.instance.postJson('/v1/video/sessions', {
      'mode': _modes[_mode],
      'region': ref.read(regionConfigProvider).code,
    });
    if (res != null && mounted) {
      setState(() => _sessionId = res['sessionId'] as String?);
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeText = switch (_mode) {
      0 => 'Visual Symptom Assessment · Active',
      1 => 'Medication Label Detected · 98% Confidence',
      _ => 'OCR Lab Report Parser · Ready',
    };

    final analysisTitle = switch (_mode) {
      0 => '✨ Real-Time Visual Check (Skin / Throat)',
      1 => '✨ Vitamin D3 & Atorvastatin Identified',
      _ => '✨ Medical Report & Lab Panel Scanner',
    };

    final analysisBody = switch (_mode) {
      0 =>
        'Lighting is optimal. Please hold steady for 2 seconds for visual assessment of redness, swelling, or rashes.',
      1 =>
        'Detected: Atorvastatin 10 mg + Vitamin D3 2000 IU. Cross-checking your active medications and timing interactions...',
      _ =>
        'Align your CBC or Lipid Panel inside the frame. Extracted values will be normalized (mg/dL ↔ mmol/L) for your review.',
    };

    return Scaffold(
      backgroundColor: PhaColors.protoBar,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: PhaColors.emerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PHA Visual AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Visual Health AI · 00:14',
                          style: TextStyle(color: Colors.white60, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: PhaColors.overlayDark,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: LiveCameraView(
                            fallback: Center(
                              child: Icon(
                                _mode == 0
                                    ? Icons.face_retouching_natural
                                    : _mode == 1
                                        ? Icons.medication_liquid_outlined
                                        : Icons.document_scanner_outlined,
                                size: 96,
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                          ),
                        ),
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: PhaColors.brightTeal,
                            width: 2.5,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: PhaColors.brightTeal.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: PhaColors.brightTeal),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PhaColors.overlayDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            analysisTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: PhaColors.emeraldBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Safety OK',
                            style: TextStyle(
                              color: PhaColors.emeraldText,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      analysisBody,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_modes.length, (i) {
                  final active = _mode == i;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(_modes[i]),
                      selected: active,
                      onSelected: (_) => setState(() => _mode = i),
                      selectedColor: PhaColors.brightTeal,
                      backgroundColor: PhaColors.overlayDark,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(
                        color: active
                            ? PhaColors.brightTeal
                            : Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallButton(
                    icon: _muted ? Icons.mic_off : Icons.mic,
                    label: _muted ? 'Unmute' : 'Mute',
                    color: PhaColors.overlayDark,
                    onTap: () {
                      setState(() => _muted = !_muted);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _muted ? 'Microphone muted' : 'Microphone active',
                          ),
                          duration: const Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                  _CallButton(
                    icon: _mode == 2
                        ? Icons.fact_check_outlined
                        : Icons.save_alt_rounded,
                    label: _mode == 2 ? 'Save to Record' : 'Save to Chat',
                    color: PhaColors.brightTeal,
                    onTap: () async {
                      if (_mode == 2) {
                        final region = ref.read(regionConfigProvider);
                        final draft = ref
                            .read(healthRecordsProvider.notifier)
                            .createSampleDraft(
                              sourceType: UploadSourceType.videoLabCapture,
                              region: region,
                              fileName: 'lab_report_camera_ocr.png',
                            );
                        final saved = await showFhirReviewSheet(
                          context,
                          initialDraft: draft,
                        );
                        if (saved != null && context.mounted) {
                          Navigator.of(context).pop(
                            VideoSnapshotResult(
                              modeLabel: _modes[_mode],
                              title: saved.title,
                              summary:
                                  'Saved ${saved.fhirSummaryBadge} to FHIR Vault.',
                            ),
                          );
                        }
                        return;
                      }
                      final sid = _sessionId ?? 'vid_local';
                      final analyzed = await PhaApiClient.instance.postJson(
                        '/v1/video/sessions/$sid/analyze',
                        {'mode': _modes[_mode]},
                      );
                      final findingSummary =
                          (analyzed?['finding'] as String?) ?? analysisBody;
                      await PhaApiClient.instance.postJson(
                        '/v1/video/sessions/$sid/save',
                        {'mode': _modes[_mode], 'notes': findingSummary},
                      );
                      if (!context.mounted) return;
                      Navigator.of(context).pop(
                        VideoSnapshotResult(
                          modeLabel: _modes[_mode],
                          title: analysisTitle,
                          summary: findingSummary,
                        ),
                      );
                    },
                  ),
                  _CallButton(
                    icon: Icons.call_end,
                    label: 'End Call',
                    color: PhaColors.crimson,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: CircleAvatar(
            radius: 26,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
