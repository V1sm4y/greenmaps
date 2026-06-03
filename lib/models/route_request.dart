import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/models/vehicle_profile.dart';

class RouteRequest {
  const RouteRequest({
    required this.origin,
    required this.destination,
    required this.mode,
    this.passengers = 1,
    this.vehicleProfile,
  });

  final LocationPoint origin;
  final LocationPoint destination;
  final TravelMode mode;
  final int passengers;
  final VehicleProfile? vehicleProfile;
}
