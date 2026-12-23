import '../models/health_data.dart';

abstract interface class HealthService {
  Future<bool> requestPermissions();

  Future<HealthData> fetchToday();
}
