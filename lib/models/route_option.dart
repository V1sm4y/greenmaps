import 'package:ecoroute/models/emissions_breakdown.dart';
import 'package:latlong2/latlong.dart';

class RouteOption {
  const RouteOption({
    required this.id,
    required this.label,
    required this.summary,
    required this.distanceKm,
    required this.durationMinutes,
    required this.emissionGrams,
    required this.trafficIndex,
    required this.stopCount,
    required this.elevationGainMeters,
    required this.ecoScore,
    required this.breakdown,
    required this.highlights,
    required this.pathPoints,
    this.isRecommended = false,
  });

  final String id;
  final String label;
  final String summary;
  final double distanceKm;
  final int durationMinutes;
  final int emissionGrams;
  final int trafficIndex;
  final int stopCount;
  final int elevationGainMeters;
  final int ecoScore;
  final EmissionsBreakdown breakdown;
  final List<String> highlights;
  final List<LatLng> pathPoints;
  final bool isRecommended;

  double get emissionKg => emissionGrams / 1000;

  String get durationLabel {
    final hours = durationMinutes ~/ 60;
    final minutes = durationMinutes % 60;
    if (hours == 0) {
      return '$minutes min';
    }
    return '${hours}h ${minutes}m';
  }

  String get distanceLabel {
    final digits = distanceKm >= 10 ? 0 : 1;
    return '${distanceKm.toStringAsFixed(digits)} km';
  }

  RouteOption copyWith({
    String? id,
    String? label,
    int? ecoScore,
    bool? isRecommended,
  }) {
    return RouteOption(
      id: id ?? this.id,
      label: label ?? this.label,
      summary: summary,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      emissionGrams: emissionGrams,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      ecoScore: ecoScore ?? this.ecoScore,
      breakdown: breakdown,
      highlights: highlights,
      pathPoints: pathPoints,
      isRecommended: isRecommended ?? this.isRecommended,
    );
  }
}
