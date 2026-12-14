import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pha_flutter_app/features/health_records/models/health_record_models.dart';
import 'package:pha_flutter_app/features/health_records/providers/health_records_provider.dart';
import 'package:pha_flutter_app/features/health_records/services/record_picker_service.dart';
import 'package:pha_flutter_app/features/health_records/widgets/health_records_vault_view.dart';
import 'package:pha_flutter_app/providers/app_providers.dart';

class _FakeRecordPickerService extends RecordPickerService {
  const _FakeRecordPickerService();

  @override
  Future<PickedRecordFile?> pickFile(UploadSourceType sourceType) async {
    return PickedRecordFile(
      fileName: 'test_lipid_panel.pdf',
      sourceType: sourceType,
      isMockFallback: true,
    );
  }
}

Widget _buildVaultTestApp({
  bool elderMode = false,
  double textScale = 1.0,
  ProviderContainer? container,
}) {
  final overrides = [
    recordPickerServiceProvider.overrideWithValue(
      const _FakeRecordPickerService(),
    ),
    if (elderMode)
      elderModeProvider.overrideWith(() => _FixedElderModeNotifier(true)),
  ];

  final child = MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: const Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: HealthRecordsVaultView(),
      ),
    ),
  );

  if (container != null) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: child),
    );
  }

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(home: child),
  );
}

class _FixedElderModeNotifier extends ElderModeNotifier {
  _FixedElderModeNotifier(this._initial);
  final bool _initial;

  @override
  bool build() => _initial;
}

void main() {
  group('HealthRecordsVaultView', () {
    testWidgets('filters records by category', (WidgetTester tester) async {
      await tester.pumpWidget(_buildVaultTestApp());
      await tester.pumpAndSettle();

      // Seeded records include Lipid Panel (Lab Reports) and Prescription.
      expect(find.text('Lipid Panel (Fasting)'), findsOneWidget);
      expect(find.text('Cardio-Metabolic Prescription'), findsOneWidget);

      // Tap Prescriptions filter chip.
      await tester.tap(find.text('Prescriptions'));
      await tester.pumpAndSettle();

      expect(find.text('Cardio-Metabolic Prescription'), findsOneWidget);
      expect(find.text('Lipid Panel (Fasting)'), findsNothing);

      // Tap Vaccines filter chip.
      await tester.tap(find.text('Vaccines'));
      await tester.pumpAndSettle();

      expect(find.text('Adult Immunization Card'), findsOneWidget);
      expect(find.text('Cardio-Metabolic Prescription'), findsNothing);

      // Tap All filter chip to restore.
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();

      expect(find.text('Lipid Panel (Fasting)'), findsOneWidget);
    });

    testWidgets(
      'opens upload sheet, edits extracted biomarker, and saves to FHIR Vault',
      (WidgetTester tester) async {
        final container = ProviderContainer(
          overrides: [
            recordPickerServiceProvider.overrideWithValue(
              const _FakeRecordPickerService(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(_buildVaultTestApp(container: container));
        await tester.pumpAndSettle();

        final initialCount =
            container.read(healthRecordsProvider).records.length;

        // 1. Open upload source sheet.
        await tester.tap(find.text('+ Upload Past Records'));
        await tester.pumpAndSettle();

        expect(find.text('Upload Past Medical Records'), findsOneWidget);
        expect(find.text('Choose PDF / File'), findsOneWidget);

        // 2. Pick PDF/File -> triggers 1.2s Uploading -> Extracting -> Ready stepper.
        await tester.tap(find.text('Choose PDF / File'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        expect(find.text('FHIR Record Review'), findsOneWidget);
        expect(find.text('Confirm & Save to FHIR Record'), findsOneWidget);

        // 3. Edit an extracted biomarker value (LDL Cholesterol: 112 -> 98).
        final ldlField = find.byKey(const Key('biomarker_value_obs_ldl'));
        await tester.ensureVisible(ldlField);
        await tester.enterText(ldlField, '98');
        await tester.pump();

        // 4. Confirm & Save to FHIR Record.
        await tester.tap(find.text('Confirm & Save to FHIR Record'));
        await tester.pumpAndSettle();

        final updatedState = container.read(healthRecordsProvider);
        expect(updatedState.records.length, initialCount + 1);
        final savedRecord = updatedState.records.first;
        expect(
          savedRecord.items.firstWhere((e) => e.id == 'obs_ldl').value,
          '98',
        );
        expect(savedRecord.status, RecordIngestionStatus.savedToFhir);
        expect(updatedState.lastConfirmWritePayload, isNotNull);
        expect(
          updatedState.lastConfirmWritePayload!['resourceType'],
          'Bundle',
        );
      },
    );

    testWidgets('renders without overflow in Elder Mode at 1.25x scale', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildVaultTestApp(elderMode: true, textScale: 1.25),
      );
      await tester.pumpAndSettle();

      expect(find.text('+ Upload Past Records'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
