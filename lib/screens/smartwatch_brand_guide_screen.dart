import 'package:flutter/material.dart';

class SmartwatchBrandGuideScreen extends StatelessWidget {
  const SmartwatchBrandGuideScreen({super.key});

  static const Color green = Color(0xFF16865B);

  static const List<Map<String, String>> brands = [
    {
      'name': 'Samsung',
      'app': 'Samsung Health',
      'description':
          'Pair your Galaxy Watch and check Samsung Health data sharing with Health Connect.',
    },
    {
      'name': 'Google / Fitbit',
      'app': 'Fitbit',
      'description':
          'Set up your watch in the Fitbit app and check its Health Connect sharing options.',
    },
    {
      'name': 'Amazfit',
      'app': 'Zepp',
      'description':
          'Pair your watch using Zepp. Check whether your model and app version support Health Connect sharing.',
    },
    {
      'name': 'Xiaomi',
      'app': 'Mi Fitness',
      'description':
          'Pair your watch using Mi Fitness and check its available Health Connect integration.',
    },
    {
      'name': 'Garmin',
      'app': 'Garmin Connect',
      'description':
          'Pair your watch using Garmin Connect. Data sharing may require an additional supported integration.',
    },
    {
      'name': 'Noise',
      'app': 'NoiseFit',
      'description':
          'Pair your watch using its supported Noise companion app. Sharing availability depends on the model.',
    },
    {
      'name': 'boAt',
      'app': 'boAt Crest',
      'description':
          'Pair your watch using its supported boAt companion app. Check whether your model shares data with Health Connect.',
    },
    {
      'name': 'Fire-Boltt',
      'app': 'Compatible companion app',
      'description':
          'Use the companion app specified for your watch model and check its health-data sharing options.',
    },
    {
      'name': 'Other brands',
      'app': 'Brand companion app',
      'description':
          'Use your watch manufacturer’s official app and check whether it can share fitness records with Health Connect.',
    },
  ];

  void _showInstructions(BuildContext context, Map<String, String> brand) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brand['name']!,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Companion app: ${brand['app']}',
                  style: const TextStyle(
                    color: green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'How to connect',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
                const SizedBox(height: 12),
                _instruction(
                  '1',
                  'Install and open the official companion app for your watch.',
                ),
                _instruction(
                  '2',
                  'Pair your smartwatch with your Android phone using that app.',
                ),
                _instruction(
                  '3',
                  'Look for Health Connect or connected-app data sharing in the companion app settings.',
                ),
                _instruction(
                  '4',
                  'Allow the health data categories that the app supports.',
                ),
                _instruction(
                  '5',
                  'Open Fitness Tracker and tap Connect / Sync Now.',
                ),
                const SizedBox(height: 14),
                Text(
                  brand['description']!,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _instruction(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: green.withValues(alpha: 0.12),
            child: Text(
              number,
              style: const TextStyle(
                color: green,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smartwatch Brands')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(Icons.watch, size: 48, color: green),
                SizedBox(height: 12),
                Text(
                  'Choose Your Smartwatch',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Select your brand to view setup instructions.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...brands.map(
            (brand) => Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A16865B),
                  child: Icon(Icons.watch, color: green),
                ),
                title: Text(
                  brand['name']!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(brand['app']!),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showInstructions(context, brand),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Compatibility depends on your exact watch model, '
            'companion app version and available Health Connect '
            'sharing features. Selecting a brand does not pair '
            'the watch automatically.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
