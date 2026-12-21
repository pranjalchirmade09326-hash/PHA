import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../a2ui/pha_a2ui_surfaces.dart';
import '../core/api_client.dart';
import '../features/health_records/models/health_record_models.dart';
import '../features/health_records/providers/health_records_provider.dart';
import '../features/health_records/widgets/fhir_review_sheet.dart';
import '../features/health_records/widgets/upload_source_sheet.dart';
import '../models/pha_models.dart';
import '../providers/app_providers.dart';
import '../theme/pha_theme.dart';
import '../widgets/web_voice_input.dart';
import 'subscreens/health_score_screen.dart';
import 'video_ai_screen.dart';

class AskPhaScreen extends ConsumerStatefulWidget {
  const AskPhaScreen({
    super.key,
    required this.elderMode,
    required this.region,
    required this.onOpenVideoAi,
    required this.onOpenCareTab,
    required this.onOpenSleepTab,
    this.latestSnapshot,
  });

  final bool elderMode;
  final PhaRegion region;
  final ValueChanged<int> onOpenVideoAi;
  final VoidCallback onOpenCareTab;
  final VoidCallback onOpenSleepTab;
  final VideoSnapshotResult? latestSnapshot;

  @override
  ConsumerState<AskPhaScreen> createState() => _AskPhaScreenState();
}

class _AskPhaScreenState extends ConsumerState<AskPhaScreen> {
  final TextEditingController _controller = TextEditingController();
  late List<ChatMessage> _messages;
  bool _isListening = false;
  ExtractedFhirDraft? _pendingAttachmentDraft;

  @override
  void initState() {
    super.initState();
    _resetConversation();
  }

