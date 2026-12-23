import 'package:health/health.dart';
import 'package:flutter/material.dart';

import '../models/health_data.dart';
import 'health_service.dart';

class IOSHealthService implements HealthService {
  final Health _health = Health();

  final List<HealthDataType> _types = [
    HealthDataType.STEPS,
    HealthDataType.HEART_RATE,
    HealthDataType.DISTANCE_WALKING_RUNNING,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.SLEEP_ASLEEP,
  ];

  @override
  Future<bool> requestPermissions() async {
    try {
      await _health.configure();

      return await _health.requestAuthorization(_types);
    } catch (error) {
      debugPrint('HealthKit permission error: $error');
      return false;
    }
  }

  @override
  Future<HealthData> fetchToday() async {
    try {
      await _health.configure();

      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      final steps = await _health.getTotalStepsInInterval(midnight, now);

      final types = [
        HealthDataType.HEART_RATE,
        HealthDataType.DISTANCE_WALKING_RUNNING,
        HealthDataType.ACTIVE_ENERGY_BURNED,
      ];

      final points = await _health.getHealthDataFromTypes(
        types: types,
        startTime: midnight,
        endTime: now,
      );

      double totalHeartRate = 0;
      int heartRateCount = 0;
      double totalDistance = 0;
      double totalCalories = 0;

      for (final point in points) {
        if (point.value is! NumericHealthValue) continue;

        final value = (point.value as NumericHealthValue).numericValue;

        switch (point.type) {
          case HealthDataType.HEART_RATE:
            totalHeartRate += value;
            heartRateCount++;
            break;

          case HealthDataType.DISTANCE_WALKING_RUNNING:
            totalDistance += value;
            break;

          case HealthDataType.ACTIVE_ENERGY_BURNED:
            totalCalories += value;
            break;

          default:
            break;
        }
      }

      return HealthData(
        steps: steps,
        heartRate: heartRateCount > 0 ? totalHeartRate / heartRateCount : null,
        distanceKm: totalDistance / 1000,
        calories: totalCalories,
        lastUpdated: now,
        sourceName: 'Apple Health',
      );
    } catch (error) {
      debugPrint('HealthKit data reading error: $error');
      return const HealthData();
    }
  }
}
