import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/travel_mode.dart';

class RouteRequest {
  const RouteRequest({
    required this.origin,
    required this.destination,
    required this.mode,
    this.passengers = 1,
  });

  final LocationPoint origin;
  final LocationPoint destination;
  final TravelMode mode;
  final int passengers;
}
