class DailyHistory {
  final String date;
  final int steps;
  final double? heartRate;
  final double? calories;
  final double? distanceKm;
  final double? sleepHours;
  final int waterIntake;
  final int waterGoal;

  const DailyHistory({
    required this.date,
    required this.steps,
    this.heartRate,
    this.calories,
    this.distanceKm,
    this.sleepHours,
    this.waterIntake = 0,
    this.waterGoal = 2500,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'steps': steps,
      'heartRate': heartRate,
      'calories': calories,
      'distanceKm': distanceKm,
      'sleepHours': sleepHours,
      'waterIntake': waterIntake,
      'waterGoal': waterGoal,
    };
  }

  factory DailyHistory.fromJson(Map<String, dynamic> json) {
    return DailyHistory(
      date: json['date'] as String,
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      heartRate: (json['heartRate'] as num?)?.toDouble(),
      calories: (json['calories'] as num?)?.toDouble(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      sleepHours: (json['sleepHours'] as num?)?.toDouble(),
      waterIntake: (json['waterIntake'] as num?)?.toInt() ?? 0,
      waterGoal: (json['waterGoal'] as num?)?.toInt() ?? 2500,
    );
  }
}
