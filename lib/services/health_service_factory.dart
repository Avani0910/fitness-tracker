import 'package:flutter/foundation.dart';

import 'health_service.dart';
import 'android_health_service.dart';
import 'ios_health_service.dart';

HealthService createHealthService() {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return AndroidHealthService();
  }

  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return IOSHealthService();
  }

  throw UnsupportedError('Fitness Tracker supports Android only.');
}