  @override
  void didUpdateWidget(covariant AskPhaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.latestSnapshot != null &&
        widget.latestSnapshot != oldWidget.latestSnapshot) {
      final snap = widget.latestSnapshot!;
      setState(() {
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: 'Visual AI · ${snap.modeLabel}',
            text: '[Video Snapshot Saved] ${snap.title}\n${snap.summary}',
          ),
        );
      });
    }
  }

  void _resetConversation() {
    _messages = [
      ChatMessage(
        isUser: false,
        agentBadge: 'PHA Health Team · Data & Sleep Coach',
        text:
            'Good morning! Your wearables synced 7h 42m sleep (23% Deep) and 64 bpm resting HR. '
            'Your daily status shows Recovery 88 and Low Stress. Two proactive habits remain for today.',
        a2uiCardType: 'sleep_card',
        a2uiTitle: 'Sleep & Recovery Summary',
        a2uiSubtitle: 'Sleep Score 89 · Deep 1h 48m · Recommended: Zone 2 or brisk walk',
      ),
    ];
  }

  Future<void> _handleSend([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty) return;
    if (preset == null) _controller.clear();

    setState(() {
      _messages.add(ChatMessage(isUser: true, text: text));
    });

    final remote = await PhaApiClient.instance.postJson(
      '/v1/chat/sessions/default/messages',
      {
        'message': text,
        'region': widget.region.code,
        'patient_id': PhaApiClient.instance.patientId,
      },
    );

    if (!mounted) return;
    setState(() {
      if (remote != null) {
        final isEmergency = remote['emergency'] == true;
        final emergencyNum =
            (remote['emergencyNumber'] as String?) ?? widget.region.emergencyNumber;
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: (remote['agent'] as String?) ?? 'PHA Care Navigator',
            text: (remote['reply'] as String?) ?? 'Response received.',
            a2uiCardType: isEmergency ? 'emergency' : null,
            a2uiTitle: isEmergency
                ? 'Emergency Escalation (${widget.region.label})'
                : null,
            a2uiSubtitle: isEmergency
                ? 'Tap to call $emergencyNum immediately · Do not wait for AI analysis.'
                : null,
          ),
        );
        return;
      }

      final lower = text.toLowerCase();
      if (lower.contains('chest pain') ||
          lower.contains('suicid') ||
          lower.contains('stroke')) {
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: 'PHA Safety Guard · Emergency Alert',
            text:
                'I detected potential acute emergency symptoms. Please seek immediate medical attention or call your local emergency number right away.',
            a2uiCardType: 'emergency',
            a2uiTitle:
                'Emergency Escalation (${widget.region.label})',
            a2uiSubtitle:
                'Tap to call ${widget.region.emergencyNumber} immediately · Do not wait for AI analysis.',
          ),
        );
      } else if (lower.contains('lipid') || lower.contains('lab')) {
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: 'Lab & Biomarker Specialist',
            text:
                'From your latest lab report: LDL-C is 108 mg/dL (down 12 mg/dL over 6 months), HDL-C is 56 mg/dL, and Triglycerides are 114 mg/dL. '
                'Would you like to save this lab panel to your Health Record?',
            a2uiCardType: 'fhir_confirm',
            a2uiTitle: 'Save to Health Record',
            a2uiSubtitle:
                'Lipid Panel · Pending your confirmation',
          ),
        );
      } else if (lower.contains('supplement') || lower.contains('med')) {
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: 'Medication Safety Specialist',
            text:
                'Checked your active medications: Vitamin D3 (2000 IU) + Omega-3 + Atorvastatin 10 mg show no major interactions. '
                'Personal note: avoid Vitamin D3 after 6 PM to protect sleep latency.',
          ),
        );
      } else {
        _messages.add(
          ChatMessage(
            isUser: false,
            agentBadge: 'Data Science + Domain Expert + Health Coach',
            text:
                'Based on your 7-day rolling baseline (HRV 58 ms, Sleep 7h 42m, 1,240 kcal logged), you are well-recovered for moderate strength or Zone 2 cardio today. '
                'Aim for 110g protein and wind down by 22:15.',
          ),
        );
      }
    });
  }

  Future<void> _handleVoiceInput() async {
    if (_isListening) {
      setState(() => _isListening = false);
      return;
    }
    setState(() => _isListening = true);
    await startBrowserVoiceInput(
      onTranscript: (transcript) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _controller.text = transcript;
        });
        _handleSend();
      },
      onError: () {
        if (!mounted) return;
        setState(() => _isListening = false);
        _handleSend('How is my recovery and sleep today?');
      },
    );
  }

  Future<void> _handleAttachRecord() async {
    final picked = await showUploadSourceSheet(context, ref);
    if (picked == null || !mounted) return;
    final region = ref.read(regionConfigProvider);
    final draft = ref.read(healthRecordsProvider.notifier).createSampleDraft(
          sourceType: picked.sourceType,
          region: region,
          fileName: picked.fileName,
        );
    setState(() {
      _pendingAttachmentDraft = draft;
      _messages.add(
        ChatMessage(
          isUser: true,
          text: '📎 Uploaded: ${picked.fileName}',
        ),
      );
      _messages.add(
        ChatMessage(
          isUser: false,
          agentBadge: 'FHIR Ingestion Specialist',
          text:
              'Extracted ${draft.items.length} structured biomarkers from ${picked.fileName}. '
              'Review and confirm to save into your FHIR Health Record.',
          a2uiCardType: 'fhir_confirm',
          a2uiTitle: 'Review & Save to Health Record',
          a2uiSubtitle:
              '${draft.documentTitle} · ${draft.items.length} Observations (${region.lipidUnit})',
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(
      shellNavigationProvider.select((s) => s.pendingAskAiPrompt),
      (prev, next) {
        if (next != null && next.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref.read(shellNavigationProvider.notifier).clearPendingPrompt();
            _handleSend(next);
          });
        }
      },
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (widget.elderMode) ...[
          _ElderCallBanner(onCall: () => widget.onOpenVideoAi(0)),
          const SizedBox(height: 12),
        ],
        _HeroGreetingCard(
          onVideoConsult: () => widget.onOpenVideoAi(0),
          onScanMeds: () => widget.onOpenVideoAi(1),
          onLabReport: () => widget.onOpenVideoAi(2),
          onFamilyCare: () => _handleSend(
            "Check my child's mild fever of 38.2°C and advise next steps.",
          ),
        ),
        const SizedBox(height: 12),
        _StateBusStrip(),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'MEDICAL Q&A · PHA HEALTH AI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: PhaColors.textMuted,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(_resetConversation);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Started a fresh health Q&A topic'),
                    duration: Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.refresh, size: 15),
              label: const Text('New Topic'),
              style: TextButton.styleFrom(
                foregroundColor: PhaColors.accentBlue,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ..._messages.map((m) => _ChatBubble(
              message: m,
              emergencyNumber: widget.region.emergencyNumber,
              onAskHumanDoctor: widget.onOpenCareTab,
              onOpenSleepTab: widget.onOpenSleepTab,
              onConfirmFhir: () async {
                final draft = _pendingAttachmentDraft ??
                    ref.read(healthRecordsProvider.notifier).createSampleDraft(
                          sourceType: UploadSourceType.pdfOrFile,
                          region: ref.read(regionConfigProvider),
                          fileName: 'lipid_panel_chat.pdf',
                        );
                final saved = await showFhirReviewSheet(
                  context,
                  initialDraft: draft,
                );
                if (saved != null && mounted) {
                  setState(() => m.fhirSaved = true);
                }
              },
            )),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _PromptChip(
                label: '🧪 Interpret Lipid Panel',
                onTap: () => _handleSend('Interpret Lipid Panel'),
              ),
              _PromptChip(
                label: '🩺 3-Day Dry Cough',
                onTap: () => _handleSend('I have a 3-day dry cough'),
              ),
              _PromptChip(
                label: '💊 Supplement Interaction',
                onTap: () => _handleSend('Check my supplement interactions'),
              ),
              _PromptChip(
                label: '🥗 Weight-Loss Plan',
                onTap: () => _handleSend('Review my weight-loss plan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ComposerBar(
          controller: _controller,
          isListening: _isListening,
          onAttachTap: _handleAttachRecord,
          onVoiceTap: _handleVoiceInput,
          onSend: () => _handleSend(),
        ),
        const SizedBox(height: 10),
        const Text(
          'Protected by PHA Safety Guard. AI guidance is for reference only and is not a substitute for professional medical diagnosis or treatment.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: PhaColors.textMuted),
        ),
      ],
    );
  }
}

