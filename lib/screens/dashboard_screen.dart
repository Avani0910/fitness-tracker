import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/health_data.dart';
import '../services/health_service.dart';
import '../services/health_service_factory.dart';
import '../services/history_service.dart';
import '../services/notification_service.dart';
import '../services/water_service.dart';
import 'water_tracker_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  late final HealthService _healthService;

  final HistoryService _historyService = HistoryService();
  final WaterService _waterService = WaterService();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  HealthData _healthData = const HealthData();

  String? _localProfileImage;

  int _dailyStepGoal = 10000;
  double _dailyCaloriesGoal = 500;
  double _dailyDistanceGoal = 5.0;

  final TextEditingController _goalController = TextEditingController(
    text: '10000',
  );

  final TextEditingController _caloriesGoalController = TextEditingController(
    text: '500',
  );

  final TextEditingController _distanceGoalController = TextEditingController(
    text: '5',
  );

  int _waterIntake = 0;
  int _waterGoal = 2500;

  bool _isLoading = false;
  bool _hasPermission = false;
  String _message = '';

  Color get _green => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _healthService = createHealthService();

    _loadProfileImage();
    _loadSavedGoal();
    _loadWaterData();
    _connectHealth();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasPermission) {
      _loadHealthData();
      _loadSavedGoal();
      _loadWaterData();
    }
  }

  // LOAD SAVED PROFILE PICTURE
  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedImage = prefs.getString('profile_image');

    if (savedImage == null) return;

    final imageFile = File(savedImage);

    if (await imageFile.exists()) {
      if (!mounted) return;

      setState(() {
        _localProfileImage = savedImage;
      });
    } else {
      await prefs.remove('profile_image');

      if (!mounted) return;

      setState(() {
        _localProfileImage = null;
      });
    }
  }

  // CHANGE PROFILE PICTURE
  Future<void> _changeProfilePicture() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (image == null) return;

      // Get permanent app storage directory.
      final appDirectory = await getApplicationDocumentsDirectory();

      // Get image file extension.
      final extension = image.path.contains('.')
          ? image.path.split('.').last
          : 'jpg';

      // Create permanent image path.
      final savedImagePath = '${appDirectory.path}/profile_picture.$extension';

      // Copy image from temporary gallery location.
      final permanentImage = await File(image.path).copy(savedImagePath);

      // Save permanent image path.
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('profile_image', permanentImage.path);

      if (!mounted) return;

      setState(() {
        _localProfileImage = permanentImage.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile picture saved successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to change profile picture: $e')),
      );
    }
  }

  // EDIT PROFILE NAME
  Future<void> _editProfileName() async {
    final user = _currentUser;

    if (user == null) return;

    _nameController.text = user.displayName ?? '';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = _nameController.text.trim();

                if (name.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Please enter your name.')),
                  );
                  return;
                }

                try {
                  await user.updateDisplayName(name);
                  await user.reload();

                  if (!mounted) return;

                  setState(() {});

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile name updated successfully!'),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Unable to update name: $e')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // SIGN OUT
  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to sign out: $e')));
    }
  }

  // PROFILE HEADER
  Widget _profileHeader() {
    final user = _currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    ImageProvider? profileImage;

    if (_localProfileImage != null && File(_localProfileImage!).existsSync()) {
      profileImage = FileImage(File(_localProfileImage!));
    } else if (user.photoURL != null && user.photoURL!.isNotEmpty) {
      profileImage = NetworkImage(user.photoURL!);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: _changeProfilePicture,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 35,
                        backgroundColor: _green.withValues(alpha: 0.12),
                        backgroundImage: profileImage,
                        child: profileImage == null
                            ? Icon(Icons.person, size: 38, color: _green)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: _green,
                          child: const Icon(
                            Icons.camera_alt,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName ?? 'Fitness Tracker User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _editProfileName,
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit Name'),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _changeProfilePicture,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Change Profile Picture'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // LOAD SAVED GOALS
  Future<void> _loadSavedGoal() async {
    final prefs = await SharedPreferences.getInstance();

    final savedGoal =
        prefs.getInt('step_goal') ?? prefs.getInt('daily_step_goal') ?? 10000;

    final savedCaloriesGoal =
        prefs.getInt('calorie_goal')?.toDouble() ??
        prefs.getDouble('daily_calories_goal') ??
        500;

    final savedDistanceGoal = prefs.getDouble('daily_distance_goal') ?? 5.0;

    if (!mounted) return;

    setState(() {
      _dailyStepGoal = savedGoal;
      _goalController.text = savedGoal.toString();

      _dailyCaloriesGoal = savedCaloriesGoal;
      _caloriesGoalController.text = savedCaloriesGoal.toString();

      _dailyDistanceGoal = savedDistanceGoal;
      _distanceGoalController.text = savedDistanceGoal.toString();
    });
  }

  // LOAD WATER DATA
  Future<void> _loadWaterData() async {
    final intake = await _waterService.getTodayIntake();
    final goal = await _waterService.getDailyGoal();

    if (!mounted) return;

    setState(() {
      _waterIntake = intake;
      _waterGoal = goal;
    });
  }

  Future<void> _addWater(int amountMl) async {
    await _waterService.addWater(amountMl);

    final intake = await _waterService.getTodayIntake();
    final goal = await _waterService.getDailyGoal();

    await _historyService.updateWaterToday(
      waterIntake: intake,
      waterGoal: goal,
    );

    await _loadWaterData();
  }

  // UPDATE STEP GOAL
  Future<void> _updateStepGoal() async {
    final newGoal = int.tryParse(_goalController.text);

    if (newGoal == null || newGoal <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('step_goal', newGoal);

    if (!mounted) return;

    setState(() {
      _dailyStepGoal = newGoal;
    });

    Navigator.pop(context);
  }

  // UPDATE CALORIES GOAL
  Future<void> _updateCaloriesGoal() async {
    final newGoal = double.tryParse(_caloriesGoalController.text);

    if (newGoal == null || newGoal <= 0) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble('daily_calories_goal', newGoal);
    await prefs.setInt('calorie_goal', newGoal.round());

    if (!mounted) return;

    setState(() {
      _dailyCaloriesGoal = newGoal;
    });

    Navigator.pop(context);
  }

  // UPDATE DISTANCE GOAL
  Future<void> _updateDistanceGoal() async {
    final newGoal = double.tryParse(_distanceGoalController.text);

    if (newGoal == null || newGoal <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('daily_distance_goal', newGoal);

    if (!mounted) return;

    setState(() {
      _dailyDistanceGoal = newGoal;
    });

    Navigator.pop(context);
  }

  // STEP GOAL DIALOG
  void _showGoalDialog() {
    _goalController.text = _dailyStepGoal.toString();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set Daily Step Goal'),
          content: TextField(
            controller: _goalController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Step goal',
              suffixText: 'steps',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _updateStepGoal,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // CALORIES GOAL DIALOG
  void _showCaloriesGoalDialog() {
    _caloriesGoalController.text = _dailyCaloriesGoal.toString();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set Daily Calories Goal'),
          content: TextField(
            controller: _caloriesGoalController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Calories goal',
              suffixText: 'kcal',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _updateCaloriesGoal,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // DISTANCE GOAL DIALOG
  void _showDistanceGoalDialog() {
    _distanceGoalController.text = _dailyDistanceGoal.toString();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set Daily Distance Goal'),
          content: TextField(
            controller: _distanceGoalController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Distance goal',
              suffixText: 'km',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _updateDistanceGoal,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // CONNECT HEALTH
  Future<void> _connectHealth() async {
    setState(() {
      _isLoading = true;
      _message = 'Connecting to health data...';
    });

    try {
      final permissionGranted = await _healthService.requestPermissions();

      if (!mounted) return;

      setState(() {
        _hasPermission = permissionGranted;
      });

      if (permissionGranted) {
        await _loadHealthData();
      } else {
        setState(() {
          _message = 'Health permissions not granted.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = 'Unable to connect to health data.';
        _isLoading = false;
      });
    }
  }

  // LOAD HEALTH DATA
  Future<void> _loadHealthData() async {
    setState(() {
      _isLoading = true;
      _message = 'Loading health data...';
    });

    try {
      final data = await _healthService.fetchToday();

      if (!mounted) return;

      setState(() {
        _healthData = data;
        _isLoading = false;
        _message = 'Health data connected successfully.';
      });

      await _historyService.saveToday(data);

      final prefs = await SharedPreferences.getInstance();

      final now = DateTime.now();
      final today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final notificationDate = prefs.getString('step_goal_notification_date');

      if ((data.steps ?? 0) >= _dailyStepGoal && notificationDate != today) {
        await NotificationService.showStepGoalNotification();
        await prefs.setString('step_goal_notification_date', today);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _message = 'Unable to load health data.';
      });
    }
  }

  // WELCOME HEADER
  Widget _welcomeHeader() {
    final now = DateTime.now();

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

    final date =
        '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';

    final displayName = _currentUser?.displayName;
    final firstName = displayName == null || displayName.trim().isEmpty
        ? 'there'
        : displayName.trim().split(' ').first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, $firstName! 👋',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          'Let’s make today a healthy one.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 15, color: _green),
            const SizedBox(width: 7),
            Text(
              date,
              style: TextStyle(
                color: _green,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // HEALTH CONNECTION CARD
  Widget _healthConnectionCard() {
    final isConnected = _hasPermission;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: isConnected
                        ? Colors.green.withValues(alpha: 0.12)
                        : _green.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isConnected
                        ? Icons.favorite_rounded
                        : Icons.monitor_heart_outlined,
                    color: isConnected ? Colors.green : _green,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConnected ? 'Health Connected' : 'Health Data',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _message.isEmpty
                            ? 'Connect to view your activity'
                            : _message,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    isConnected
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    color: isConnected ? Colors.green : Colors.orange,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _connectHealth,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Sync Health Data'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // STEP PROGRESS CARD
  Widget _stepProgressCard() {
    final steps = _healthData.steps ?? 0;

    final progress = _dailyStepGoal > 0
        ? (steps / _dailyStepGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final remaining = (_dailyStepGoal - steps).clamp(0, _dailyStepGoal);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daily Steps',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit step goal',
                  onPressed: _showGoalDialog,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  height: 112,
                  width: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          backgroundColor: _green.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(_green),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.directions_walk_rounded,
                            color: _green,
                            size: 25,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${(progress * 100).round()}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps.toString(),
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'of $_dailyStepGoal steps',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        steps >= _dailyStepGoal
                            ? 'Goal completed! Great work.'
                            : '$remaining steps to go',
                        style: TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // CALORIES PROGRESS CARD
  Widget _caloriesProgressCard() {
    final calories = _healthData.calories ?? 0;

    final progress = _dailyCaloriesGoal > 0
        ? (calories / _dailyCaloriesGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return _goalProgressCard(
      title: 'Daily Calories',
      value: calories.toStringAsFixed(0),
      goal: _dailyCaloriesGoal.toStringAsFixed(0),
      unit: 'kcal',
      remaining: calories >= _dailyCaloriesGoal
          ? 'Goal completed!'
          : '${(_dailyCaloriesGoal - calories).toStringAsFixed(0)} kcal remaining',
      progress: progress,
      icon: Icons.local_fire_department_rounded,
      color: Colors.deepOrange,
      onEdit: _showCaloriesGoalDialog,
    );
  }

  // DISTANCE PROGRESS CARD
  Widget _distanceProgressCard() {
    final distance = _healthData.distanceKm ?? 0;

    final progress = _dailyDistanceGoal > 0
        ? (distance / _dailyDistanceGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return _goalProgressCard(
      title: 'Daily Distance',
      value: distance.toStringAsFixed(2),
      goal: _dailyDistanceGoal.toStringAsFixed(1),
      unit: 'km',
      remaining: distance >= _dailyDistanceGoal
          ? 'Goal completed!'
          : '${(_dailyDistanceGoal - distance).toStringAsFixed(2)} km remaining',
      progress: progress,
      icon: Icons.route_rounded,
      color: _green,
      onEdit: _showDistanceGoalDialog,
    );
  }

  // COMMON GOAL PROGRESS CARD
  Widget _goalProgressCard({
    required String title,
    required String value,
    required String goal,
    required String unit,
    required String remaining,
    required double progress,
    required IconData icon,
    required Color color,
    required VoidCallback onEdit,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit goal',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 5),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Goal: $goal $unit',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                backgroundColor: color.withValues(alpha: 0.13),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              remaining,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // WATER PROGRESS CARD
  Widget _waterProgressCard() {
    final progress = _waterGoal > 0
        ? (_waterIntake / _waterGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Water Intake',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WaterTrackerScreen(),
                      ),
                    );

                    await _loadWaterData();
                  },
                  child: const Text('View tracker'),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: Colors.blue,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_waterIntake ml',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Daily goal: $_waterGoal ml',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: Colors.blue.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addWater(250),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('+250 ml'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addWater(500),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('+500 ml'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // METRIC CARD
  Widget _metricCard(
    String title,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 9),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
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
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // TODAY'S OVERVIEW
  Widget _overviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Today's Overview",
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 13),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.0,
          children: [
            _metricCard(
              'Heart Rate',
              _healthData.heartRate?.toStringAsFixed(0) ?? '--',
              'BPM',
              Icons.favorite_rounded,
              Colors.red,
            ),
            _metricCard(
              'Sleep',
              _healthData.sleepHours?.toStringAsFixed(1) ?? '--',
              'hours',
              Icons.nightlight_round,
              Colors.deepPurple,
            ),
            _metricCard(
              'Calories',
              _healthData.calories?.toStringAsFixed(0) ?? '--',
              'kcal',
              Icons.local_fire_department_rounded,
              Colors.deepOrange,
            ),
            _metricCard(
              'Distance',
              _healthData.distanceKm?.toStringAsFixed(2) ?? '0.00',
              'km',
              Icons.route_rounded,
              _green,
            ),
            _metricCard(
              'Steps',
              '${_healthData.steps ?? 0}',
              'steps',
              Icons.directions_walk_rounded,
              Colors.blue,
            ),
          ],
        ),
      ],
    );
  }

  // BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fitness Tracker'),
        actions: [
          IconButton(
            tooltip: 'Sync health data',
            onPressed: _isLoading ? null : _connectHealth,
            icon: const Icon(Icons.sync_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _profileHeader(),
              const SizedBox(height: 14),

              _welcomeHeader(),
              const SizedBox(height: 18),

              _healthConnectionCard(),
              const SizedBox(height: 14),

              _stepProgressCard(),
              const SizedBox(height: 14),

              _caloriesProgressCard(),
              const SizedBox(height: 14),

              _distanceProgressCard(),
              const SizedBox(height: 20),

              _waterProgressCard(),
              const SizedBox(height: 22),

              _overviewSection(),
            ],
          ),
        ),
      ),
    );
  }

  // DISPOSE
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _goalController.dispose();
    _caloriesGoalController.dispose();
    _distanceGoalController.dispose();
    _nameController.dispose();

    super.dispose();
  }
}
