import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_history.dart';
import '../models/health_data.dart';
import 'water_service.dart';

class HistoryService {
  static const String _historyKey = 'fitness_history';

  final WaterService _waterService = WaterService();

  String _todayDateKey() {
    final today = DateTime.now();

    return '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
  }

  Future<void> _saveHistory(List<DailyHistory> history) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((record) => record.toJson()).toList()),
    );
  }

  Future<void> saveToday(HealthData data) async {
    final history = await getHistory();
    final dateKey = _todayDateKey();

    final waterIntake = await _waterService.getTodayIntake();
    final waterGoal = await _waterService.getDailyGoal();

    final todayRecord = DailyHistory(
      date: dateKey,
      steps: data.steps ?? 0,
      heartRate: data.heartRate,
      calories: data.calories,
      distanceKm: data.distanceKm,
      sleepHours: data.sleepHours,
      waterIntake: waterIntake,
      waterGoal: waterGoal,
    );

    final updatedHistory = [
      todayRecord,
      ...history.where((record) => record.date != dateKey),
    ];

    await _saveHistory(updatedHistory);
  }

  Future<void> updateWaterToday({
    required int waterIntake,
    required int waterGoal,
  }) async {
    final history = await getHistory();
    final dateKey = _todayDateKey();

    final index = history.indexWhere((record) => record.date == dateKey);

    if (index != -1) {
      final oldRecord = history[index];

      history[index] = DailyHistory(
        date: dateKey,
        steps: oldRecord.steps,
        heartRate: oldRecord.heartRate,
        calories: oldRecord.calories,
        distanceKm: oldRecord.distanceKm,
        sleepHours: oldRecord.sleepHours,
        waterIntake: waterIntake,
        waterGoal: waterGoal,
      );
    } else {
      history.insert(
        0,
        DailyHistory(
          date: dateKey,
          steps: 0,
          waterIntake: waterIntake,
          waterGoal: waterGoal,
        ),
      );
    }

    await _saveHistory(history);
  }

  Future<List<DailyHistory>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();

    final savedHistory = prefs.getString(_historyKey);

    if (savedHistory == null) {
      return [];
    }

    final List<dynamic> decodedHistory = jsonDecode(savedHistory);

    return decodedHistory
        .map(
          (item) =>
              DailyHistory.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }
}
