import 'package:flutter/material.dart';

import 'profile_screen.dart';
import 'weekly_summary_screen.dart';
import 'bmi_screen.dart';
import 'water_tracker_screen.dart';
import 'achievements_screen.dart';
import 'settings_screen.dart';
import 'smartwatch_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final features = [
      _MoreFeature(
        title: 'My Profile',
        subtitle: 'View your personal and health information',
        icon: Icons.person,
        color: Colors.teal,
        screen: const ProfileScreen(),
      ),
      _MoreFeature(
        title: 'Smartwatch Connection',
        subtitle: 'Connect and sync compatible smartwatch data',
        icon: Icons.watch,
        color: const Color(0xFF16865B),
        screen: const SmartwatchScreen(),
      ),
      _MoreFeature(
        title: 'Weekly Summary',
        subtitle: 'Review your weekly fitness performance',
        icon: Icons.calendar_view_week,
        color: Colors.blue,
        screen: const WeeklySummaryScreen(),
      ),
      _MoreFeature(
        title: 'BMI Calculator',
        subtitle: 'Calculate your body mass index',
        icon: Icons.monitor_weight,
        color: Colors.purple,
        screen: const BmiScreen(),
      ),
      _MoreFeature(
        title: 'Water Tracker',
        subtitle: 'Track your daily water intake',
        icon: Icons.water_drop,
        color: Colors.cyan,
        screen: const WaterTrackerScreen(),
      ),
      _MoreFeature(
        title: 'Achievements',
        subtitle: 'View your fitness badges and progress',
        icon: Icons.emoji_events,
        color: Colors.orange,
        screen: const AchievementsScreen(),
      ),
      _MoreFeature(
        title: 'Settings',
        subtitle: 'Manage your profile, goals and reminders',
        icon: Icons.settings,
        color: Colors.blueGrey,
        screen: const SettingsScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Explore Features',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Everything you need to manage your fitness journey.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          ...features.map(
            (feature) => Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor: feature.color.withValues(alpha: 0.12),
                  child: Icon(feature.icon, color: feature.color),
                ),
                title: Text(
                  feature.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(feature.subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => feature.screen),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreFeature {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget screen;

  const _MoreFeature({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.screen,
  });
}
