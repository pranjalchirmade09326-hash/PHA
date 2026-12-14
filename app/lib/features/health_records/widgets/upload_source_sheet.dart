import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/app_providers.dart';
import '../../../theme/pha_theme.dart';
import '../models/health_record_models.dart';
import '../services/record_picker_service.dart';

/// Opens the upload source picker bottom sheet and returns the picked file
/// (or null if dismissed).
Future<PickedRecordFile?> showUploadSourceSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<PickedRecordFile>(
    context: context,
    isScrollControlled: true,
    backgroundColor: PhaColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _UploadSourceSheet(parentRef: ref),
  );
}

class _UploadSourceSheet extends StatelessWidget {
  const _UploadSourceSheet({required this.parentRef});

  final WidgetRef parentRef;

  Future<void> _select(BuildContext context, UploadSourceType type) async {
    final picker = parentRef.read(recordPickerServiceProvider);
    final picked = await picker.pickFile(type);
    if (context.mounted) {
      Navigator.of(context).pop(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final elderMode = parentRef.watch(elderModeProvider);
    final region = parentRef.watch(regionConfigProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PhaColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'Upload Past Medical Records',
                  style: TextStyle(
                    fontSize: elderMode ? 19 : 17,
                    fontWeight: FontWeight.w800,
                    color: PhaColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'AI extracts biomarkers & medications into FHIR R4 (${region.lipidUnit}) for your review before saving.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: PhaColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              _SourceTile(
                icon: Icons.picture_as_pdf_outlined,
                color: PhaColors.accentBlue,
                bg: PhaColors.pastelBlueBg,
                title: 'Choose PDF / File',
                subtitle: 'Lab report PDFs, discharge summaries, FHIR JSON',
                semanticsLabel: 'Choose PDF or File to upload',
                elderMode: elderMode,
                onTap: () => _select(context, UploadSourceType.pdfOrFile),
              ),
              const SizedBox(height: 10),
              _SourceTile(
                icon: Icons.document_scanner_outlined,
                color: PhaColors.medicalTeal,
                bg: PhaColors.pastelMintBg,
                title: 'Scan Paper Report',
                subtitle: 'Use camera to capture printed lab or Rx sheets',
                semanticsLabel: 'Scan Paper Report with camera',
                elderMode: elderMode,
                onTap: () => _select(context, UploadSourceType.scanPaper),
              ),
              const SizedBox(height: 10),
              _SourceTile(
                icon: Icons.photo_library_outlined,
                color: PhaColors.sleepDeep,
                bg: PhaColors.pastelBlueBg,
                title: 'Photo from Gallery',
                subtitle: 'Select an existing photo or screenshot',
                semanticsLabel: 'Select Photo from Gallery',
                elderMode: elderMode,
                onTap: () => _select(context, UploadSourceType.photoGallery),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.elderMode,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String subtitle;
  final String semanticsLabel;
  final bool elderMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(elderMode ? 16 : 14),
          decoration: BoxDecoration(
            color: PhaColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PhaColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: elderMode ? 22 : 20,
                backgroundColor: bg,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: elderMode ? 15.5 : 14,
                        fontWeight: FontWeight.w700,
                        color: PhaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PhaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: PhaColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