class _ElderCallBanner extends StatelessWidget {
  const _ElderCallBanner({required this.onCall});
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: PhaColors.brandGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Direct Video Health Call',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Speak naturally or show your medicine bottle',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onCall,
              icon: const Icon(Icons.videocam),
              label: const Text('Tap to Call PHA Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: PhaColors.skyBlue,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGreetingCard extends StatelessWidget {
  const _HeroGreetingCard({
    required this.onVideoConsult,
    required this.onScanMeds,
    required this.onLabReport,
    required this.onFamilyCare,
  });

  final VoidCallback onVideoConsult;
  final VoidCallback onScanMeds;
  final VoidCallback onLabReport;
  final VoidCallback onFamilyCare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: PhaColors.brandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: PhaColors.skyBlue.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '✨ PHA Orchestrator · Good Morning',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'How are you feeling today?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Wearables synced · Resting HR 64 bpm · Sleep 7h 42m',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HealthScoreSubscreen(),
                  ),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        '88',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Health Score',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _QuickActionTile(
                icon: Icons.videocam_outlined,
                label: 'Video\nConsult',
                onTap: onVideoConsult,
              ),
              const SizedBox(width: 8),
              _QuickActionTile(
                icon: Icons.medication_outlined,
                label: 'Scan\nMeds',
                onTap: onScanMeds,
              ),
              const SizedBox(width: 8),
              _QuickActionTile(
                icon: Icons.science_outlined,
                label: 'Lab\nReport',
                onTap: onLabReport,
              ),
              const SizedBox(width: 8),
              _QuickActionTile(
                icon: Icons.family_restroom_outlined,
                label: 'Family\nCare',
                onTap: onFamilyCare,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StateBusStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _stateChip('Recovery: 88', PhaColors.emeraldBg, PhaColors.emeraldText),
          const SizedBox(width: 6),
          _stateChip('Stress: Low', PhaColors.emeraldBg, PhaColors.emeraldText),
          const SizedBox(width: 6),
          _stateChip('Records: Synced', PhaColors.pastelBlueBg, PhaColors.deepBlue),
          const SizedBox(width: 6),
          _stateChip('Memory: Active', PhaColors.surfaceMuted, PhaColors.textSecondary),
        ],
      ),
    );
  }

  Widget _stateChip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhaColors.border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.emergencyNumber,
    required this.onAskHumanDoctor,
    required this.onOpenSleepTab,
    required this.onConfirmFhir,
  });

  final ChatMessage message;
  final String emergencyNumber;
  final VoidCallback onAskHumanDoctor;
  final VoidCallback onOpenSleepTab;
  final VoidCallback onConfirmFhir;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: PhaColors.accentBlue,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            message.text,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10, right: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PhaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PhaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.agentBadge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: PhaColors.pastelBlueBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                message.agentBadge!,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: PhaColors.deepBlue,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            message.text,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: PhaColors.textPrimary,
            ),
          ),
          if (message.a2uiCardType != null) ...[
            const SizedBox(height: 10),
            PhaA2uiSurfaceWidget(
              messages: switch (message.a2uiCardType) {
                'fhir_confirm' => PhaA2uiPayloads.fhirConfirmSurface(
                    title: message.a2uiTitle ?? '',
                    subtitle: message.a2uiSubtitle ?? '',
                    saved: message.fhirSaved,
                  ),
                'emergency' => PhaA2uiPayloads.emergencySurface(
                    title: message.a2uiTitle ?? '',
                    subtitle: message.a2uiSubtitle ?? '',
                    emergencyNumber: emergencyNumber,
                  ),
                _ => PhaA2uiPayloads.sleepRecoverySurface(
                    title: message.a2uiTitle ?? '',
                    subtitle: message.a2uiSubtitle ?? '',
                  ),
              },
              onAction: (actionName) {
                if (actionName == 'confirm_fhir_save') {
                  onConfirmFhir();
                } else if (actionName == 'open_sleep_tab') {
                  onOpenSleepTab();
                } else if (actionName == 'call_emergency') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Emergency Escalation: Dialing $emergencyNumber...',
                      ),
                      backgroundColor: PhaColors.crimson,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: PhaColors.emeraldBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Safety Verified',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.emeraldText,
                  ),
                ),
              ),
              TextButton(
                onPressed: onAskHumanDoctor,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 26),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Ask Human Doctor →',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.accentBlue,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(label),
        onPressed: onTap,
        backgroundColor: PhaColors.card,
        side: const BorderSide(color: PhaColors.border),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: PhaColors.textPrimary,
        ),
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.isListening,
    required this.onAttachTap,
    required this.onVoiceTap,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isListening;
  final VoidCallback onAttachTap;
  final VoidCallback onVoiceTap;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: PhaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PhaColors.border),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Attach medical record',
            child: IconButton(
              onPressed: onAttachTap,
              icon: const Icon(Icons.attach_file_rounded, size: 20),
              color: PhaColors.accentBlue,
              tooltip: 'Upload medical record',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ),
          TextButton.icon(
            onPressed: onVoiceTap,
            icon: Icon(
              isListening ? Icons.mic : Icons.mic_none_outlined,
              size: 17,
            ),
            label: Text(isListening ? 'Listening' : 'Voice'),
            style: TextButton.styleFrom(
              foregroundColor:
                  isListening ? PhaColors.crimson : PhaColors.accentBlue,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Ask PHA...',
                hintStyle: TextStyle(fontSize: 13, color: PhaColors.textMuted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          IconButton(
            onPressed: onSend,
            icon: const Icon(Icons.send_rounded),
            color: PhaColors.accentBlue,
          ),
        ],
      ),
    );
  }
}
