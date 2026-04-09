import 'package:ecoroute/data/demo_trips.dart';
import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/route_request.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/route_option_card.dart';
import 'package:ecoroute/presentation/widgets/route_preview_card.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:ecoroute/services/route_planner.dart';
import 'package:flutter/material.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({
    super.key,
    required this.initialPlan,
    required this.planner,
    required this.onPlanChanged,
  });

  final RoutePlan initialPlan;
  final RoutePlanner planner;
  final ValueChanged<RoutePlan> onPlanChanged;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late final TextEditingController _originController;
  late final TextEditingController _destinationController;
  late RoutePlan _plan;
  late TravelMode _mode;
  late int _passengers;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
    _mode = _plan.request.mode;
    _passengers = _plan.request.passengers;
    _originController = TextEditingController(text: _plan.request.origin.label);
    _destinationController =
        TextEditingController(text: _plan.request.destination.label);
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  void _generatePlan() {
    final route = widget.planner.buildPlan(
      RouteRequest(
        origin: LocationPoint(
          label: _originController.text.trim().isEmpty
              ? 'Current location'
              : _originController.text.trim(),
        ),
        destination: LocationPoint(
          label: _destinationController.text.trim().isEmpty
              ? 'Destination'
              : _destinationController.text.trim(),
        ),
        mode: _mode,
        passengers: _passengers,
      ),
    );

    setState(() {
      _plan = route;
    });
    widget.onPlanChanged(route);
  }

  void _applyTemplate(DemoTripTemplate template) {
    setState(() {
      _originController.text = template.origin;
      _destinationController.text = template.destination;
      _mode = template.mode;
      _passengers = template.passengers;
    });
    _generatePlan();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recommended = _plan.recommended;
    final breakdown = recommended.breakdown;
    final savings = _plan.headlineSavingGrams;

    return Stack(
      children: <Widget>[
        _PlannerBackground(scheme: scheme),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _HeroBanner(plan: _plan),
              const SizedBox(height: 24),
              const SectionHeading(
                eyebrow: 'Trip planner',
                title: 'Build a cleaner route recommendation',
                subtitle:
                    'Enter any two locations and compare the default path with a lower-emission alternative.',
              ),
              const SizedBox(height: 16),
              GlassPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Origin', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _originController,
                      decoration: const InputDecoration(
                        hintText: 'Start point',
                        prefixIcon: Icon(Icons.my_location),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Destination', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        hintText: 'Where are you heading?',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Quick demo trips', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: demoTripTemplates
                          .map(
                            (template) => ActionChip(
                              label: Text(template.label),
                              onPressed: () => _applyTemplate(template),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 22),
                    Text('Travel mode', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: TravelMode.values
                          .map(
                            (mode) => ChoiceChip(
                              avatar: Icon(
                                _iconForMode(mode),
                                size: 18,
                                color: _mode == mode
                                    ? scheme.onPrimary
                                    : scheme.onSurface,
                              ),
                              label: Text(mode.label),
                              selected: _mode == mode,
                              selectedColor: scheme.primary,
                              labelStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: _mode == mode
                                    ? scheme.onPrimary
                                    : scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _mode = mode;
                                });
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 22),
                    if (_mode == TravelMode.car ||
                        _mode == TravelMode.twoWheeler) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Passengers',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sharing the ride lowers the footprint per person.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.66),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: <Widget>[
                                IconButton(
                                  onPressed: _passengers > 1
                                      ? () {
                                          setState(() {
                                            _passengers -= 1;
                                          });
                                        }
                                      : null,
                                  icon: const Icon(Icons.remove),
                                ),
                                Text(
                                  '$_passengers',
                                  style: theme.textTheme.titleLarge,
                                ),
                                IconButton(
                                  onPressed: _passengers < 5
                                      ? () {
                                          setState(() {
                                            _passengers += 1;
                                          });
                                        }
                                      : null,
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ] else ...<Widget>[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.66),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.tips_and_updates_outlined,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Shared and zero-emission modes already carry a lower baseline footprint.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _generatePlan,
                        icon: const Icon(Icons.route),
                        label: const Text('Find the lowest-emission route'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const SectionHeading(
                eyebrow: 'Route comparison',
                title: 'Why EcoRoute wins this trip',
                subtitle:
                    'The app compares time, distance, emissions, and stop-go traffic before surfacing a recommendation.',
              ),
              const SizedBox(height: 16),
              RoutePreviewCard(plan: _plan),
              const SizedBox(height: 18),
              ..._plan.options.map(
                (option) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RouteOptionCard(
                    option: option,
                    fastestOption: _plan.fastest,
                  ),
                ),
              ),
              GlassPanel(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    scheme.tertiary.withOpacity(0.2),
                    Colors.white.withOpacity(0.82),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Breakdown for ${recommended.label}',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      savings > 0
                          ? 'This choice avoids $savings g CO2 compared with the fastest route.'
                          : 'This mode is already very low-emission, so alternatives stay close together.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: <Widget>[
                        _BreakdownPill(
                          label: 'Base travel',
                          value: '${breakdown.baseGrams} g',
                        ),
                        _BreakdownPill(
                          label: 'Traffic',
                          value: '+${breakdown.trafficPenaltyGrams} g',
                        ),
                        _BreakdownPill(
                          label: 'Stop-go',
                          value: '+${breakdown.stopAndGoPenaltyGrams} g',
                        ),
                        _BreakdownPill(
                          label: 'Elevation',
                          value: '+${breakdown.elevationPenaltyGrams} g',
                        ),
                        if (breakdown.sharedRideSavingsGrams > 0)
                          _BreakdownPill(
                            label: 'Shared ride',
                            value: '-${breakdown.sharedRideSavingsGrams} g',
                          ),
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

  IconData _iconForMode(TravelMode mode) {
    switch (mode) {
      case TravelMode.car:
        return Icons.directions_car;
      case TravelMode.twoWheeler:
        return Icons.two_wheeler;
      case TravelMode.transit:
        return Icons.directions_bus;
      case TravelMode.walk:
        return Icons.directions_walk;
    }
  }
}

class _PlannerBackground extends StatelessWidget {
  const _PlannerBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -80,
            right: -40,
            child: _GlowOrb(
              size: 220,
              colors: <Color>[
                scheme.primary.withOpacity(0.2),
                scheme.tertiary.withOpacity(0.02),
              ],
            ),
          ),
          Positioned(
            top: 260,
            left: -70,
            child: _GlowOrb(
              size: 190,
              colors: <Color>[
                scheme.secondary.withOpacity(0.18),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            bottom: 110,
            right: -90,
            child: _GlowOrb(
              size: 260,
              colors: <Color>[
                scheme.primary.withOpacity(0.12),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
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

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.plan});

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recommended = plan.recommended;

    return GlassPanel(
      padding: const EdgeInsets.all(24),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          scheme.primary.withOpacity(0.32),
          scheme.tertiary.withOpacity(0.18),
          Colors.white.withOpacity(0.78),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              const _HeroTag(text: 'Low-carbon routing'),
              _HeroTag(
                text:
                    '${plan.request.origin.label} to ${plan.request.destination.label}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Route smarter.\nEmit less.',
            style: theme.textTheme.displayMedium?.copyWith(fontSize: 42),
          ),
          const SizedBox(height: 12),
          Text(
            'EcoRoute compares route alternatives and recommends the cleanest path based on distance, traffic, stops, slope, and travel mode.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _HeroMetric(
                label: 'Saved CO2',
                value: '${plan.headlineSavingGrams} g',
              ),
              _HeroMetric(
                label: 'Cleaner choice',
                value: '${plan.headlineSavingPercent.toStringAsFixed(0)}%',
              ),
              _HeroMetric(
                label: 'Best score',
                value: '${recommended.ecoScore}/100',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.56),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 118,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.56),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _BreakdownPill extends StatelessWidget {
  const _BreakdownPill({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 142,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.66),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
