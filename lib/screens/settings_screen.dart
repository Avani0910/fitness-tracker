import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _stepGoalController = TextEditingController();
  final _calorieGoalController = TextEditingController();

  String _gender = 'Prefer not to say';
  bool _isLoading = true;
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _nameController.text = prefs.getString('user_name') ?? '';
      _ageController.text = prefs.getInt('user_age')?.toString() ?? '';
      _gender = prefs.getString('user_gender') ?? 'Prefer not to say';
      _heightController.text = prefs.getDouble('user_height')?.toString() ?? '';
      _weightController.text = prefs.getDouble('user_weight')?.toString() ?? '';
      _stepGoalController.text = (prefs.getInt('step_goal') ?? 10000)
          .toString();
      _calorieGoalController.text = (prefs.getInt('calorie_goal') ?? 500)
          .toString();
      _reminderEnabled = prefs.getBool('reminder_enabled') ?? false;

      _reminderTime = TimeOfDay(
        hour: prefs.getInt('reminder_hour') ?? 20,
        minute: prefs.getInt('reminder_minute') ?? 0,
      );

      _isLoading = false;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final age = int.tryParse(_ageController.text);
    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightController.text);
    final stepGoal = int.tryParse(_stepGoalController.text);
    final calorieGoal = int.tryParse(_calorieGoalController.text);

    if (age == null || age < 1 || age > 120) {
      _showMessage('Please enter a valid age between 1 and 120.');
      return;
    }

    if (_heightController.text.isNotEmpty &&
        (height == null || height <= 0 || height > 300)) {
      _showMessage('Please enter a valid height in cm.');
      return;
    }

    if (_weightController.text.isNotEmpty &&
        (weight == null || weight <= 0 || weight > 500)) {
      _showMessage('Please enter a valid weight in kg.');
      return;
    }

    if (stepGoal == null || stepGoal < 1 || stepGoal > 100000) {
      _showMessage('Please enter a valid daily step goal.');
      return;
    }

    if (calorieGoal == null || calorieGoal < 1 || calorieGoal > 10000) {
      _showMessage('Please enter a valid daily calorie goal.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('user_name', name);
    await prefs.setInt('user_age', age);
    await prefs.setString('user_gender', _gender);

    if (height != null) {
      await prefs.setDouble('user_height', height);
    } else {
      await prefs.remove('user_height');
    }

    if (weight != null) {
      await prefs.setDouble('user_weight', weight);
    } else {
      await prefs.remove('user_weight');
    }

    await prefs.setInt('step_goal', stepGoal);
    await prefs.setInt('calorie_goal', calorieGoal);

    if (!mounted) return;

    setState(() {});
    _showMessage('Profile and goals saved successfully!');
  }

  Future<void> _selectReminderTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );

    if (selectedTime == null) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt('reminder_hour', selectedTime.hour);
    await prefs.setInt('reminder_minute', selectedTime.minute);

    if (_reminderEnabled) {
      await NotificationService.scheduleDailyReminder(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      );
    }

    if (!mounted) return;

    setState(() {
      _reminderTime = selectedTime;
    });
  }

  Future<void> _toggleReminder(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('reminder_enabled', enabled);

    if (enabled) {
      await NotificationService.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
      );
    } else {
      await NotificationService.cancelDailyReminder();
    }

    if (!mounted) return;

    setState(() {
      _reminderEnabled = enabled;
    });
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? suffix,
    bool decimal = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixText: suffix,
      ),
    );
  }

  Widget _settingsCard({required Widget child}) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _stepGoalController.dispose();
    _calorieGoalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [fitnessGreen, fitnessDarkGreen],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 43,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _nameController.text.isEmpty
                            ? 'Welcome!'
                            : 'Hello, ${_nameController.text}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Your fitness profile',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                _sectionTitle(
                  'Personal Information',
                  'Manage your basic profile details.',
                ),

                _settingsCard(
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _numberField(
                        label: 'Age',
                        controller: _ageController,
                        icon: Icons.cake_outlined,
                        suffix: 'years',
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: const InputDecoration(
                          labelText: 'Gender',
                          prefixIcon: Icon(Icons.people_outline),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Male', child: Text('Male')),
                          DropdownMenuItem(
                            value: 'Female',
                            child: Text('Female'),
                          ),
                          DropdownMenuItem(
                            value: 'Other',
                            child: Text('Other'),
                          ),
                          DropdownMenuItem(
                            value: 'Prefer not to say',
                            child: Text('Prefer not to say'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _gender = value);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      _numberField(
                        label: 'Height',
                        controller: _heightController,
                        icon: Icons.height,
                        suffix: 'cm',
                        decimal: true,
                      ),
                      const SizedBox(height: 14),
                      _numberField(
                        label: 'Weight',
                        controller: _weightController,
                        icon: Icons.monitor_weight_outlined,
                        suffix: 'kg',
                        decimal: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  'Daily Fitness Goals',
                  'Set targets to track your daily progress.',
                ),

                _settingsCard(
                  child: Column(
                    children: [
                      _numberField(
                        label: 'Daily Step Goal',
                        controller: _stepGoalController,
                        icon: Icons.directions_walk,
                        suffix: 'steps',
                      ),
                      const SizedBox(height: 14),
                      _numberField(
                        label: 'Daily Calorie Goal',
                        controller: _calorieGoalController,
                        icon: Icons.local_fire_department_outlined,
                        suffix: 'kcal',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _saveProfile,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text(
                      'Save Profile & Goals',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                _sectionTitle(
                  'App Preferences',
                  'Customize the way your app looks.',
                ),

                _settingsCard(
                  child: ValueListenableBuilder<ThemeMode>(
                    valueListenable: appThemeMode,
                    builder: (context, currentMode, child) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const CircleAvatar(
                          child: Icon(Icons.dark_mode_outlined),
                        ),
                        title: const Text(
                          'Dark Mode',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Use the dark appearance'),
                        value: currentMode == ThemeMode.dark,
                        onChanged: saveTheme,
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  'Notifications',
                  'Manage your daily fitness reminders.',
                ),

                _settingsCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const CircleAvatar(
                          child: Icon(Icons.notifications_active_outlined),
                        ),
                        title: const Text(
                          'Daily Step Reminder',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Receive a daily reminder'),
                        value: _reminderEnabled,
                        onChanged: _toggleReminder,
                      ),
                      const Divider(height: 24),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.access_time),
                        ),
                        title: const Text('Reminder Time'),
                        subtitle: Text(_reminderTime.format(context)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _selectReminderTime,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.favorite,
                        color: fitnessGreen.withValues(alpha: 0.8),
                        size: 23,
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Fitness Tracker',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'College Project • Version 1.0',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
