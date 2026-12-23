import 'package:flutter/material.dart';

import '../models/health_data.dart';
import '../services/health_service.dart';
import '../services/health_service_factory.dart';
import 'smartwatch_brand_guide_screen.dart';

class SmartwatchScreen extends StatefulWidget {
  const SmartwatchScreen({super.key});

  @override
  State<SmartwatchScreen> createState() => _SmartwatchScreenState();
}

class _SmartwatchScreenState extends State<SmartwatchScreen> {
  final HealthService _healthService = createHealthService();

  HealthData? _healthData;
  bool _isLoading = false;
  bool _hasSynced = false;

  String _statusMessage = 'No smartwatch data synced yet.';

  static const Color green = Color(0xFF16865B);

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return 'Time unavailable';

    final localTime = dateTime.toLocal();
    final hour = localTime.hour;
    final minute = localTime.minute.toString().padLeft(2, '0');

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:$minute $period';
  }

  Future<void> _connectAndSync() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Checking health permissions...';
    });

    try {
      final permissionGranted = await _healthService.requestPermissions();

      if (!mounted) return;

      if (!permissionGranted) {
        setState(() {
          _statusMessage =
              'Health permissions were not granted. '
              'Please allow access and try again.';
          _hasSynced = false;
          _healthData = null;
        });
        return;
      }

      setState(() {
        _statusMessage = 'Syncing health information...';
      });

      final data = await _healthService.fetchToday();

      if (!mounted) return;

      setState(() {
        _healthData = data;
        _hasSynced = true;

        final hasData =
            (data.steps ?? 0) > 0 ||
            data.heartRate != null ||
            data.calories != null ||
            data.distanceKm != null ||
            data.sleepHours != null;

        _statusMessage = hasData
            ? 'Health data synced successfully.'
            : 'No smartwatch health data found. '
                  'Check your companion app and Health Connect sharing.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _statusMessage = 'Unable to sync health data. Please try again.';
        _hasSynced = false;
        _healthData = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildBrandGuideCard() {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: const CircleAvatar(
          backgroundColor: Color(0x1A16865B),
          child: Icon(Icons.watch, color: green),
        ),
        title: const Text(
          'Choose Your Smartwatch Brand',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('View setup instructions for different brands'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const SmartwatchBrandGuideScreen(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetric(
    String title,
    String value,
    String unit,
    IconData icon, {
    String? subtitle,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: green.withValues(alpha: 0.12),
              child: Icon(icon, color: green),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$value $unit',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceInformation() {
    final sources = _healthData?.sourceNames ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.apps, color: green),
                SizedBox(width: 10),
                Text(
                  'Health Data Sources',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (sources.isEmpty)
              const Text('No contributing source apps were found.')
            else
              ...sources.map(
                (source) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: green, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(source)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataMessage() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.watch_off_outlined, size: 52, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              'No Smartwatch Data Available',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Connect your smartwatch using its official '
              'companion app and enable Health Connect data '
              'sharing. Then sync again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasHealthData =
        _healthData != null &&
        ((_healthData!.steps ?? 0) > 0 ||
            _healthData!.heartRate != null ||
            _healthData!.calories != null ||
            _healthData!.distanceKm != null ||
            _healthData!.sleepHours != null);

    return Scaffold(
      appBar: AppBar(title: const Text('Smartwatch Connection')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(Icons.watch, size: 55, color: green),
                SizedBox(height: 12),
                Text(
                  'Connect Your Smartwatch',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Connect a compatible smartwatch and '
                  'synchronize your real fitness information.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          _buildBrandGuideCard(),

          const SizedBox(height: 12),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.health_and_safety, color: green),
                      SizedBox(width: 10),
                      Text(
                        'Health Connect',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(_statusMessage),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _connectAndSync,
                      icon: _isLoading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        _isLoading ? 'Please wait...' : 'Connect / Sync Now',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          if (_hasSynced && !hasHealthData) _buildNoDataMessage(),

          if (hasHealthData) ...[
            const Text(
              "Today's Fitness Data",
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            _buildMetric(
              'Steps',
              '${_healthData!.steps ?? 0}',
              'steps',
              Icons.directions_walk,
            ),

            _buildMetric(
              'Heart Rate',
              _healthData!.heartRate?.toStringAsFixed(0) ?? '--',
              'BPM',
              Icons.favorite,
              subtitle: _healthData!.heartRateRecordedAt != null
                  ? 'Recorded at ${_formatTime(_healthData!.heartRateRecordedAt)}'
                  : 'Recording time unavailable',
            ),

            _buildMetric(
              'Calories',
              _healthData!.calories?.toStringAsFixed(0) ?? '--',
              'kcal',
              Icons.local_fire_department,
            ),

            _buildMetric(
              'Distance',
              _healthData!.distanceKm?.toStringAsFixed(2) ?? '--',
              'km',
              Icons.route,
            ),

            _buildMetric(
              'Sleep',
              _healthData!.sleepHours?.toStringAsFixed(1) ?? '--',
              'hours',
              Icons.bedtime,
            ),

            const SizedBox(height: 12),

            _buildSourceInformation(),

            if (_healthData!.lastUpdated != null) ...[
              const SizedBox(height: 12),
              Text(
                'Last synced: ${_formatTime(_healthData!.lastUpdated)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ],

          const SizedBox(height: 20),

          const Text(
            'Note: Heart rate shows the latest reading recorded '
            'in Health Connect, not a live measurement. This app '
            'cannot confirm Bluetooth pairing or determine whether '
            'a watch is physically connected. Available information '
            'depends on your watch and companion app.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
