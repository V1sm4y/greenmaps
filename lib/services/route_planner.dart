import 'dart:convert';
import 'dart:math';

import 'package:ecoroute/data/location_catalog.dart';
import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/route_request.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/services/emissions_calculator.dart';
import 'package:ecoroute/services/location_search_service.dart';
import 'package:ecoroute/services/traffic_service.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RoutePlanningException implements Exception {
  const RoutePlanningException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RoutePlanner {
  RoutePlanner({
    EmissionsCalculator? calculator,
    LocationSearchService? locationSearch,
    MockTrafficService? trafficService,
    http.Client? client,
  })  : _calculator = calculator ?? const EmissionsCalculator(),
        _locationSearch = locationSearch ?? LocationSearchService(),
        _trafficService = trafficService ?? const MockTrafficService(),
        _client = client ?? http.Client();

  final EmissionsCalculator _calculator;
  final LocationSearchService _locationSearch;
  final MockTrafficService _trafficService;
  final http.Client _client;

  static const _osrmBaseUrl =
      'https://router.project-osrm.org/route/v1/driving';

  Future<List<LocationPoint>> searchLocations(String query) {
    return _locationSearch.search(query);
  }

  Future<RoutePlan> buildRealPlan(RouteRequest request) async {
    final origin = await _resolveSearchLocation(request.origin);
    final destination = await _resolveSearchLocation(request.destination);
    final originCoordinates = _coordinatesFor(origin);
    final destinationCoordinates = _coordinatesFor(destination);
    final uri = Uri.parse(
      '$_osrmBaseUrl/'
      '${originCoordinates.longitude},${originCoordinates.latitude};'
      '${destinationCoordinates.longitude},${destinationCoordinates.latitude}',
    ).replace(
      queryParameters: const <String, String>{
        'alternatives': 'true',
        'geometries': 'geojson',
        'overview': 'full',
        'steps': 'true',
        'annotations': 'true',
      },
    );

    final response = await _client.get(
      uri,
      headers: const <String, String>{
        'User-Agent': 'EcoRoute student route planner',
        'Accept': 'application/json',
      },
    );
    if (response.statusCode != 200) {
      throw const RoutePlanningException(
        'Real routing is temporarily unavailable. Try again in a moment.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['code'] != 'Ok') {
      throw const RoutePlanningException(
        'No route was found between those two locations.',
      );
    }

    final routes = decoded['routes'];
    if (routes is! List || routes.isEmpty) {
      throw const RoutePlanningException(
        'No route was found between those two locations.',
      );
    }

    final routeOptions = routes
        .whereType<Map<String, dynamic>>()
        .take(3)
        .toList(growable: false);

    final options = <RouteOption>[];
    for (var index = 0; index < routeOptions.length; index += 1) {
      final option = await _buildRealOption(
        route: routeOptions[index],
        index: index,
        request: request,
      );
      if (option.pathPoints.isNotEmpty) {
        options.add(option);
      }
    }

    if (options.isEmpty) {
      throw const RoutePlanningException(
        'No usable route geometry was returned for those locations.',
      );
    }

    final fastest = options.reduce(
      (current, next) =>
          current.durationMinutes <= next.durationMinutes ? current : next,
    );
    final bestOption = options.reduce((current, next) {
      if (next.emissionGrams == current.emissionGrams) {
        return next.durationMinutes < current.durationMinutes ? next : current;
      }
      return next.emissionGrams < current.emissionGrams ? next : current;
    });
    final highestEmission =
        options.map((option) => option.emissionGrams).reduce(max);

    final hydratedOptions = options
        .map(
          (option) => option.copyWith(
            id: option.id == fastest.id ? 'fastest' : option.id,
            label: option.id == fastest.id
                ? 'Fastest'
                : option.id == bestOption.id
                    ? 'EcoRoute'
                    : option.label,
            ecoScore: _scoreOption(
              option: option,
              highestEmission: highestEmission,
            ),
            isRecommended: option.id == bestOption.id,
          ),
        )
        .toList(growable: false);

    return RoutePlan(
      request: RouteRequest(
        origin: origin,
        destination: destination,
        mode: request.mode,
        passengers: request.passengers,
      ),
      options: hydratedOptions,
      generatedAt: DateTime.now(),
    );
  }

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
    final originPoint = _resolveLocation(request.origin.label, true);
    final destinationPoint =
        _resolveDestination(request.destination.label, seed, originPoint);

    final options = <RouteOption>[
      _buildOption(
        request: request,
        id: 'fastest',
        label: 'Fastest',
        summary:
            'Uses the arterial corridor for the lowest ETA, but runs through heavier traffic pockets.',
        distanceKm: baseDistanceKm,
        speedKph:
            request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 1),
        trafficIndex: min(92, 70 + seed % 18),
        stopCount: request.mode == TravelMode.walk ? 2 : 8 + seed % 5,
        elevationGainMeters: (citySlope * 0.95).round(),
        pathPoints: _buildPath(
          origin: originPoint,
          destination: destinationPoint,
          optionId: 'fastest',
          seed: seed,
          mode: request.mode,
        ),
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
        speedKph:
            request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 2),
        trafficIndex: min(76, 48 + seed % 16),
        stopCount: request.mode == TravelMode.walk ? 1 : 5 + seed % 4,
        elevationGainMeters: (citySlope * 0.82).round(),
        pathPoints: _buildPath(
          origin: originPoint,
          destination: destinationPoint,
          optionId: 'balanced',
          seed: seed,
          mode: request.mode,
        ),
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
        speedKph:
            request.mode.cruiseSpeedKph * _speedMultiplier(request.mode, 3),
        trafficIndex: min(58, 28 + seed % 18),
        stopCount: request.mode == TravelMode.walk ? 1 : 3 + seed % 3,
        elevationGainMeters: (citySlope * 0.72).round(),
        pathPoints: _buildPath(
          origin: originPoint,
          destination: destinationPoint,
          optionId: 'eco',
          seed: seed,
          mode: request.mode,
        ),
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

    final highestEmission =
        options.map((option) => option.emissionGrams).reduce(max);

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
    required List<LatLng> pathPoints,
    required List<String> highlights,
  }) {
    final breakdown = _calculator.estimate(
      mode: request.mode,
      distanceKm: distanceKm,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      passengers: request.passengers,
      vehicleProfile: request.vehicleProfile,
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

    final durationMinutes = max(
        4, ((distanceKm / speedKph) * 60 + trafficDelay + stopDelay).round());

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
      pathPoints: pathPoints,
    );
  }

  Future<LocationPoint> _resolveSearchLocation(LocationPoint point) async {
    if (point.latitude != null && point.longitude != null) {
      return point;
    }
    return _locationSearch.resolve(point.label);
  }

  LatLng _coordinatesFor(LocationPoint point) {
    final latitude = point.latitude;
    final longitude = point.longitude;
    if (latitude == null || longitude == null) {
      throw RoutePlanningException('Missing coordinates for ${point.label}.');
    }
    return LatLng(latitude, longitude);
  }

  Future<RouteOption> _buildRealOption({
    required Map<String, dynamic> route,
    required int index,
    required RouteRequest request,
  }) async {
    final distanceKm = _readDouble(route['distance']) / 1000;
    final rawDurationMinutes =
        max(1, (_readDouble(route['duration']) / 60).round());
    final durationMinutes = _durationForMode(
      mode: request.mode,
      distanceKm: distanceKm,
      drivingMinutes: rawDurationMinutes,
    );
    final pathPoints = _readGeometry(route);
    final stopCount = _estimateStopCount(route, distanceKm);
    final trafficIndex = await _trafficService.fetchLiveTraffic(
      mode: request.mode,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
    );
    final elevationGainMeters = _estimateElevationGain(pathPoints);
    final breakdown = _calculator.estimate(
      mode: request.mode,
      distanceKm: distanceKm,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      passengers: request.passengers,
      vehicleProfile: request.vehicleProfile,
    );
    final routeLabel = switch (index) {
      0 => 'Route 1',
      1 => 'Route 2',
      _ => 'Route ${index + 1}',
    };

    return RouteOption(
      id: 'real-$index',
      label: routeLabel,
      summary: _summaryForMode(request.mode, index),
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      emissionGrams: breakdown.totalGrams,
      trafficIndex: trafficIndex,
      stopCount: stopCount,
      elevationGainMeters: elevationGainMeters,
      ecoScore: 0,
      breakdown: breakdown,
      highlights: <String>[
        'Real road geometry',
        '${distanceKm.toStringAsFixed(distanceKm >= 10 ? 0 : 1)} km from OSRM',
        request.mode == TravelMode.transit
            ? 'Transit emissions estimate'
            : '${request.mode.label} emissions estimate',
      ],
      pathPoints: pathPoints,
    );
  }

  int _durationForMode({
    required TravelMode mode,
    required double distanceKm,
    required int drivingMinutes,
  }) {
    if (mode == TravelMode.car || mode == TravelMode.twoWheeler) {
      final multiplier = mode == TravelMode.twoWheeler ? 0.88 : 1.0;
      return max(1, (drivingMinutes * multiplier).round());
    }

    final speedKph = mode == TravelMode.walk ? 4.8 : 22.0;
    return max(1, ((distanceKm / speedKph) * 60).round());
  }

  int _estimateStopCount(Map<String, dynamic> route, double distanceKm) {
    var intersections = 0;
    final legs = route['legs'];
    if (legs is List) {
      for (final leg in legs.whereType<Map<String, dynamic>>()) {
        final steps = leg['steps'];
        if (steps is List) {
          for (final step in steps.whereType<Map<String, dynamic>>()) {
            final stepIntersections = step['intersections'];
            if (stepIntersections is List) {
              intersections += stepIntersections.length;
            }
          }
        }
      }
    }
    final estimatedSignals = (intersections / 7).round();
    return max(1, min(28, estimatedSignals + (distanceKm / 5).round()));
  }

  int _estimateElevationGain(List<LatLng> pathPoints) {
    if (pathPoints.length < 2) {
      return 0;
    }

    var directionalChange = 0.0;
    for (var index = 1; index < pathPoints.length; index += 1) {
      directionalChange +=
          (pathPoints[index].latitude - pathPoints[index - 1].latitude).abs();
    }
    return (directionalChange * 900).round().clamp(4, 120);
  }

  List<LatLng> _readGeometry(Map<String, dynamic> route) {
    final geometry = route['geometry'];
    if (geometry is! Map<String, dynamic>) {
      return const <LatLng>[];
    }
    final coordinates = geometry['coordinates'];
    if (coordinates is! List) {
      return const <LatLng>[];
    }

    return coordinates
        .whereType<List>()
        .where((point) => point.length >= 2)
        .map(
          (point) => LatLng(
            _readDouble(point[1]),
            _readDouble(point[0]),
          ),
        )
        .toList(growable: false);
  }

  double _readDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse('$value') ?? 0;
  }

  String _summaryForMode(TravelMode mode, int index) {
    final prefix = switch (index) {
      0 => 'Fastest route returned by the live routing engine',
      1 => 'Alternative route returned by the live routing engine',
      _ => 'Additional route returned by the live routing engine',
    };
    final suffix = switch (mode) {
      TravelMode.car => 'scored for car emissions and stop-go conditions.',
      TravelMode.twoWheeler =>
        'scored for 2-wheeler emissions and stop-go conditions.',
      TravelMode.transit =>
        'using real road geometry with shared transit emissions.',
      TravelMode.walk => 'using real road geometry with walking time.',
    };
    return '$prefix, $suffix';
  }

  LatLng _resolveLocation(String label, bool isOrigin) {
    final normalized = label.toLowerCase().trim();

    for (final entry in knownLocations.entries) {
      if (normalized.contains(entry.key)) {
        return entry.value;
      }
    }

    final labelSeed = _stableHash(label);
    final latOffset =
        (((labelSeed % 120) / 1000) - 0.06) + (isOrigin ? 0.01 : -0.01);
    final lngOffset = ((((labelSeed ~/ 17) % 140) / 1000) - 0.07) +
        (isOrigin ? -0.01 : 0.012);

    return LatLng(13.0827 + latOffset, 80.2707 + lngOffset);
  }

  LatLng _resolveDestination(String label, int seed, LatLng originPoint) {
    var destination = _resolveLocation(label, false);
    final latitudeGap = (destination.latitude - originPoint.latitude).abs();
    final longitudeGap = (destination.longitude - originPoint.longitude).abs();

    if (latitudeGap + longitudeGap < 0.025) {
      destination = LatLng(
        destination.latitude + 0.04 + ((seed % 30) / 1000),
        destination.longitude + 0.03 - (((seed ~/ 5) % 24) / 1000),
      );
    }

    return destination;
  }

  List<LatLng> _buildPath({
    required LatLng origin,
    required LatLng destination,
    required String optionId,
    required int seed,
    required TravelMode mode,
  }) {
    final latitudeDelta = destination.latitude - origin.latitude;
    final longitudeDelta = destination.longitude - origin.longitude;
    final length = sqrt(
      latitudeDelta * latitudeDelta + longitudeDelta * longitudeDelta,
    );
    final safeLength = length == 0 ? 0.001 : length;
    final perpendicularLatitude = -longitudeDelta / safeLength;
    final perpendicularLongitude = latitudeDelta / safeLength;
    final spreadBase = safeLength.clamp(0.028, 0.09).toDouble();

    final routeCurve = switch (optionId) {
      'fastest' => spreadBase * 0.58,
      'balanced' => spreadBase * 0.2,
      'eco' => -spreadBase * 0.68,
      _ => spreadBase * 0.24,
    };

    final routeElongation = switch (optionId) {
      'fastest' => 0.016,
      'balanced' => 0.028,
      'eco' => 0.042,
      _ => 0.02,
    };

    final modeAdjustment = switch (mode) {
      TravelMode.car => 1.0,
      TravelMode.twoWheeler => 0.92,
      TravelMode.transit => 1.12,
      TravelMode.walk => 0.45,
    };

    final wave = (((seed % 9) - 4) / 1000) * modeAdjustment;

    return List<LatLng>.generate(9, (index) {
      final t = index / 8;
      final baseLatitude = origin.latitude + latitudeDelta * t;
      final baseLongitude = origin.longitude + longitudeDelta * t;
      final curve = sin(pi * t) * routeCurve * modeAdjustment;
      final microCurve = sin(2 * pi * t) * wave;
      final alongCurve =
          sin(pi * t) * routeElongation * (optionId == 'eco' ? 1.15 : 1);

      return LatLng(
        baseLatitude +
            perpendicularLatitude * (curve + microCurve) +
            latitudeDelta * alongCurve * 0.18,
        baseLongitude +
            perpendicularLongitude * (curve - microCurve) +
            longitudeDelta * alongCurve * 0.18,
      );
    });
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
