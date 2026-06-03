import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:flutter/material.dart';

class MethodologyScreen extends StatelessWidget {
  const MethodologyScreen({
    super.key,
    required this.plan,
    required this.user,
  });

  final RoutePlan plan;
  final DemoUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Stack(
      children: <Widget>[
        _MethodBackground(scheme: scheme),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeading(
                eyebrow: 'Methodology',
                title: 'How the live routing model works',
                subtitle:
                    'EcoRoute now combines live place search, real route geometry, and a transparent carbon scoring model.',
              ),
              const SizedBox(height: 18),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('How EcoRoute decides',
                        style: theme.textTheme.titleLarge),
                    const SizedBox(height: 14),
                    const _MethodStep(
                      number: '01',
                      title: 'Search real locations',
                      detail:
                          'Nominatim resolves typed origin and destination names into latitude and longitude coordinates.',
                    ),
                    const SizedBox(height: 16),
                    const _MethodStep(
                      number: '02',
                      title: 'Fetch route alternatives',
                      detail:
                          'OSRM returns road geometry, distance, duration, and alternative paths for the resolved coordinates.',
                    ),
                    const SizedBox(height: 16),
                    const _MethodStep(
                      number: '03',
                      title: 'Estimate emissions for each path',
                      detail:
                          'Every route gets a footprint estimate based on real distance, ETA-derived traffic drag, stop density, elevation proxy, and selected travel mode.',
                    ),
                    const SizedBox(height: 16),
                    const _MethodStep(
                      number: '04',
                      title: 'Recommend the cleanest option',
                      detail:
                          'The result screen compares the route options and highlights the best low-carbon trade-off for the user.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GlassPanel(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    scheme.primary.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.82),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Scoring formula', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Text(
                      'Estimated CO2 = base distance emissions + congestion penalty + stop-go penalty + elevation penalty - shared ride savings',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: const <Widget>[
                        _FactorChip(
                          title: 'Source',
                          detail: 'Nominatim + OSRM provide live route inputs.',
                        ),
                        _FactorChip(
                          title: 'Distance',
                          detail: 'OSRM distance raises base fuel use.',
                        ),
                        _FactorChip(
                          title: 'Traffic',
                          detail: 'Congestion increases idling and fuel burn.',
                        ),
                        _FactorChip(
                          title: 'Stops',
                          detail: 'Repeated braking makes routes dirtier.',
                        ),
                        _FactorChip(
                          title: 'Elevation',
                          detail: 'Climbs need extra energy.',
                        ),
                        _FactorChip(
                          title: 'Occupancy',
                          detail: 'Shared rides lower impact per person.',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Production upgrade roadmap',
                        style: theme.textTheme.titleLarge),
                    const SizedBox(height: 14),
                    const _RoadmapTile(
                      title: 'Authenticated routing provider',
                      detail:
                          'Move from public no-key endpoints to a paid provider or hosted OSRM instance with usage limits and monitoring.',
                    ),
                    const SizedBox(height: 12),
                    const _RoadmapTile(
                      title: 'Production place autocomplete',
                      detail:
                          'Add debounced autocomplete with saved favorites, recent searches, and stronger address disambiguation.',
                    ),
                    const SizedBox(height: 12),
                    const _RoadmapTile(
                      title: 'Vehicle profiles and fuel types',
                      detail:
                          'Support petrol, diesel, hybrid, EV, and occupancy-aware calculations.',
                    ),
                    const SizedBox(height: 12),
                    const _RoadmapTile(
                      title: 'Saved trip history and analytics',
                      detail:
                          'Track how much carbon the user avoids over a week, month, or semester.',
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

class _MethodBackground extends StatelessWidget {
  const _MethodBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -60,
            right: -60,
            child: _Aura(
              size: 210,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.15),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            bottom: 160,
            left: -80,
            child: _Aura(
              size: 240,
              colors: <Color>[
                scheme.secondary.withValues(alpha: 0.12),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Aura extends StatelessWidget {
  const _Aura({
    required this.size,
    required this.colors,
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    );
  }
}

class _MethodStep extends StatelessWidget {
  const _MethodStep({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary),
          ),
        ),
        const SizedBox(width: 14),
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

class _FactorChip extends StatelessWidget {
  const _FactorChip({
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(detail, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _RoadmapTile extends StatelessWidget {
  const _RoadmapTile({
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Icon(Icons.check_circle_outline),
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
