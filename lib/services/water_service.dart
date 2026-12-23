import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/water_data.dart';

class WaterService {
  static const String _historyKey = 'water_history';
  static const String _goalKey = 'daily_water_goal';

  String getTodayDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<int> getTodayIntake() async {
    final history = await getHistory();
    final today = getTodayDate();

    final todayRecord = history.where((record) => record.date == today);

    if (todayRecord.isEmpty) return 0;

    return todayRecord.first.amountMl;
  }

  Future<int> getDailyGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goalKey) ?? 2500;
  }

  Future<void> saveDailyGoal(int goalMl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, goalMl);
  }

  Future<void> addWater(int amountMl) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getHistory();

    final today = getTodayDate();
    final goal = await getDailyGoal();

    final index = history.indexWhere((record) => record.date == today);

    if (index != -1) {
      final oldRecord = history[index];

      history[index] = WaterData(
        date: today,
        amountMl: oldRecord.amountMl + amountMl,
        goalMl: goal,
      );
    } else {
      history.insert(
        0,
        WaterData(date: today, amountMl: amountMl, goalMl: goal),
      );
    }

    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((record) => record.toJson()).toList()),
    );
  }

  Future<List<WaterData>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_historyKey);

    if (savedData == null) return [];

    final List<dynamic> decodedData = jsonDecode(savedData);

    return decodedData.map((item) => WaterData.fromJson(item)).toList();
  }
}
