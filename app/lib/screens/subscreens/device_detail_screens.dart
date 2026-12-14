import 'package:flutter/material.dart';
import '../../models/pha_models.dart';
import '../../theme/pha_theme.dart';
import '../../widgets/pha_charts.dart';

class DeviceDetailSubscreen extends StatefulWidget {
  const DeviceDetailSubscreen({super.key, required this.device});

  final WearableDevice device;

  @override
  State<DeviceDetailSubscreen> createState() => _DeviceDetailSubscreenState();
}

class _DeviceDetailSubscreenState extends State<DeviceDetailSubscreen> {
  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.name),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: d.connected
                        ? PhaColors.pastelBlueBg
                        : PhaColors.surfaceMuted,
                    child: Icon(
                      d.icon,
                      size: 26,
                      color: d.connected
                          ? PhaColors.accentBlue
                          : PhaColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          d.category,
                          style: const TextStyle(
                            fontSize: 12,
                            color: PhaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          d.connected ? 'Status: Connected · Battery 84%' : 'Status: Disconnected',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: d.connected
                                ? PhaColors.emeraldText
                                : PhaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '24-HOUR SENSOR STREAM',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    d.connected
                        ? (d.reading == 'Disconnected'
                            ? '99% SpO2 · Live Sync'
                            : d.reading)
                        : 'Pair device to stream live readings',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TelemetryAreaChart(
                    values: PhaStaticData.hrSeries,
                    lineColor: d.connected
                        ? PhaColors.accentBlue
                        : PhaColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sync & Calibration',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Sync frequency: Every 15 minutes (Background)\n'
                    '• Firmware: v4.2.1 (Up to date)\n'
                    '• Data Encryption: End-to-End TLS',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: PhaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => d.connected = !d.connected);
                        Navigator.of(context).pop(true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: d.connected
                            ? PhaColors.crimson
                            : PhaColors.accentBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(d.connected ? 'Disconnect Device' : 'Pair & Connect'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
