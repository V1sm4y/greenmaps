import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/user_trip_entry.dart';

List<UserTripEntry> buildUserTripEntries(DemoUser user, RoutePlan plan) {
  final fastest = plan.fastest;
  final recommended = plan.recommended;
  final alternatives = plan.options
      .where((option) => option.id != fastest.id && option.id != recommended.id)
      .toList(growable: false);

  final now = DateTime.now();

  return <UserTripEntry>[
    UserTripEntry(
      id: 'seed-current-${plan.generatedAt.microsecondsSinceEpoch}',
      title:
          '${plan.request.origin.label} to ${plan.request.destination.label}',
      subtitle: '${recommended.label} from ${plan.routeSourceLabel}',
      mode: plan.request.mode,
      savedGrams: plan.headlineSavingGrams,
      lastUsedLabel: 'Just now',
      weeklyRepeats: user.weeklyEcoTrips,
      favorite: true,
      kindLabel: 'Current route',
      timestamp: now,
      distanceLabel: recommended.distanceLabel,
      durationLabel: recommended.durationLabel,
    ),
    UserTripEntry(
      id: 'seed-fastest-${plan.generatedAt.microsecondsSinceEpoch}',
      title: 'Fastest alternative',
      subtitle: '${fastest.distanceLabel} route returned for this search',
      mode: plan.request.mode,
      savedGrams: 0,
      lastUsedLabel: 'Live comparison',
      weeklyRepeats: user.weeklyEcoTrips,
      favorite: true,
      kindLabel: fastest.id == recommended.id ? 'Recommended' : 'Fastest',
      timestamp: now.subtract(const Duration(minutes: 1)),
      distanceLabel: fastest.distanceLabel,
      durationLabel: fastest.durationLabel,
    ),
    ...alternatives.map(
      (option) => UserTripEntry(
        id: 'seed-alt-${option.id}-${plan.generatedAt.microsecondsSinceEpoch}',
        title: option.label,
        subtitle: '${option.distanceLabel} alternative from live routing',
        mode: plan.request.mode,
        savedGrams: fastest.emissionGrams > option.emissionGrams
            ? fastest.emissionGrams - option.emissionGrams
            : 0,
        lastUsedLabel: 'Live comparison',
        weeklyRepeats: user.weeklyEcoTrips,
        favorite: false,
        kindLabel: 'Alternative',
        timestamp: now.subtract(const Duration(minutes: 2)),
        distanceLabel: option.distanceLabel,
        durationLabel: option.durationLabel,
      ),
    ),
  ];
}
