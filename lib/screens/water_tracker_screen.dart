import 'package:flutter/material.dart';
import '../models/water_data.dart';
import '../services/water_service.dart';
import '../services/history_service.dart';

class WaterTrackerScreen extends StatefulWidget {
  const WaterTrackerScreen({super.key});

  @override
  State<WaterTrackerScreen> createState() => _WaterTrackerScreenState();
}

class _WaterTrackerScreenState extends State<WaterTrackerScreen> {
  final WaterService _waterService = WaterService();
  final HistoryService _historyService = HistoryService();

  int _waterIntake = 0;
  int _dailyGoal = 2500;
  bool _isLoading = true;
  bool _isAddingWater = false;

  List<WaterData> _history = [];

  @override
  void initState() {
    super.initState();
    _loadWaterData();
  }

  Future<void> _loadWaterData() async {
    try {
      final intake = await _waterService.getTodayIntake();
      final goal = await _waterService.getDailyGoal();
      final history = await _waterService.getHistory();

      if (!mounted) return;

      setState(() {
        _waterIntake = intake;
        _dailyGoal = goal;
        _history = history;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load water history.')),
      );
    }
  }

  Future<void> _addWater(int amount) async {
    if (_isAddingWater) return;

    setState(() => _isAddingWater = true);

    try {
      await _waterService.addWater(amount);

      final intake = await _waterService.getTodayIntake();
      final goal = await _waterService.getDailyGoal();

      await _historyService.updateWaterToday(
        waterIntake: intake,
        waterGoal: goal,
      );

      if (!mounted) return;

      await _loadWaterData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$amount ml of water added!'),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to add water. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isAddingWater = false);
      }
    }
  }

  Future<void> _showGoalDialog() async {
    final controller = TextEditingController(text: _dailyGoal.toString());

    try {
      final newGoal = await showDialog<int>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Daily Water Goal'),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Goal in ml',
                hintText: '2500',
                prefixIcon: Icon(Icons.flag_outlined),
                suffixText: 'ml',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);

                  if (value != null && value > 0 && value <= 10000) {
                    Navigator.of(dialogContext).pop(value);
                  }
                },
                child: const Text('Save Goal'),
              ),
            ],
          );
        },
      );

      if (newGoal == null || !mounted) return;

      await _waterService.saveDailyGoal(newGoal);

      final intake = await _waterService.getTodayIntake();

      await _historyService.updateWaterToday(
        waterIntake: intake,
        waterGoal: newGoal,
      );

      if (!mounted) return;

      await _loadWaterData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily water goal updated!')),
      );
    } finally {
      controller.dispose();
    }
  }

  String _formatDate(String date) {
    try {
      final parts = date.split('-');

      final parsedDate = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );

      final today = DateTime.now();

      if (parsedDate.year == today.year &&
          parsedDate.month == today.month &&
          parsedDate.day == today.day) {
        return 'Today';
      }

      final yesterday = today.subtract(const Duration(days: 1));

      if (parsedDate.year == yesterday.year &&
          parsedDate.month == yesterday.month &&
          parsedDate.day == yesterday.day) {
        return 'Yesterday';
      }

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

      return '${parsedDate.day} ${months[parsedDate.month - 1]} ${parsedDate.year}';
    } catch (e) {
      return date;
    }
  }

  Widget _waterHistoryCard(WaterData record) {
    final goal = record.goalMl > 0 ? record.goalMl : 1;
    final progress = (record.amountMl / goal).clamp(0.0, 1.0);
    final completed = record.amountMl >= record.goalMl;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE3F2FD),
                  child: Icon(Icons.water_drop, color: Colors.blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatDate(record.date),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  completed ? Icons.check_circle : Icons.access_time,
                  color: completed ? Colors.green : Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${record.amountMl} ml',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Goal: ${record.goalMl} ml',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: completed ? Colors.green : Colors.blue,
                backgroundColor: Colors.grey.shade300,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(progress * 100).round()}% completed',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            if (completed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Daily water goal completed!',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _waterButton(int amount) {
    return ElevatedButton.icon(
      onPressed: _isAddingWater ? null : () => _addWater(amount),
      icon: const Icon(Icons.add),
      label: Text('$amount ml'),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 52),
        backgroundColor: const Color(0xFF16865B),
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildProgressCard(double progress) {
    final completed = _waterIntake >= _dailyGoal;
    final remaining = (_dailyGoal - _waterIntake).clamp(0, _dailyGoal);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16865B), Color(0xFF0D6042)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Text(
            'TODAY\'S WATER INTAKE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 175,
            width: 175,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 165,
                  width: 165,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.water_drop, color: Colors.white, size: 30),
                    const SizedBox(height: 6),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Completed',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '$_waterIntake ml',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'of $_dailyGoal ml daily goal',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  completed ? Icons.check_circle : Icons.flag_outlined,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    completed
                        ? 'Daily goal completed!'
                        : '$remaining ml remaining today',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _showGoalDialog,
            icon: const Icon(Icons.edit, color: Colors.white),
            label: const Text(
              'Change Daily Goal',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _dailyGoal > 0
        ? (_waterIntake / _dailyGoal).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Tracker'),
        actions: [
          IconButton(
            onPressed: _showGoalDialog,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit daily goal',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadWaterData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  _buildProgressCard(progress),

                  const SizedBox(height: 28),

                  const Text(
                    'Stay Hydrated',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Add a glass of water to your daily intake.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _waterButton(250)),
                      const SizedBox(width: 12),
                      Expanded(child: _waterButton(500)),
                    ],
                  ),

                  if (_isAddingWater) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],

                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Water History',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_history.length} days',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (_history.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.water_drop_outlined,
                              size: 45,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No water records yet',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Start adding water to see your history here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._history.map(_waterHistoryCard),
                ],
              ),
            ),
    );
  }
}
