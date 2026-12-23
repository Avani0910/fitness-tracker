import 'package:flutter/material.dart';

import '../models/daily_history.dart';
import '../services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _historyService = HistoryService();

  List<DailyHistory> _history = [];
  bool _isLoading = true;

  Color get _green => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final records = await _historyService.getHistory();

    if (!mounted) return;

    setState(() {
      _history = records;
      _isLoading = false;
    });
  }

  String _formatDate(String date) {
    final parsedDate = DateTime.tryParse(date);

    if (parsedDate == null) return date;

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[parsedDate.weekday - 1]}, '
        '${parsedDate.day} ${months[parsedDate.month - 1]} '
        '${parsedDate.year}';
  }

  Widget _metricTile({
    required IconData icon,
    required String title,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _waterSection(DailyHistory record) {
    final progress = record.waterGoal > 0
        ? (record.waterIntake / record.waterGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final percentage = record.waterGoal > 0
        ? (record.waterIntake / record.waterGoal * 100).round()
        : 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.water_drop_rounded, color: Colors.blue),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Water Intake',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '$percentage%',
                style: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${record.waterIntake} ml',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Goal: ${record.waterGoal} ml',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.blue.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            record.waterGoal > 0 && record.waterIntake >= record.waterGoal
                ? 'Daily water goal completed!'
                : '${(record.waterGoal - record.waterIntake).clamp(0, record.waterGoal)} ml remaining',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.blue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyCard(DailyHistory record) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 43,
                  width: 43,
                  decoration: BoxDecoration(
                    color: _green.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.calendar_month_rounded,
                    color: _green,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    _formatDate(record.date),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: _green,
                  size: 21,
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,

              // Increased height of metric cards to prevent overflow.
              childAspectRatio: 1.6,

              children: [
                _metricTile(
                  icon: Icons.directions_walk_rounded,
                  title: 'Steps',
                  value: '${record.steps}',
                  unit: 'steps',
                  color: Colors.blue,
                ),
                _metricTile(
                  icon: Icons.favorite_rounded,
                  title: 'Heart Rate',
                  value: record.heartRate?.toStringAsFixed(0) ?? '--',
                  unit: 'BPM',
                  color: Colors.red,
                ),
                _metricTile(
                  icon: Icons.local_fire_department_rounded,
                  title: 'Calories',
                  value: record.calories?.toStringAsFixed(0) ?? '--',
                  unit: 'kcal',
                  color: Colors.deepOrange,
                ),
                _metricTile(
                  icon: Icons.route_rounded,
                  title: 'Distance',
                  value: record.distanceKm?.toStringAsFixed(2) ?? '--',
                  unit: 'km',
                  color: _green,
                ),
                _metricTile(
                  icon: Icons.bedtime_rounded,
                  title: 'Sleep',
                  value: record.sleepHours?.toStringAsFixed(1) ?? '--',
                  unit: 'hours',
                  color: Colors.deepPurple,
                ),
              ],
            ),
            const SizedBox(height: 15),
            _waterSection(record),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 90,
              width: 90,
              decoration: BoxDecoration(
                color: _green.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.history_rounded, color: _green, size: 45),
            ),
            const SizedBox(height: 18),
            const Text(
              'No History Yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your daily fitness records will appear here when health data is saved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fitness History'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _isLoading ? null : _loadHistory,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
          ? _emptyState()
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
                itemCount: _history.length,
                itemBuilder: (context, index) {
                  return _historyCard(_history[index]);
                },
              ),
            ),
    );
  }
}
