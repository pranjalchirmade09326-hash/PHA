import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pha_models.dart';

/// Region-specific clinical formatting & health-record integration config.
class RegionConfig {
  const RegionConfig({
    required this.region,
    required this.usesMmolL,
    required this.syncChipLabel,
    required this.syncChipSource,
  });

  final PhaRegion region;
  final bool usesMmolL;
  final String syncChipLabel;
  final String syncChipSource;

  String get code => region.code;
  String get label => region.label;
  String get emergencyNumber => region.emergencyNumber;
  String get lipidUnit => usesMmolL ? 'mmol/L' : 'mg/dL';
  String get glucoseUnit => usesMmolL ? 'mmol/L' : 'mg/dL';

  factory RegionConfig.fromRegion(PhaRegion region) {
    switch (region) {
      case PhaRegion.inAbha:
        return RegionConfig(
          region: region,
          usesMmolL: false,
          syncChipLabel: 'Import via ABHA Health ID (ABDM)',
          syncChipSource: 'ABHA / ABDM HIE',
        );
      case PhaRegion.usGlobal:
        return RegionConfig(
          region: region,
          usesMmolL: false,
          syncChipLabel: 'Connect MyChart / Apple Health Records',
          syncChipSource: 'MyChart / Apple Health',
        );
      case PhaRegion.ukNhs:
        return RegionConfig(
          region: region,
          usesMmolL: true,
          syncChipLabel: 'Connect NHS App Records',
          syncChipSource: 'NHS App GP Connect',
        );
      case PhaRegion.euEhic:
        return RegionConfig(
          region: region,
          usesMmolL: true,
          syncChipLabel: 'Import EU Patient Summary (FHIR/PDF)',
          syncChipSource: 'EU Patient Summary',
        );
    }
  }

  /// Converts cholesterol mg/dL -> mmol/L (factor 0.02586) when region uses mmol/L.
  String formatCholesterol(double mgDl) {
    if (!usesMmolL) return mgDl.round().toString();
    return (mgDl * 0.02586).toStringAsFixed(2);
  }

  /// Converts triglycerides mg/dL -> mmol/L (factor 0.01129) when region uses mmol/L.
  String formatTriglyceride(double mgDl) {
    if (!usesMmolL) return mgDl.round().toString();
    return (mgDl * 0.01129).toStringAsFixed(2);
  }

  /// Converts glucose mg/dL -> mmol/L (factor 0.0555) when region uses mmol/L.
  String formatGlucose(double mgDl) {
    if (!usesMmolL) return mgDl.round().toString();
    return (mgDl * 0.0555).toStringAsFixed(1);
  }
}

class RegionConfigNotifier extends Notifier<RegionConfig> {
  @override
  RegionConfig build() => RegionConfig.fromRegion(PhaRegion.usGlobal);

  void selectRegion(PhaRegion region) {
    state = RegionConfig.fromRegion(region);
  }

  void cycleRegion() {
    const values = PhaRegion.values;
    final next = values[(state.region.index + 1) % values.length];
    state = RegionConfig.fromRegion(next);
  }
}

final regionConfigProvider =
    NotifierProvider<RegionConfigNotifier, RegionConfig>(
  RegionConfigNotifier.new,
);

class ElderModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void set(bool value) => state = value;
}

final elderModeProvider = NotifierProvider<ElderModeNotifier, bool>(
  ElderModeNotifier.new,
);

/// Cross-tab shell navigation & pending AI prompt handoff.
class ShellNavState {
  const ShellNavState({
    this.tabIndex = 0,
    this.managerSubTab = 0,
    this.careSubTab = 0,
    this.pendingAskAiPrompt,
  });

  final int tabIndex;
  final int managerSubTab;
  final int careSubTab;
  final String? pendingAskAiPrompt;

  ShellNavState copyWith({
    int? tabIndex,
    int? managerSubTab,
    int? careSubTab,
    String? pendingAskAiPrompt,
    bool clearPendingPrompt = false,
  }) {
    return ShellNavState(
      tabIndex: tabIndex ?? this.tabIndex,
      managerSubTab: managerSubTab ?? this.managerSubTab,
      careSubTab: careSubTab ?? this.careSubTab,
      pendingAskAiPrompt: clearPendingPrompt
          ? null
          : (pendingAskAiPrompt ?? this.pendingAskAiPrompt),
    );
  }
}

class ShellNavigationNotifier extends Notifier<ShellNavState> {
  @override
  ShellNavState build() => const ShellNavState();

  void setTab(int index) {
    state = state.copyWith(tabIndex: index);
  }

  void setCareSubTab(int subTab) {
    state = state.copyWith(tabIndex: 3, careSubTab: subTab);
  }

  void openRecordsVault() {
    state = state.copyWith(tabIndex: 3, careSubTab: 0);
  }

  void openSleepTab() {
    state = state.copyWith(tabIndex: 1, managerSubTab: 2);
  }

  void askAiAboutPrompt(String prompt) {
    state = state.copyWith(tabIndex: 0, pendingAskAiPrompt: prompt);
  }

  void clearPendingPrompt() {
    state = state.copyWith(clearPendingPrompt: true);
  }
}

final shellNavigationProvider =
    NotifierProvider<ShellNavigationNotifier, ShellNavState>(
  ShellNavigationNotifier.new,
);
