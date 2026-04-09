import 'dart:math';

import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/route_request.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/services/emissions_calculator.dart';

class RoutePlanner {
  RoutePlanner({EmissionsCalculator? calculator})
      : _calculator = calculator ?? const EmissionsCalculator();

  final EmissionsCalculator _calculator;

  RoutePlan buildPlan(RouteRequest request) {
    final normalizedKey = [
      request.origin.label.toLowerCase().trim(),
      request.destination.label.toLowerCase().trim(),
      request.mode.name,
      request.passengers.toString(),
    ].join('|');

    final seed = _stableHash(normalizedKey);
    final baseDistanceKm = 5.6 + (seed % 55) / 10;
    final citySlope = 24 + (seed % 90);

    final options = <RouteOption>[
      _buildOption(
        request: request,
        id: 'fastest',
        label: 'Fastest',
        summary:
            'Uses the arterial corridor for the lowest ETA, but runs through heavier traffic pockets.',
        distanceKm: baseDistanceKm,
        speedKph: request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 1),
        trafficIndex: min(92, 70 + seed % 18),
        stopCount: request.mode == TravelMode.walk ? 2 : 8 + seed % 5,
        elevationGainMeters: (citySlope * 0.95).round(),
        highlights: <String>[
          'Shortest arrival time',
          '${2 + seed % 4} congestion clusters',
          'Best when ETA matters most',
        ],
      ),
      _buildOption(
        request: request,
        id: 'balanced',
        label: 'Balanced',
        summary:
            'Takes a slightly longer corridor with steadier speeds and fewer stop-start sections.',
        distanceKm: baseDistanceKm * (1.05 + ((seed ~/ 7) % 2) * 0.02),
        speedKph: request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 2),
        trafficIndex: min(76, 48 + seed % 16),
        stopCount: request.mode == TravelMode.walk ? 1 : 5 + seed % 4,
        elevationGainMeters: (citySlope * 0.82).round(),
        highlights: <String>[
          'Steadier average speed',
          'Lower idle time',
          'Balanced ETA and emissions',
        ],
      ),
      _buildOption(
        request: request,
        id: 'eco',
        label: 'EcoRoute',
        summary:
            'Avoids congestion-heavy stretches and prefers smoother roads with cleaner speed profiles.',
        distanceKm: baseDistanceKm * (1.1 + ((seed ~/ 5) % 3) * 0.02),
        speedKph: request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 3),
        trafficIndex: min(58, 28 + seed % 18),
        stopCount: request.mode == TravelMode.walk ? 1 : 3 + seed % 3,
        elevationGainMeters: (citySlope * 0.72).round(),
        highlights: <String>[
          'Lowest estimated CO2',
          'Fewer stop-go zones',
          'Smoother road profile',
        ],
      ),
    ];

    final bestOption = options.reduce((current, next) {
      if (next.emissionGrams == current.emissionGrams) {
        return next.durationMinutes < current.durationMinutes ? next : current;
      }
      return next.emissionGrams < current.emissionGrams ? next : current;
    });

    final highestEmission = options
        .map((option) => option.emissionGrams)
        .reduce(max);

    final hydratedOptions = options
        .map(
          (option) => option.copyWith(
            ecoScore: _scoreOption(
              option: option,
              highestEmission: highestEmission,
            ),
            isRecommended: option.id == bestOption.id,
          ),
        )
        .toList(growable: false);

    return RoutePlan(
      request: request,
      options: hydratedOptions,
      generatedAt: DateTime.now(),
    );
  }

  RoutePlan defaultPlan() {
    return buildPlan(
      const RouteRequest(
        origin: LocationPoint(label: 'Anna Nagar'),
        destination: LocationPoint(label: 'Guindy'),
        mode: TravelMode.car,
      ),
    );
  }

  RouteOption _buildOption({
    required RouteRequest request,
    required String id,
    required String label,
    required String summary,
    required double distanceKm,
    required double speedKph,
    required int trafficIndex,
    required int stopCount,
    required int elevationGainMeters,
    required List<String> highlights,
  }) {
    final breakdown = _calculator.estimate(
      mode: request.mode,
      distanceKm: distanceKm,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      passengers: request.passengers,
    );

    final trafficDelay = switch (request.mode) {
      TravelMode.car => trafficIndex * 0.045,
      TravelMode.twoWheeler => trafficIndex * 0.036,
      TravelMode.transit => trafficIndex * 0.052,
      TravelMode.walk => trafficIndex * 0.004,
    };

    final stopDelay = switch (request.mode) {
      TravelMode.car => stopCount * 0.75,
      TravelMode.twoWheeler => stopCount * 0.52,
      TravelMode.transit => stopCount * 0.9,
      TravelMode.walk => stopCount * 0.18,
    };

    final durationMinutes =
        max(4, ((distanceKm / speedKph) * 60 + trafficDelay + stopDelay).round());

    return RouteOption(
      id: id,
      label: label,
      summary: summary,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      emissionGrams: breakdown.totalGrams,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      ecoScore: 0,
      breakdown: breakdown,
      highlights: highlights,
    );
  }

  int _stableHash(String value) {
    var hash = 17;
    for (final codeUnit in value.codeUnits) {
      hash = 37 * hash + codeUnit;
    }
    return hash.abs();
  }

  double _speedMultiplier(TravelMode mode, int optionIndex) {
    switch (mode) {
      case TravelMode.car:
        return <double>[1.08, 0.98, 0.93][optionIndex - 1];
      case TravelMode.twoWheeler:
        return <double>[1.06, 1.0, 0.95][optionIndex - 1];
      case TravelMode.transit:
        return <double>[1.04, 0.97, 0.92][optionIndex - 1];
      case TravelMode.walk:
        return <double>[1.0, 0.98, 0.96][optionIndex - 1];
    }
  }

  int _scoreOption({
    required RouteOption option,
    required int highestEmission,
  }) {
    final emissionComponent = highestEmission == 0
        ? 35.0
        : 35 * (1 - option.emissionGrams / highestEmission);
    final trafficComponent = 28 * (1 - option.trafficIndex / 100);
    final stopComponent = 18 * (1 - option.stopCount / 12);
    final total = 48 + emissionComponent + trafficComponent + stopComponent;
    return total.round().clamp(52, 96).toInt();
  }
}
