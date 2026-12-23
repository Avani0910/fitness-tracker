import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/daily_history.dart';
import '../services/history_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final HistoryService _historyService = HistoryService();

  List<DailyHistory> _history = [];
  bool _loading = true;
  bool _weekly = true;

  Color get _green => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final records = await _historyService.getHistory();

    if (!mounted) return;

    setState(() {
      _history = records;
      _loading = false;
    });
  }

  List<DailyHistory> get _records {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: _weekly ? 6 : 29));

    final filtered = _history.where((record) {
      final date = DateTime.tryParse(record.date);
      return date != null && !date.isBefore(start) && !date.isAfter(now);
    }).toList();

    filtered.sort((a, b) => a.date.compareTo(b.date));
    return filtered;
  }

  double _value(DailyHistory record, String metric) {
    switch (metric) {
      case 'Steps':
        return record.steps.toDouble();
      case 'Calories':
        return record.calories ?? 0;
      case 'Distance':
        return record.distanceKm ?? 0;
      case 'Sleep':
        return record.sleepHours ?? 0;
      default:
        return record.waterIntake.toDouble();
    }
  }

  Color _metricColor(String metric) {
    switch (metric) {
      case 'Steps':
        return Colors.blue;
      case 'Calories':
        return Colors.deepOrange;
      case 'Distance':
        return _green;
      case 'Sleep':
        return Colors.deepPurple;
      default:
        return Colors.cyan;
    }
  }

  IconData _metricIcon(String metric) {
    switch (metric) {
      case 'Steps':
        return Icons.directions_walk_rounded;
      case 'Calories':
        return Icons.local_fire_department_rounded;
      case 'Distance':
        return Icons.route_rounded;
      case 'Sleep':
        return Icons.bedtime_rounded;
      default:
        return Icons.water_drop_rounded;
    }
  }

  String _unit(String metric) {
    switch (metric) {
      case 'Steps':
        return 'steps';
      case 'Calories':
        return 'kcal';
      case 'Distance':
        return 'km';
      case 'Sleep':
        return 'hours';
      default:
        return 'ml';
    }
  }

  double _average(String metric) {
    final records = _records;
    if (records.isEmpty) return 0;

    final total = records.fold<double>(
      0,
      (sum, record) => sum + _value(record, metric),
    );

    return total / records.length;
  }

  double _total(String metric) {
    return _records.fold<double>(
      0,
      (sum, record) => sum + _value(record, metric),
    );
  }

  Widget _chart(String metric, Color color) {
    final records = _records;

    if (records.isEmpty) {
      return SizedBox(
        height: 190,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.insert_chart_outlined_rounded,
                size: 38,
                color: color.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
              const Text('No history data available yet.'),
            ],
          ),
        ),
      );
    }

    final spots = records.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), _value(entry.value, metric));
    }).toList();

    final maxValue = spots.fold<double>(
      0,
      (previous, spot) => spot.y > previous ? spot.y : previous,
    );

    final chartMax = maxValue > 0 ? maxValue * 1.2 : 10.0;

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: records.length > 1 ? (records.length - 1).toDouble() : 1,
          minY: 0,
          maxY: chartMax,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: chartMax / 4,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: Theme.of(
                  context,
                ).colorScheme.outlineVariant.withValues(alpha: 0.5),
                strokeWidth: 0.8,
              );
            },
          ),
          borderData: FlBorderData(show: false),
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
                reservedSize: 43,
                interval: chartMax / 4,
                getTitlesWidget: (value, meta) {
                  return Text(
                    value >= 1000
                        ? '${(value / 1000).toStringAsFixed(1)}k'
                        : value.toStringAsFixed(0),
                    style: TextStyle(
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: records.length > 10
                    ? (records.length / 5).ceilToDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();

                  if (index < 0 || index >= records.length) {
                    return const SizedBox.shrink();
                  }

                  final date = DateTime.parse(records[index].date);

                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${date.day}/${date.month}',
                      style: TextStyle(
                        fontSize: 9,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: records.length <= 10,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 3.5,
                    color: color,
                    strokeWidth: 1.5,
                    strokeColor: Theme.of(context).colorScheme.surface,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.22),
                    color.withValues(alpha: 0.01),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String metric) {
    final color = _metricColor(metric);
    final average = _average(metric);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(_metricIcon(metric), color: color, size: 20),
                ),
                const Spacer(),
                Icon(Icons.trending_up_rounded, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                average.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _unit(metric),
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              metric,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricSection(String metric) {
    final color = _metricColor(metric);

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
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_metricIcon(metric), color: color, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        metric,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Daily ${_unit(metric).toLowerCase()}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Avg ${_average(metric).toStringAsFixed(1)}',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _chart(metric, color),
          ],
        ),
      ),
    );
  }

  Widget _periodSelector() {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment<bool>(
          value: true,
          label: Text('Weekly'),
          icon: Icon(Icons.calendar_view_week_rounded),
        ),
        ButtonSegment<bool>(
          value: false,
          label: Text('Monthly'),
          icon: Icon(Icons.calendar_month_rounded),
        ),
      ],
      selected: {_weekly},
      onSelectionChanged: (selection) {
        setState(() {
          _weekly = selection.first;
        });
      },
      showSelectedIcon: false,
    );
  }

  Widget _overviewHeader() {
    final records = _records;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: _green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(Icons.insights_rounded, color: _green, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _weekly ? 'Weekly Overview' : 'Monthly Overview',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${records.length} recorded days in this period',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyPeriodMessage() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(Icons.insert_chart_outlined_rounded, color: _green, size: 42),
            const SizedBox(height: 10),
            const Text(
              'No Records for This Period',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'Sync your health data to start building your fitness analytics.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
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
        title: const Text('Fitness Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 25),
                children: [
                  _periodSelector(),
                  const SizedBox(height: 14),
                  _overviewHeader(),
                  const SizedBox(height: 20),
                  const Text(
                    'Average Activity',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 11,
                    mainAxisSpacing: 11,
                    childAspectRatio: 1.0,
                    children: [
                      _summaryCard('Steps'),
                      _summaryCard('Calories'),
                      _summaryCard('Distance'),
                      _summaryCard('Sleep'),
                      _summaryCard('Water'),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Activity Trends',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (_records.isEmpty)
                    _emptyPeriodMessage()
                  else ...[
                    _metricSection('Steps'),
                    _metricSection('Calories'),
                    _metricSection('Distance'),
                    _metricSection('Sleep'),
                    _metricSection('Water'),
                  ],
                  const SizedBox(height: 8),
                  if (_records.isNotEmpty)
                    Text(
                      'Total recorded steps: ${_total('Steps').toStringAsFixed(0)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
