import 'dart:math';

import 'package:ecoroute/models/travel_mode.dart';

class MockTrafficService {
  const MockTrafficService();

  Future<int> fetchLiveTraffic({
    required TravelMode mode,
    required double distanceKm,
    required int durationMinutes,
  }) async {
    // Simulate network delay for the API
    await Future.delayed(const Duration(milliseconds: 600));

    if (mode == TravelMode.walk) {
      return 8; // Walking is mostly unaffected by vehicle traffic
    }

    final averageKph = distanceKm / max(durationMinutes / 60, 0.05);
    final expectedKph = mode.cruiseSpeedKph;
    
    // Determine how much slower the route is compared to expected cruise speed
    final drag = (1 - (averageKph / expectedKph)).clamp(0.0, 1.0);
    
    // Inject some dynamic randomness to simulate live fluctuating conditions
    final randomFluctuation = Random().nextInt(15) - 7; // -7 to +7

    final simulatedIndex = (24 + drag * 62 + randomFluctuation).round();
    
    return simulatedIndex.clamp(12, 98);
  }
}
