import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BmiScreen extends StatefulWidget {
  const BmiScreen({super.key});

  @override
  State<BmiScreen> createState() => _BmiScreenState();
}

class _BmiScreenState extends State<BmiScreen> {
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();

  double? _bmi;
  String _category = '';
  bool _loading = true;
  String? _error;

  Color get _green => Theme.of(context).colorScheme.primary;

  @override
  void initState() {
    super.initState();
    _loadMeasurements();
  }

  Future<void> _loadMeasurements() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    _heightController.text = prefs.getDouble('user_height')?.toString() ?? '';

    _weightController.text = prefs.getDouble('user_weight')?.toString() ?? '';

    setState(() {
      _loading = false;
    });

    if (_heightController.text.isNotEmpty &&
        _weightController.text.isNotEmpty) {
      await _calculateBmi();
    }
  }

  Future<void> _calculateBmi() async {
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());

    if (height == null || weight == null) {
      setState(() {
        _bmi = null;
        _category = '';
        _error = 'Please enter a valid height and weight.';
      });
      return;
    }

    if (height <= 0 || height > 300) {
      setState(() {
        _bmi = null;
        _category = '';
        _error = 'Please enter a height between 1 and 300 cm.';
      });
      return;
    }

    if (weight <= 0 || weight > 500) {
      setState(() {
        _bmi = null;
        _category = '';
        _error = 'Please enter a weight between 1 and 500 kg.';
      });
      return;
    }

    final heightInMeters = height / 100;
    final result = weight / (heightInMeters * heightInMeters);

    String category;

    if (result < 18.5) {
      category = 'Underweight';
    } else if (result < 25) {
      category = 'Normal weight';
    } else if (result < 30) {
      category = 'Overweight';
    } else {
      category = 'Obese';
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble('user_height', height);
    await prefs.setDouble('user_weight', weight);

    if (!mounted) return;

    setState(() {
      _bmi = result;
      _category = category;
      _error = null;
    });

    FocusScope.of(context).unfocus();
  }

  Color get _bmiColor {
    if (_bmi == null) return Colors.grey;
    if (_bmi! < 18.5) return Colors.blue;
    if (_bmi! < 25) return Colors.green;
    if (_bmi! < 30) return Colors.orange;
    return Colors.red;
  }

  IconData get _bmiIcon {
    if (_bmi == null) return Icons.monitor_weight_rounded;
    if (_bmi! < 18.5) return Icons.trending_down_rounded;
    if (_bmi! < 25) return Icons.check_circle_rounded;
    if (_bmi! < 30) return Icons.trending_up_rounded;
    return Icons.warning_rounded;
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _measurementField({
    required TextEditingController controller,
    required String label,
    required String unit,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        prefixIcon: Icon(icon),
      ),
    );
  }

  Widget _resultCard() {
    final color = _bmiColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              height: 54,
              width: 54,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(_bmiIcon, color: color, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              'Your BMI Result',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _bmi!.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                _category,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 22),
            _bmiScale(),
          ],
        ),
      ),
    );
  }

  Widget _bmiScale() {
    final value = _bmi!.clamp(10.0, 40.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BMI Category Scale',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Row(
            children: [
              Expanded(
                flex: 185,
                child: Container(height: 12, color: Colors.blue),
              ),
              Expanded(
                flex: 65,
                child: Container(height: 12, color: Colors.green),
              ),
              Expanded(
                flex: 50,
                child: Container(height: 12, color: Colors.orange),
              ),
              Expanded(
                flex: 100,
                child: Container(height: 12, color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text('18.5', style: TextStyle(fontSize: 10)),
            Text('25', style: TextStyle(fontSize: 10)),
            Text('30', style: TextStyle(fontSize: 10)),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Your BMI position: ${value.toStringAsFixed(1)}',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _categoryRow(String title, String range, Color color) {
    final selected = _category == title;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: 0.10) : null,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? color.withValues(alpha: 0.5)
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 11,
            width: 11,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            range,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          if (selected) ...[
            const SizedBox(width: 7),
            Icon(Icons.check_circle, color: color, size: 18),
          ],
        ],
      ),
    );
  }

  Widget _referenceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'BMI Reference Guide',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              'Adult BMI categories',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 15),
            _categoryRow('Underweight', 'Below 18.5', Colors.blue),
            _categoryRow('Normal weight', '18.5 – 24.9', Colors.green),
            _categoryRow('Overweight', '25 – 29.9', Colors.orange),
            _categoryRow('Obese', '30 or above', Colors.red),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BMI Calculator')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_green, _green.withValues(alpha: 0.78)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.monitor_weight_rounded,
                        size: 52,
                        color: Colors.white,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Know Your BMI',
                        style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Track your body mass index and monitor your measurements.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 23),
                _sectionTitle(
                  'Your Measurements',
                  'Enter your current height and weight.',
                ),
                const SizedBox(height: 15),
                _measurementField(
                  controller: _heightController,
                  label: 'Height',
                  unit: 'cm',
                  icon: Icons.height_rounded,
                ),
                const SizedBox(height: 14),
                _measurementField(
                  controller: _weightController,
                  label: 'Weight',
                  unit: 'kg',
                  icon: Icons.monitor_weight_rounded,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _calculateBmi,
                    icon: const Icon(Icons.calculate_rounded),
                    label: const Text(
                      'Calculate BMI',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (_bmi != null) ...[
                  _resultCard(),
                  const SizedBox(height: 18),
                ] else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(Icons.insights_rounded, size: 38, color: _green),
                          const SizedBox(height: 9),
                          const Text(
                            'Your BMI result will appear here',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 5),
                _referenceCard(),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'BMI is a screening measurement, not a diagnosis. Adult BMI categories are not suitable for children and teenagers. BMI does not directly measure body fat or overall health.',
                          style: TextStyle(fontSize: 11, height: 1.5),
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
