import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:ecoroute/presentation/widgets/stats_card.dart';
import 'package:ecoroute/services/emissions_calculator.dart';
import 'package:flutter/material.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({
    super.key,
    required this.plan,
  });

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recommended = plan.recommended;
    final weeklySavedGrams = plan.headlineSavingGrams * 10;
    final semesterSavedKg = (weeklySavedGrams * 16) / 1000;
    final delayDelta = plan.fastest.durationMinutes - recommended.durationMinutes;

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
                eyebrow: 'Impact dashboard',
                title: 'Make the sustainability story visible',
                subtitle:
                    'These metrics help explain why a route is greener and how repeated choices add up over time.',
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: <Widget>[
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Weekly savings',
                      value: '$weeklySavedGrams g',
                      detail: 'Assumes a 5-day round trip on this route.',
                      icon: Icons.eco_outlined,
                      accent: scheme.primary,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Semester impact',
                      value: '${semesterSavedKg.toStringAsFixed(1)} kg',
                      detail: 'A cleaner commute across 16 weeks.',
                      icon: Icons.school_outlined,
                      accent: scheme.secondary,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: StatsCard(
                      label: 'Time difference',
                      value: delayDelta <= 0 ? '0 min' : '+$delayDelta min',
                      detail: 'Trade-off compared with the fastest route.',
                      icon: Icons.schedule_outlined,
                      accent: scheme.tertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Current trip intelligence', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      'For ${plan.request.origin.label} to ${plan.request.destination.label}, the recommended path scores ${recommended.ecoScore}/100 and trims stop-go traffic down to ${recommended.stopCount} clusters.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    const _InsightRow(
                      icon: Icons.traffic_outlined,
                      title: 'Traffic sensitivity',
                      detail:
                          'The model penalizes congestion because idling and sharp acceleration increase fuel burn quickly.',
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
              const SizedBox(height: 24),
              GlassPanel(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    scheme.secondary.withOpacity(0.18),
                    Colors.white.withOpacity(0.82),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Talking points for your demo', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      'Use this screen to explain that EcoRoute is not replacing maps. It adds a sustainability layer to route choice, helping users see the environmental trade-off behind each option.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: const <Widget>[
                        _StoryChip(text: 'Familiar navigation problem'),
                        _StoryChip(text: 'Clear sustainability angle'),
                        _StoryChip(text: 'Strong data-visualization scope'),
                        _StoryChip(text: 'Easy future API integration'),
                      ],
                    ),
                  ],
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
              color: scheme.secondary.withOpacity(0.12),
            ),
          ),
          Positioned(
            top: 330,
            right: -90,
            child: _SoftBlob(
              size: 280,
              color: scheme.primary.withOpacity(0.14),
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
            color: Colors.white.withOpacity(0.72),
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
              child: Text(snapshot.mode.label, style: theme.textTheme.titleMedium),
            ),
            Text(
              '${snapshot.gramsPerTenKm} g',
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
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
            backgroundColor: Colors.white.withOpacity(0.58),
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
        color: Colors.white.withOpacity(0.64),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
