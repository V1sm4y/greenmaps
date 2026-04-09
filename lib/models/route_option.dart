import 'package:ecoroute/models/emissions_breakdown.dart';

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
    int? ecoScore,
    bool? isRecommended,
  }) {
    return RouteOption(
      id: id,
      label: label,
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
      isRecommended: isRecommended ?? this.isRecommended,
    );
  }
}
