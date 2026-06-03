import 'dart:math';

import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_request.dart';
import 'package:latlong2/latlong.dart';

class RoutePlan {
  const RoutePlan({
    required this.request,
    required this.options,
    required this.generatedAt,
  });

  final RouteRequest request;
  final List<RouteOption> options;
  final DateTime generatedAt;

  RouteOption get fastest {
    return options.firstWhere(
      (option) => option.id == 'fastest',
      orElse: () => options.first,
    );
  }

  RouteOption get recommended {
    return options.firstWhere(
      (option) => option.isRecommended,
      orElse: () => options.reduce(
        (current, next) =>
            current.emissionGrams <= next.emissionGrams ? current : next,
      ),
    );
  }

  int get headlineSavingGrams {
    return max(0, fastest.emissionGrams - recommended.emissionGrams);
  }

  double get headlineSavingPercent {
    if (fastest.emissionGrams == 0) {
      return 0;
    }
    return (headlineSavingGrams / fastest.emissionGrams) * 100;
  }

  List<LatLng> get mapPoints {
    return options
        .expand((option) => option.pathPoints)
        .toList(growable: false);
  }

  bool get usesResolvedLocations {
    return request.origin.latitude != null &&
        request.origin.longitude != null &&
        request.destination.latitude != null &&
        request.destination.longitude != null;
  }

  String get routeSourceLabel {
    return usesResolvedLocations ? 'Live OSRM route' : 'Local fallback route';
  }

  int get alternativesCount => options.length;
}
