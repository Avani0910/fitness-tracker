import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = 'Fitness User';
  String _gender = 'Not set';
  int? _age;
  double? _height;
  double? _weight;
  bool _isLoading = true;

  static const Color _green = Color(0xFF16865B);
  static const Color _darkGreen = Color(0xFF0D6042);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _name = prefs.getString('user_name') ?? 'Fitness User';
      _gender = prefs.getString('user_gender') ?? 'Not set';
      _age = prefs.getInt('user_age');
      _height = prefs.getDouble('user_height');
      _weight = prefs.getDouble('user_weight');
      _isLoading = false;
    });
  }

  double? get _bmi {
    if (_height == null || _weight == null || _height! <= 0) {
      return null;
    }

    final heightInMeters = _height! / 100;
    return _weight! / (heightInMeters * heightInMeters);
  }

  String get _bmiCategory {
    final value = _bmi;

    if (value == null) return 'Not available';
    if (value < 18.5) return 'Underweight';
    if (value < 25) return 'Normal';
    if (value < 30) return 'Overweight';
    return 'Obese';
  }

  Color get _bmiColor {
    final value = _bmi;

    if (value == null) return Colors.grey;
    if (value < 18.5) return Colors.orange;
    if (value < 25) return _green;
    if (value < 30) return Colors.deepOrange;
    return Colors.red;
  }

  Widget _detailCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: _green.withValues(alpha: 0.12),
              child: Icon(icon, color: _green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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

  Widget _buildBmiCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: _bmiColor.withValues(alpha: 0.12),
              child: Icon(
                Icons.monitor_weight_outlined,
                color: _bmiColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Body Mass Index',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _bmiCategory,
                    style: TextStyle(
                      color: _bmiColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _bmi == null ? '--' : _bmi!.toStringAsFixed(1),
              style: TextStyle(
                color: _bmiColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );

    if (mounted) {
      await _loadProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit profile',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_green, _darkGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 43,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, size: 48, color: _green),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _name.trim().isEmpty ? 'Fitness User' : _name,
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
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _openSettings,
                          icon: const Icon(Icons.edit, size: 17),
                          label: const Text('Edit Profile'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'Personal Information',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  _detailCard(
                    'Age',
                    _age == null ? 'Not set' : '$_age years',
                    Icons.cake_outlined,
                  ),

                  _detailCard('Gender', _gender, Icons.person_outline),

                  _detailCard(
                    'Height',
                    _height == null
                        ? 'Not set'
                        : '${_height!.toStringAsFixed(1)} cm',
                    Icons.height,
                  ),

                  _detailCard(
                    'Weight',
                    _weight == null
                        ? 'Not set'
                        : '${_weight!.toStringAsFixed(1)} kg',
                    Icons.monitor_weight_outlined,
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'Health Overview',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  _buildBmiCard(),

                  const SizedBox(height: 18),

                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Manage Profile & Goals'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
