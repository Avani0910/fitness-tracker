class HealthData {
  final int? steps;
  final double? heartRate;
  final DateTime? heartRateRecordedAt;
  final double? calories;
  final double? distanceKm;
  final double? sleepHours;
  final DateTime? lastUpdated;
  final String? sourceName;
  final List<String> sourceNames;

  const HealthData({
    this.steps,
    this.heartRate,
    this.heartRateRecordedAt,
    this.calories,
    this.distanceKm,
    this.sleepHours,
    this.lastUpdated,
    this.sourceName,
    this.sourceNames = const [],
  });
}
