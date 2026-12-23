import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  int _steps = 0;
  int _water = 0;
  int _waterGoal = 2500;
  List<Map<String, dynamic>> _workouts = [];
  bool _loading = true;

  Color get _green => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    final prefs = await SharedPreferences.getInstance();

    final savedWorkouts = prefs.getString('workout_history');

    List<Map<String, dynamic>> workouts = [];

    if (savedWorkouts != null) {
      try {
        final decoded = jsonDecode(savedWorkouts) as List;
        workouts = decoded
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } catch (_) {
        workouts = [];
      }
    }

    final steps = prefs.getInt('today_steps') ?? 0;
    final water = prefs.getInt('today_water_intake') ?? 0;
    final waterGoal = prefs.getInt('water_goal') ?? 2500;

    if (!mounted) return;

    setState(() {
      _workouts = workouts;
      _steps = steps;
      _water = water;
      _waterGoal = waterGoal;
      _loading = false;
    });
  }

  int get _uniqueWorkoutDays {
    final days = _workouts
        .map((workout) {
          final date = DateTime.tryParse(workout['date']?.toString() ?? '');

          if (date == null) return null;

          return '${date.year}-${date.month}-${date.day}';
        })
        .whereType<String>()
        .toSet();

    return days.length;
  }

  List<_Achievement> get _achievements {
    return [
      _Achievement(
        title: 'Step Master',
        description: 'Reach 10,000 steps in a day.',
        icon: Icons.directions_walk_rounded,
        color: Colors.blue,
        current: _steps,
        target: 10000,
        unit: 'steps',
        progress: _steps / 10000,
        unlocked: _steps >= 10000,
      ),
      _Achievement(
        title: 'Workout Champion',
        description: 'Complete 5 workouts.',
        icon: Icons.fitness_center_rounded,
        color: Colors.deepOrange,
        current: _workouts.length,
        target: 5,
        unit: 'workouts',
        progress: _workouts.length / 5,
        unlocked: _workouts.length >= 5,
      ),
      _Achievement(
        title: 'Hydration Hero',
        description: 'Reach your daily water goal.',
        icon: Icons.water_drop_rounded,
        color: Colors.cyan,
        current: _water,
        target: _waterGoal,
        unit: 'ml',
        progress: _waterGoal > 0 ? _water / _waterGoal : 0,
        unlocked: _waterGoal > 0 && _water >= _waterGoal,
      ),
      _Achievement(
        title: 'Consistency Star',
        description: 'Work out on 7 different days.',
        icon: Icons.calendar_month_rounded,
        color: Colors.deepPurple,
        current: _uniqueWorkoutDays,
        target: 7,
        unit: 'days',
        progress: _uniqueWorkoutDays / 7,
        unlocked: _uniqueWorkoutDays >= 7,
      ),
    ];
  }

  Widget _buildHeader(int unlocked, int total) {
    final progress = total == 0 ? 0.0 : unlocked / total;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_green, _green.withValues(alpha: 0.78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            height: 70,
            width: 70,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 42,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Your Achievements',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '$unlocked of $total badges unlocked',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${(progress * 100).round()}% completed',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.fitness_center_rounded,
            title: 'Workouts',
            value: '${_workouts.length}',
            color: Colors.deepOrange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            icon: Icons.calendar_month_rounded,
            title: 'Active Days',
            value: '$_uniqueWorkoutDays',
            color: Colors.deepPurple,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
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

  Widget _achievementCard(_Achievement achievement) {
    final progress = achievement.progress.clamp(0.0, 1.0);
    final isUnlocked = achievement.unlocked;

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? achievement.color.withValues(alpha: 0.15)
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    achievement.icon,
                    color: isUnlocked
                        ? achievement.color
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achievement.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achievement.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isUnlocked
                      ? Icons.verified_rounded
                      : Icons.lock_outline_rounded,
                  color: isUnlocked ? achievement.color : Colors.grey,
                  size: 24,
                ),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${achievement.current} / ${achievement.target} ${achievement.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  isUnlocked ? 'UNLOCKED' : '${(progress * 100).round()}%',
                  style: TextStyle(
                    color: isUnlocked
                        ? achievement.color
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                color: achievement.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final achievements = _achievements;
    final unlocked = achievements.where((a) => a.unlocked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievements'),
        actions: [
          IconButton(
            tooltip: 'Refresh achievements',
            onPressed: _loading ? null : _loadAchievements,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAchievements,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 25),
                children: [
                  _buildHeader(unlocked, achievements.length),
                  const SizedBox(height: 18),
                  _buildStats(),
                  const SizedBox(height: 24),
                  const Text(
                    'Your Badges',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...achievements.map(_achievementCard),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Keep moving. Every achievement starts with one step!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Achievement {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int current;
  final int target;
  final String unit;
  final double progress;
  final bool unlocked;

  const _Achievement({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.current,
    required this.target,
    required this.unit,
    required this.progress,
    required this.unlocked,
  });
}
