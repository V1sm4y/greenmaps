import 'package:ecoroute/models/emissions_breakdown.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/models/vehicle_profile.dart';

class EmissionsCalculator {
  const EmissionsCalculator();

  static const _gramsPerKm = <TravelMode, double>{
    TravelMode.car: 192,
    TravelMode.twoWheeler: 96,
    TravelMode.transit: 82,
    TravelMode.walk: 0,
  };

  EmissionsBreakdown estimate({
    required TravelMode mode,
    required double distanceKm,
    required int trafficIndex,
    required int stopCount,
    required int elevationGainMeters,
    required int passengers,
    VehicleProfile? vehicleProfile,
  }) {
    var baseGrams = (_gramsPerKm[mode]! * distanceKm).round();

    if (mode == TravelMode.car && vehicleProfile != null) {
      final profileMultiplier = switch (vehicleProfile) {
        VehicleProfile.petrol => 1.0,
        VehicleProfile.diesel => 1.15,
        VehicleProfile.hybrid => 0.6,
        VehicleProfile.electric => 0.1, // Grid emissions
      };
      baseGrams = (baseGrams * profileMultiplier).round();
    }

    final trafficFactor = switch (mode) {
      TravelMode.car => 0.18,
      TravelMode.twoWheeler => 0.14,
      TravelMode.transit => 0.08,
      TravelMode.walk => 0.01,
    };

    final stopFactor = switch (mode) {
      TravelMode.car => 0.024,
      TravelMode.twoWheeler => 0.018,
      TravelMode.transit => 0.012,
      TravelMode.walk => 0.0,
    };

    final elevationFactor = switch (mode) {
      TravelMode.car => 0.08,
      TravelMode.twoWheeler => 0.06,
      TravelMode.transit => 0.05,
      TravelMode.walk => 0.0,
    };

    final trafficPenaltyGrams =
        (baseGrams * (trafficIndex / 100) * trafficFactor).round();
    final stopAndGoPenaltyGrams = (baseGrams * stopCount * stopFactor).round();
    final elevationPenaltyGrams =
        (baseGrams * (elevationGainMeters / 1000) * elevationFactor).round();

    final rawSavings = switch (mode) {
      TravelMode.car ||
      TravelMode.twoWheeler =>
        passengers > 1 ? (baseGrams * ((passengers - 1) * 0.18)).round() : 0,
      TravelMode.transit || TravelMode.walk => 0,
    };

    final maxSavings = (baseGrams * 0.55).round();
    final sharedRideSavingsGrams =
        rawSavings > maxSavings ? maxSavings : rawSavings;

    return EmissionsBreakdown(
      baseGrams: baseGrams,
      trafficPenaltyGrams: trafficPenaltyGrams,
      stopAndGoPenaltyGrams: stopAndGoPenaltyGrams,
      elevationPenaltyGrams: elevationPenaltyGrams,
      sharedRideSavingsGrams: sharedRideSavingsGrams,
    );
  }
}
