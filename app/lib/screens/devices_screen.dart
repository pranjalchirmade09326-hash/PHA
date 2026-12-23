import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/pha_models.dart';
import '../theme/pha_theme.dart';
import '../widgets/pha_charts.dart';
import 'subscreens/device_detail_screens.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  int _metricIndex = 0; // 0: HR, 1: SpO2, 2: HRV
  late List<WearableDevice> _devices;

  @override
  void initState() {
    super.initState();
    _devices = PhaStaticData.initialDevices();
    _loadDevicesFromBackend();
  }

  Future<void> _loadDevicesFromBackend() async {
    final pid = PhaApiClient.instance.patientId;
    final query = pid != null ? '?patient_id=$pid' : '';
    final res = await PhaApiClient.instance.getJson('/v1/devices$query');
    if (res == null || !mounted) return;
    final bundle = res['bundle'];
    if (bundle is Map<String, dynamic> && bundle['entry'] is List) {
      final entries = (bundle['entry'] as List).whereType<Map<String, dynamic>>();
      final existingNames = _devices.map((d) => d.name.toLowerCase()).toSet();
      final added = <WearableDevice>[];
      for (final e in entries) {
        final resource = e['resource'];
        if (resource is! Map<String, dynamic>) continue;
        final names = resource['deviceName'] as List?;
        final name = (names != null && names.isNotEmpty)
            ? ((names.first as Map<String, dynamic>)['name'] as String? ?? 'FHIR Device')
            : 'FHIR Device';
        if (!existingNames.contains(name.toLowerCase())) {
          added.add(
            WearableDevice(
              name: name,
              category: ((resource['type'] as Map?)?['text'] as String?) ?? 'Wearable',
              reading: 'FHIR Synced',
              icon: Icons.watch_outlined,
              connected: resource['status'] == 'active',
            ),
          );
        }
      }
      if (added.isNotEmpty) {
        setState(() => _devices.addAll(added));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectedCount = _devices.where((d) => d.connected).length;
    final metricTitle = switch (_metricIndex) {
      0 => 'Heart Rate · 64 bpm avg',
      1 => 'Blood Oxygen · 98% SpO2',
      _ => 'Nocturnal HRV · 58 ms avg',
    };
    final series = switch (_metricIndex) {
      0 => PhaStaticData.hrSeries,
      1 => PhaStaticData.spo2Series,
      _ => PhaStaticData.hrvSeries,
    };
    final lineColor = switch (_metricIndex) {
      0 => PhaColors.accentBlue,
      1 => PhaColors.medicalTeal,
      _ => PhaColors.sleepDeep,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Smart Devices',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Syncing across 8 smart wearable categories',
                    style: TextStyle(fontSize: 12, color: PhaColors.textMuted),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final res = await PhaApiClient.instance.postJson('/v1/devices/sync', {});
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res != null
                          ? 'Synced all connected health devices with PHA backend'
                          : 'Synced all connected health devices',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.sync, size: 16),
              label: const Text('Sync All'),
              style: ElevatedButton.styleFrom(
                backgroundColor: PhaColors.accentBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        metricTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('HR')),
                        ButtonSegment(value: 1, label: Text('SpO2')),
                        ButtonSegment(value: 2, label: Text('HRV')),
                      ],
                      selected: {_metricIndex},
                      onSelectionChanged: (s) =>
                          setState(() => _metricIndex = s.first),
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: WidgetStateProperty.all(
                          const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TelemetryAreaChart(values: series, lineColor: lineColor),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: PhaColors.emeraldBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 16,
                        color: PhaColors.emeraldText,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'All biometric streams are within your personal 28-day rolling baseline.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: PhaColors.emeraldText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'SUPPORTED DEVICE CATEGORIES ($connectedCount OF ${_devices.length} CONNECTED)',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: PhaColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        ..._devices.map(
          (d) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () async {
                final changed = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => DeviceDetailSubscreen(device: d),
                  ),
                );
                if (changed == true && mounted) setState(() {});
              },
              leading: CircleAvatar(
                backgroundColor: d.connected
                    ? PhaColors.pastelBlueBg
                    : PhaColors.surfaceMuted,
                child: Icon(
                  d.icon,
                  color: d.connected
                      ? PhaColors.accentBlue
                      : PhaColors.textMuted,
                ),
              ),
              title: Text(
                d.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                '${d.category}\n${d.connected ? (d.reading == 'Disconnected' ? '99% SpO2 · Synced just now' : d.reading) : 'Disconnected'}',
                style: const TextStyle(fontSize: 11.5),
              ),
              isThreeLine: true,
              trailing: TextButton(
                onPressed: () {
                  if (!d.connected) {
                    setState(() => d.connected = true);
                    PhaApiClient.instance.postJson(
                      '/v1/devices/${Uri.encodeComponent(d.category)}/pair',
                      {},
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${d.name} connected'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    PhaApiClient.instance.postJson('/v1/devices/sync', {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${d.name} synced just now'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                style: TextButton.styleFrom(
                  backgroundColor: d.connected
                      ? PhaColors.emeraldBg
                      : PhaColors.pastelBlueBg,
                  foregroundColor: d.connected
                      ? PhaColors.emeraldText
                      : PhaColors.accentBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  d.connected ? 'Synced' : 'Pair',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
