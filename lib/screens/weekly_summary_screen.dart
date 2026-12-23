import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/daily_history.dart';
import '../services/history_service.dart';

class WeeklySummaryScreen extends StatefulWidget {
  const WeeklySummaryScreen({super.key});

  @override
  State<WeeklySummaryScreen> createState() => _WeeklySummaryScreenState();
}

class _WeeklySummaryScreenState extends State<WeeklySummaryScreen> {
  final HistoryService _historyService = HistoryService();

  List<DailyHistory> _weeklyHistory = [];
  bool _isLoading = true;

  static const Color _green = Color(0xFF16865B);
  static const Color _darkGreen = Color(0xFF0D6042);

  @override
  void initState() {
    super.initState();
    _loadWeeklyHistory();
  }

  Future<void> _loadWeeklyHistory() async {
    try {
      final history = await _historyService.getHistory();

      final today = DateTime.now();
      final endDate = DateTime(today.year, today.month, today.day);
      final startDate = endDate.subtract(const Duration(days: 6));

      final weeklyRecords = history.where((record) {
        final date = DateTime.tryParse(record.date);
        if (date == null) return false;

        final recordDate = DateTime(date.year, date.month, date.day);

        return !recordDate.isBefore(startDate) && !recordDate.isAfter(endDate);
      }).toList();

      if (!mounted) return;

      setState(() {
        _weeklyHistory = weeklyRecords;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load weekly fitness data.')),
      );
    }
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    await _loadWeeklyHistory();
  }

  int get _totalSteps {
    return _weeklyHistory.fold(0, (total, record) => total + record.steps);
  }

  double get _totalDistance {
    return _weeklyHistory.fold(
      0.0,
      (total, record) => total + (record.distanceKm ?? 0.0),
    );
  }

  double get _totalCalories {
    return _weeklyHistory.fold(
      0.0,
      (total, record) => total + (record.calories ?? 0.0),
    );
  }

  double get _averageHeartRate {
    final records = _weeklyHistory
        .where((record) => record.heartRate != null)
        .toList();

    if (records.isEmpty) return 0;

    final total = records.fold<double>(
      0,
      (sum, record) => sum + record.heartRate!,
    );

    return total / records.length;
  }

  double get _averageSleep {
    final records = _weeklyHistory
        .where((record) => record.sleepHours != null)
        .toList();

    if (records.isEmpty) return 0;

    final total = records.fold<double>(
      0,
      (sum, record) => sum + record.sleepHours!,
    );

    return total / records.length;
  }

  double get _averageSteps {
    if (_weeklyHistory.isEmpty) return 0;
    return _totalSteps / _weeklyHistory.length;
  }

  DailyHistory? get _bestDay {
    if (_weeklyHistory.isEmpty) return null;

    return _weeklyHistory.reduce((a, b) => a.steps >= b.steps ? a : b);
  }

  String _formatDate(String date) {
    final parsed = DateTime.tryParse(date);

    if (parsed == null) return date;

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  Map<DateTime, int> _getDailySteps() {
    final today = DateTime.now();
    final dailySteps = <DateTime, int>{};

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: i));

      dailySteps[date] = 0;
    }

    for (final record in _weeklyHistory) {
      final date = DateTime.tryParse(record.date);
      if (date == null) continue;

      final key = DateTime(date.year, date.month, date.day);

      if (dailySteps.containsKey(key)) {
        dailySteps[key] = record.steps;
      }
    }

    return dailySteps;
  }

  Widget _buildStepsChart() {
    final dailySteps = _getDailySteps();
    final values = dailySteps.values.toList();

    final maxSteps = values.fold<int>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );

    final chartMax = maxSteps == 0
        ? 1000.0
        : ((maxSteps / 1000).ceil() * 1000).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Steps',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              'Your activity over the last 7 days',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  maxY: chartMax,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toInt()} steps',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value >= 1000
                                ? '${(value / 1000).toStringAsFixed(0)}k'
                                : value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 || index >= 7) {
                            return const SizedBox.shrink();
                          }

                          final date = dailySteps.keys.elementAt(index);

                          const weekdays = [
                            'Mon',
                            'Tue',
                            'Wed',
                            'Thu',
                            'Fri',
                            'Sat',
                            'Sun',
                          ];

                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              weekdays[date.weekday - 1],
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: chartMax / 4,
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(
                    7,
                    (index) => BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: values[index].toDouble(),
                          width: 17,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          color: _green,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_green, _darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_month, color: Colors.white, size: 25),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'YOUR WEEKLY FITNESS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$_totalSteps',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Total steps this week',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _headerMetric(
                  Icons.route,
                  '${_totalDistance.toStringAsFixed(1)} km',
                  'Distance',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _headerMetric(
                  Icons.local_fire_department,
                  '${_totalCalories.toStringAsFixed(0)} kcal',
                  'Calories',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerMetric(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 9),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBestDayCard() {
    final bestDay = _bestDay;

    if (bestDay == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 25,
              backgroundColor: Color(0xFFFFF3D6),
              child: Icon(Icons.emoji_events, color: Colors.orange, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Best Day',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(bestDay.date),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${bestDay.steps}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: _green,
                  ),
                ),
                const Text('steps', style: TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_chart_outlined,
              size: 75,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 18),
            const Text(
              'No Weekly Data Yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your fitness summary will appear here as your daily activity is recorded.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _refreshData,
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
        title: const Text('Weekly Summary'),
        actions: [
          IconButton(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _weeklyHistory.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _refreshData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 20),
                  const Text(
                    'Weekly Activity',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildStepsChart(),
                  const SizedBox(height: 12),
                  const Text(
                    'Fitness Statistics',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.0,
                    children: [
                      _metricCard(
                        'Average Daily Steps',
                        _averageSteps.toStringAsFixed(0),
                        Icons.trending_up,
                        Colors.green,
                      ),
                      _metricCard(
                        'Total Distance',
                        '${_totalDistance.toStringAsFixed(2)} km',
                        Icons.route,
                        Colors.blue,
                      ),
                      _metricCard(
                        'Total Calories',
                        '${_totalCalories.toStringAsFixed(0)} kcal',
                        Icons.local_fire_department,
                        Colors.deepOrange,
                      ),
                      _metricCard(
                        'Average Heart Rate',
                        _averageHeartRate == 0
                            ? '--'
                            : '${_averageHeartRate.toStringAsFixed(0)} BPM',
                        Icons.favorite,
                        Colors.red,
                      ),
                      _metricCard(
                        'Average Sleep',
                        _averageSleep == 0
                            ? '--'
                            : '${_averageSleep.toStringAsFixed(1)} hrs',
                        Icons.bedtime,
                        Colors.indigo,
                      ),
                      _metricCard(
                        'Recorded Days',
                        '${_weeklyHistory.length}/7',
                        Icons.calendar_today,
                        Colors.purple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Weekly Achievement',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  _buildBestDayCard(),
                ],
              ),
            ),
    );
  }
}
