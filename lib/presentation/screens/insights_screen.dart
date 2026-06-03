import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:ecoroute/presentation/widgets/stats_card.dart';
import 'package:ecoroute/services/emissions_calculator.dart';
import 'package:ecoroute/services/trip_repository.dart';
import 'package:flutter/material.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({
    super.key,
    required this.plan,
    required this.user,
    required this.tripRepository,
  });

  final RoutePlan plan;
  final DemoUser user;
  final TripRepository tripRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recommended = plan.recommended;
    final delayDelta =
        plan.fastest.durationMinutes - recommended.durationMinutes;
    final routeDistance = recommended.distanceLabel;
    final routeDuration = recommended.durationLabel;

    // Aggregate data from actual logged trips.
    final loggedTrips = tripRepository.loadTrips(user.id);
    final totalLoggedSavings =
        tripRepository.totalSavedGrams(user.id);
    final pinnedRoutes = tripRepository.pinnedCount(user.id);

    final comparison = TravelMode.values
        .map(
          (mode) => _ModeSnapshot(
            mode: mode,
            gramsPerTenKm: const EmissionsCalculator()
                .estimate(
                  mode: mode,
                  distanceKm: 10,
                  trafficIndex: mode == TravelMode.walk ? 10 : 46,
                  stopCount: mode == TravelMode.walk ? 1 : 4,
                  elevationGainMeters: 35,
                  passengers: 1,
                )
                .totalGrams,
          ),
        )
        .toList(growable: false);

    final highestComparison = comparison
        .map((item) => item.gramsPerTenKm)
        .reduce((a, b) => a > b ? a : b);

    return Stack(
      children: <Widget>[
        _InsightsBackground(scheme: scheme),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeading(
                eyebrow: 'Live route dashboard',
                title: 'Understand the current route result',
                subtitle:
                    'These metrics use the route currently returned by the planner, combined with your actual logged trip history.',
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: <Widget>[
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Route source',
                      value: plan.usesResolvedLocations ? 'Live' : 'Offline',
                      detail: plan.routeSourceLabel,
                      icon: Icons.hub_outlined,
                      accent: scheme.primary,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Logged trips',
                      value: '${loggedTrips.length}',
                      detail:
                          '$pinnedRoutes pinned, ${totalLoggedSavings >= 1000 ? '${(totalLoggedSavings / 1000).toStringAsFixed(1)} kg' : '$totalLoggedSavings g'} CO2 saved.',
                      icon: Icons.bookmarks_outlined,
                      accent: scheme.secondary,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Route distance',
                      value: routeDistance,
                      detail: '$routeDuration for the recommended option.',
                      icon: Icons.route_outlined,
                      accent: scheme.tertiary,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Alternatives',
                      value: '${plan.alternativesCount}',
                      detail: delayDelta <= 0
                          ? 'Recommended route is also the fastest.'
                          : '+$delayDelta min versus the fastest route.',
                      icon: Icons.schedule_outlined,
                      accent: const Color(0xFF7F6A5A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${user.firstName}\'s trip intelligence',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'For ${plan.request.origin.label} to ${plan.request.destination.label}, ${recommended.label} scores ${recommended.ecoScore}/100 over ${recommended.distanceLabel}, keeps stop clusters down to ${recommended.stopCount}, and uses ${plan.routeSourceLabel.toLowerCase()} data.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: <Widget>[
                        _StoryChip(
                            text:
                                '${user.greenerTripsCompleted} greener trips'),
                        _StoryChip(text: '${user.streakDays}-day streak'),
                        _StoryChip(
                            text:
                                '${recommended.emissionKg.toStringAsFixed(2)} kg CO2'),
                        _StoryChip(text: plan.routeSourceLabel),
                        if (loggedTrips.isNotEmpty)
                          _StoryChip(
                              text: '${loggedTrips.length} logged trips'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _InsightRow(
                      icon: Icons.map_outlined,
                      title: 'Live route geometry',
                      detail:
                          'When search resolves both locations, EcoRoute plots the returned OSRM road geometry directly on the map.',
                    ),
                    const SizedBox(height: 14),
                    const _InsightRow(
                      icon: Icons.traffic_outlined,
                      title: 'Traffic sensitivity',
                      detail:
                          'The app estimates traffic drag from route distance and ETA because slower routes usually involve more idling and acceleration.',
                    ),
                    const SizedBox(height: 14),
                    const _InsightRow(
                      icon: Icons.alt_route_outlined,
                      title: 'Route smoothness',
                      detail:
                          'EcoRoute usually prefers roads with steadier speed profiles, even if the distance is slightly longer.',
                    ),
                    const SizedBox(height: 14),
                    const _InsightRow(
                      icon: Icons.groups_outlined,
                      title: 'Occupancy effect',
                      detail:
                          'Car and 2-wheeler trips become cleaner per person when riders share the same trip.',
                    ),
                    if (loggedTrips.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _InsightRow(
                        icon: Icons.insights_outlined,
                        title: 'Your impact so far',
                        detail:
                            'Across ${loggedTrips.length} logged trip${loggedTrips.length == 1 ? '' : 's'}, you have avoided ${totalLoggedSavings >= 1000 ? '${(totalLoggedSavings / 1000).toStringAsFixed(1)} kg' : '$totalLoggedSavings g'} of CO2 emissions.',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeading(
                eyebrow: 'Mode comparison',
                title: 'Estimated emissions per 10 km',
                subtitle:
                    'This simple benchmark helps you explain why the app should support multiple travel modes.',
              ),
              const SizedBox(height: 16),
              GlassPanel(
                child: Column(
                  children: comparison
                      .map(
                        (snapshot) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _ModeComparisonBar(
                            snapshot: snapshot,
                            maxValue: highestComparison,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightsBackground extends StatelessWidget {
  const _InsightsBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -60,
            left: -70,
            child: _SoftBlob(
              size: 220,
              color: scheme.secondary.withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            top: 330,
            right: -90,
            child: _SoftBlob(
              size: 280,
              color: scheme.primary.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftBlob extends StatelessWidget {
  const _SoftBlob({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(detail, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeSnapshot {
  const _ModeSnapshot({
    required this.mode,
    required this.gramsPerTenKm,
  });

  final TravelMode mode;
  final int gramsPerTenKm;
}

class _ModeComparisonBar extends StatelessWidget {
  const _ModeComparisonBar({
    required this.snapshot,
    required this.maxValue,
  });

  final _ModeSnapshot snapshot;
  final int maxValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fill = maxValue == 0 ? 0.0 : snapshot.gramsPerTenKm / maxValue;
    final color = switch (snapshot.mode) {
      TravelMode.car => scheme.secondary,
      TravelMode.twoWheeler => const Color(0xFFBA8D3D),
      TravelMode.transit => scheme.primary,
      TravelMode.walk => scheme.tertiary,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child:
                  Text(snapshot.mode.label, style: theme.textTheme.titleMedium),
            ),
            Text(
              '${snapshot.gramsPerTenKm} g',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 12,
            value: fill,
            color: color,
            backgroundColor: Colors.white.withValues(alpha: 0.58),
          ),
        ),
      ],
    );
  }
}

class _StoryChip extends StatelessWidget {
  const _StoryChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
