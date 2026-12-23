import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _caloriesController = TextEditingController();

  final List<String> _workoutTypes = [
    'Walking',
    'Running',
    'Cycling',
    'Gym',
    'Yoga',
    'Swimming',
  ];

  String _selectedWorkout = 'Walking';
  List<Map<String, dynamic>> _workouts = [];
  bool _loading = true;

  Color get _green => Theme.of(context).colorScheme.primary;

  IconData _workoutIcon(String type) {
    switch (type) {
      case 'Walking':
        return Icons.directions_walk_rounded;
      case 'Running':
        return Icons.directions_run_rounded;
      case 'Cycling':
        return Icons.directions_bike_rounded;
      case 'Gym':
        return Icons.fitness_center_rounded;
      case 'Yoga':
        return Icons.self_improvement_rounded;
      case 'Swimming':
        return Icons.pool_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  Color _workoutColor(String type) {
    switch (type) {
      case 'Walking':
        return Colors.blue;
      case 'Running':
        return Colors.deepOrange;
      case 'Cycling':
        return Colors.teal;
      case 'Gym':
        return Colors.deepPurple;
      case 'Yoga':
        return Colors.pink;
      case 'Swimming':
        return Colors.cyan;
      default:
        return _green;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  Future<void> _loadWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('workout_history');

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List;
        _workouts = decoded
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } catch (_) {
        _workouts = [];
      }
    }

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  Future<void> _saveWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('workout_history', jsonEncode(_workouts));
  }

  Future<void> _addWorkout() async {
    final duration = int.tryParse(_durationController.text.trim());
    final calories = int.tryParse(_caloriesController.text.trim());

    if (duration == null || calories == null || duration <= 0 || calories < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid duration and calories.')),
      );
      return;
    }

    final workout = <String, dynamic>{
      'type': _selectedWorkout,
      'duration': duration,
      'calories': calories,
      'date': DateTime.now().toIso8601String(),
    };

    setState(() {
      _workouts.insert(0, workout);
    });

    await _saveWorkouts();

    _durationController.clear();
    _caloriesController.clear();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Workout saved successfully!')),
    );
  }

  Future<void> _deleteWorkout(int index) async {
    setState(() {
      _workouts.removeAt(index);
    });

    await _saveWorkouts();

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Workout deleted.')));
  }

  int get _totalMinutes {
    return _workouts.fold(
      0,
      (sum, workout) => sum + ((workout['duration'] as num?)?.toInt() ?? 0),
    );
  }

  int get _totalCalories {
    return _workouts.fold(
      0,
      (sum, workout) => sum + ((workout['calories'] as num?)?.toInt() ?? 0),
    );
  }

  String _formatDate(dynamic rawDate) {
    final date = DateTime.tryParse(rawDate?.toString() ?? '');

    if (date == null) return 'Date unavailable';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            Text(
              unit,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _workoutTypeSelector() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _workoutTypes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        childAspectRatio: 1.12,
      ),
      itemBuilder: (context, index) {
        final type = _workoutTypes[index];
        final selected = _selectedWorkout == type;
        final color = _workoutColor(type);

        return InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () {
            setState(() {
              _selectedWorkout = type;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.12)
                  : Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected ? color : Colors.grey.withValues(alpha: 0.2),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_workoutIcon(type), color: color, size: 25),
                const SizedBox(height: 7),
                Text(
                  type,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? color : null,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        prefixIcon: Icon(icon),
      ),
    );
  }

  Widget _addWorkoutSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Workout',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 13),
            _workoutTypeSelector(),
            const SizedBox(height: 18),
            const Text(
              'Workout Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 13),
            _inputField(
              controller: _durationController,
              label: 'Duration',
              suffix: 'minutes',
              icon: Icons.timer_outlined,
            ),
            const SizedBox(height: 13),
            _inputField(
              controller: _caloriesController,
              label: 'Calories Burned',
              suffix: 'kcal',
              icon: Icons.local_fire_department_outlined,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addWorkout,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Save Workout'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _workoutHistoryCard(Map<String, dynamic> workout, int index) {
    final type = workout['type']?.toString() ?? 'Workout';
    final duration = (workout['duration'] as num?)?.toInt() ?? 0;
    final calories = (workout['calories'] as num?)?.toInt() ?? 0;
    final color = _workoutColor(type);

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(_workoutIcon(type), color: color, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$duration min  •  $calories kcal',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(workout['date']),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete workout',
              onPressed: () => _confirmDelete(index),
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(int index) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Workout?'),
          content: const Text(
            'Are you sure you want to delete this workout record?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true && mounted) {
      await _deleteWorkout(index);
    }
  }

  Widget _emptyHistory() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            Icon(
              Icons.fitness_center_rounded,
              size: 42,
              color: _green.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            const Text(
              'No Workouts Yet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 5),
            Text(
              'Your saved workouts will appear here.',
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
  void dispose() {
    _durationController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workout Tracker')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 25),
              children: [
                const Text(
                  'Your Workout Activity',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  'Keep moving and build healthy habits.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        title: 'Total Minutes',
                        value: '$_totalMinutes',
                        unit: 'minutes',
                        icon: Icons.timer_rounded,
                        color: _green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        title: 'Calories Burned',
                        value: '$_totalCalories',
                        unit: 'kcal',
                        icon: Icons.local_fire_department_rounded,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                const Text(
                  'Add Workout',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _addWorkoutSection(),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Workout History',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${_workouts.length} records',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_workouts.isEmpty)
                  _emptyHistory()
                else
                  ..._workouts.asMap().entries.map(
                    (entry) => _workoutHistoryCard(entry.value, entry.key),
                  ),
              ],
            ),
    );
  }
}
