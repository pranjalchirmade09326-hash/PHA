import 'package:flutter/material.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../models/pha_models.dart';
import '../theme/pha_theme.dart';

void showPhaProfileModal(
  BuildContext context, {
  required PhaRegion currentRegion,
  required ValueChanged<PhaRegion> onSelectRegion,
  VoidCallback? onOpenRecordsVault,
  bool elderMode = false,
  VoidCallback? onToggleElder,
  String? userName,
  String? userEmail,
  bool isGuest = false,
  VoidCallback? onSignOut,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: PhaColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
            const SizedBox(height: 14),
            // Prominent Health Records (FHIR Vault) Shortcut Card
            if (onOpenRecordsVault != null) ...[
              Semantics(
                button: true,
                label: 'Open My Health Records FHIR Vault',
                child: InkWell(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onOpenRecordsVault();
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: PhaColors.brandGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.folder_shared_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My Health Records (FHIR Vault)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Upload labs, prescriptions & review FHIR R4 data',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: PhaColors.accentBlue,
                  child: Text(
                    (userName != null && userName.isNotEmpty)
                        ? userName[0].toUpperCase()
                        : 'PH',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName ?? 'PHA Health ID',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isGuest
                            ? 'Guest Session · Local Preview'
                            : (userEmail ?? 'Personal Health Record · Synced'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: PhaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(
              icon: Icons.public,
              title: 'Active Region & Emergency',
              value:
                  '${currentRegion.label} (Emergency ${currentRegion.emergencyNumber})',
            ),
            const SizedBox(height: 8),
            const _InfoRow(
              icon: Icons.lock_outline,
              title: 'Data Privacy & 3-Plane Separation',
              value:
                  'Encrypted in Transit · Scoped JWT · Zero Raw PHI in Telemetry',
            ),
            const SizedBox(height: 16),
            const Text(
              'Switch Region / Care Standard',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PhaRegion.values.map((r) {
                final selected = r == currentRegion;
                return ChoiceChip(
                  label: Text(r.label),
                  selected: selected,
                  onSelected: (_) {
                    onSelectRegion(r);
                    Navigator.of(ctx).pop();
                  },
                  selectedColor: PhaColors.accentBlue,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : PhaColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (onToggleElder != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Elder Mode (Large Text & Buttons)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                value: elderMode,
                onChanged: (_) {
                  Navigator.of(ctx).pop();
                  onToggleElder();
                },
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OnboardingScreen(initialStep: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: const Text('Setup & Onboarding (Health ID / Records)'),
              ),
            ),
            if (onSignOut != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onSignOut();
                  },
                  icon: Icon(
                    isGuest ? Icons.login_rounded : Icons.logout_rounded,
                    size: 17,
                    color: isGuest ? PhaColors.accentBlue : PhaColors.crimson,
                  ),
                  label: Text(
                    isGuest ? 'Sign In / Create Account' : 'Sign Out',
                    style: TextStyle(
                      color: isGuest ? PhaColors.accentBlue : PhaColors.crimson,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PhaColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: PhaColors.accentBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
