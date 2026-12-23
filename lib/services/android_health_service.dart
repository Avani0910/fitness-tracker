import 'package:health/health.dart';
import 'package:flutter/material.dart';

import '../models/health_data.dart';
import 'health_service.dart';

class AndroidHealthService implements HealthService {
  final Health _health = Health();

  final List<HealthDataType> _types = [
    HealthDataType.STEPS,
    HealthDataType.HEART_RATE,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.DISTANCE_DELTA,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_SESSION,
  ];

  @override
  Future<bool> requestPermissions() async {
    try {
      await _health.configure();

      final permissions = List<HealthDataAccess>.filled(
        _types.length,
        HealthDataAccess.READ,
      );

      final granted = await _health.requestAuthorization(
        _types,
        permissions: permissions,
      );

      debugPrint('Health Connect permission result: $granted');

      return granted;
    } catch (error, stackTrace) {
      debugPrint('Health permission error: $error');
      debugPrint('$stackTrace');
      return false;
    }
  }

  @override
  Future<HealthData> fetchToday() async {
    try {
      await _health.configure();

      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      final steps = await _health.getTotalStepsInInterval(
        midnight,
        now,
        includeManualEntry: true,
      );

      final todayRecords = await _health.getHealthDataFromTypes(
        types: [
          HealthDataType.HEART_RATE,
          HealthDataType.TOTAL_CALORIES_BURNED,
          HealthDataType.DISTANCE_DELTA,
        ],
        startTime: midnight,
        endTime: now,
      );

      final sleepRecords = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP, HealthDataType.SLEEP_SESSION],
        startTime: midnight.subtract(const Duration(hours: 24)),
        endTime: now,
      );
      debugPrint('SLEEP RECORD COUNT: ${sleepRecords.length}');

      for (final record in sleepRecords) {
        debugPrint(
          'SLEEP TYPE: ${record.type}, '
          'FROM: ${record.dateFrom}, '
          'TO: ${record.dateTo}, '
          'SOURCE: ${record.sourceName}',
        );
      }

      final heartRateRecords = todayRecords
          .where((record) => record.type == HealthDataType.HEART_RATE)
          .toList();

      final calorieRecords = todayRecords
          .where(
            (record) => record.type == HealthDataType.TOTAL_CALORIES_BURNED,
          )
          .toList();

      final distanceRecords = todayRecords
          .where((record) => record.type == HealthDataType.DISTANCE_DELTA)
          .toList();

      final asleepRecords = sleepRecords
          .where((record) => record.type == HealthDataType.SLEEP_ASLEEP)
          .toList();

      final sleepSessionRecords = sleepRecords
          .where((record) => record.type == HealthDataType.SLEEP_SESSION)
          .toList();

      // Get the latest heart-rate reading and its recording time.
      double? heartRate;
      DateTime? heartRateRecordedAt;

      if (heartRateRecords.isNotEmpty) {
        final latestReading = heartRateRecords.reduce(
          (a, b) => a.dateFrom.isAfter(b.dateFrom) ? a : b,
        );

        heartRate = (latestReading.value as NumericHealthValue).numericValue
            .toDouble();

        heartRateRecordedAt = latestReading.dateFrom;
      }

      // Calculate total active calories.
      double? calories;

      if (calorieRecords.isNotEmpty) {
        calories = calorieRecords.fold<double>(
          0,
          (total, record) =>
              total +
              (record.value as NumericHealthValue).numericValue.toDouble(),
        );
      }

      // Calculate total distance in kilometers.
      double? distanceKm;

      if (distanceRecords.isNotEmpty) {
        final distanceMeters = distanceRecords.fold<double>(
          0,
          (total, record) =>
              total +
              (record.value as NumericHealthValue).numericValue.toDouble(),
        );

        distanceKm = distanceMeters / 1000;
      }

      // Calculate sleep duration.
      double? sleepHours;

      if (asleepRecords.isNotEmpty) {
        final sleepMinutes = asleepRecords.fold<double>(
          0,
          (total, record) =>
              total +
              record.dateTo.difference(record.dateFrom).inMinutes.toDouble(),
        );

        sleepHours = sleepMinutes / 60;
      } else if (sleepSessionRecords.isNotEmpty) {
        final sleepMinutes = sleepSessionRecords.fold<double>(
          0,
          (total, record) =>
              total +
              record.dateTo.difference(record.dateFrom).inMinutes.toDouble(),
        );

        sleepHours = sleepMinutes / 60;
      }

      // Collect contributing source applications.
      final allRecords = [...todayRecords, ...sleepRecords];

      final sourceNames =
          allRecords
              .map((record) => record.sourceName.trim())
              .where((name) => name.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

      debugPrint('TOTAL STEPS: $steps');
      debugPrint('LATEST HEART RATE: $heartRate');
      debugPrint('HEART RATE RECORDED AT: $heartRateRecordedAt');
      debugPrint('TOTAL CALORIES: $calories');
      debugPrint('TOTAL DISTANCE: $distanceKm km');
      debugPrint('TOTAL SLEEP: $sleepHours hours');
      debugPrint('DATA SOURCES: $sourceNames');

      return HealthData(
        steps: steps,
        heartRate: heartRate,
        heartRateRecordedAt: heartRateRecordedAt,
        calories: calories,
        distanceKm: distanceKm,
        sleepHours: sleepHours,
        lastUpdated: now,
        sourceName: 'Health Connect',
        sourceNames: sourceNames,
      );
    } catch (error, stackTrace) {
      debugPrint('Health data reading error: $error');
      debugPrint('$stackTrace');

      return HealthData(
        steps: 0,
        heartRate: null,
        heartRateRecordedAt: null,
        calories: null,
        distanceKm: null,
        sleepHours: null,
        lastUpdated: DateTime.now(),
        sourceName: 'Health Connect',
        sourceNames: const [],
      );
    }
  }
}
