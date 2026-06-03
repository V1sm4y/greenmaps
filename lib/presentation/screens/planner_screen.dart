import 'dart:async';

import 'package:ecoroute/data/demo_trips.dart';
import 'package:ecoroute/models/app_settings.dart';
import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/location_point.dart';
import 'package:ecoroute/models/route_option.dart';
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
    required this.user,
    required this.settings,
    this.onTrackJourney,
  });

  final RoutePlan initialPlan;
  final RoutePlanner planner;
  final ValueChanged<RoutePlan> onPlanChanged;
  final DemoUser user;
  final AppSettings settings;

  /// Called when the user taps "Start Navigation" on a route option card.
  final ValueChanged<RouteOption>? onTrackJourney;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late final TextEditingController _originController;
  late final TextEditingController _destinationController;
  late RoutePlan _plan;
  late TravelMode _mode;
  late int _passengers;
  Timer? _originSearchTimer;
  Timer? _destinationSearchTimer;
  LocationPoint? _selectedOrigin;
  LocationPoint? _selectedDestination;
  List<LocationPoint> _originSuggestions = const <LocationPoint>[];
  List<LocationPoint> _destinationSuggestions = const <LocationPoint>[];
  bool _isPlanning = false;
  String? _plannerError;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
    _mode = _plan.request.mode;
    _passengers = _plan.request.passengers;
    _selectedOrigin = _plan.request.origin;
    _selectedDestination = _plan.request.destination;
    _originController = TextEditingController(text: _plan.request.origin.label);
    _destinationController =
        TextEditingController(text: _plan.request.destination.label);
  }

  @override
  void didUpdateWidget(covariant PlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPlan.generatedAt == widget.initialPlan.generatedAt) {
      return;
    }

    _plan = widget.initialPlan;
    _mode = _plan.request.mode;
    _passengers = _plan.request.passengers;
    _selectedOrigin = _plan.request.origin;
    _selectedDestination = _plan.request.destination;
    _originController.text = _plan.request.origin.label;
    _destinationController.text = _plan.request.destination.label;
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _originSearchTimer?.cancel();
    _destinationSearchTimer?.cancel();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    FocusScope.of(context).unfocus();
    final originText = _originController.text.trim();
    final destinationText = _destinationController.text.trim();

    if (originText.isEmpty || destinationText.isEmpty) {
      setState(() {
        _plannerError = 'Enter both an origin and a destination.';
      });
      return;
    }

    setState(() {
      _isPlanning = true;
      _plannerError = null;
      _originSuggestions = const <LocationPoint>[];
      _destinationSuggestions = const <LocationPoint>[];
    });

    try {
      final route = await widget.planner.buildRealPlan(
        RouteRequest(
          origin: _matchingSelectedPoint(_selectedOrigin, originText),
          destination:
              _matchingSelectedPoint(_selectedDestination, destinationText),
          mode: _mode,
          passengers: _passengers,
          vehicleProfile: widget.settings.modeSettings[_mode]?.vehicleProfile,
        ),
      );

      if (!mounted) {
        return;
      }
      setState(() {
        _plan = route;
        _selectedOrigin = route.request.origin;
        _selectedDestination = route.request.destination;
        _originController.text = route.request.origin.label;
        _destinationController.text = route.request.destination.label;
      });
      widget.onPlanChanged(route);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _plannerError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPlanning = false;
        });
      }
    }
  }

  void _applyTemplate(DemoTripTemplate template) {
    setState(() {
      _originController.text = template.origin;
      _destinationController.text = template.destination;
      _selectedOrigin = null;
      _selectedDestination = null;
      _mode = template.mode;
      _passengers = template.passengers;
    });
    _generatePlan();
  }

  LocationPoint _matchingSelectedPoint(LocationPoint? selected, String text) {
    if (selected == null || selected.label != text) {
      return LocationPoint(label: text);
    }
    return selected;
  }

  void _scheduleLocationSearch({
    required String query,
    required bool isOrigin,
  }) {
    if (isOrigin) {
      _selectedOrigin = null;
      _originSearchTimer?.cancel();
    } else {
      _selectedDestination = null;
      _destinationSearchTimer?.cancel();
    }

    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() {
        if (isOrigin) {
          _originSuggestions = const <LocationPoint>[];
        } else {
          _destinationSuggestions = const <LocationPoint>[];
        }
      });
      return;
    }

    final timer = Timer(const Duration(milliseconds: 450), () async {
      try {
        final results = await widget.planner.searchLocations(trimmed);
        if (!mounted) {
          return;
        }
        setState(() {
          if (isOrigin && _originController.text.trim() == trimmed) {
            _originSuggestions = results;
          }
          if (!isOrigin && _destinationController.text.trim() == trimmed) {
            _destinationSuggestions = results;
          }
        });
      } catch (_) {
        if (!mounted) {
          return;
        }
        setState(() {
          if (isOrigin) {
            _originSuggestions = const <LocationPoint>[];
          } else {
            _destinationSuggestions = const <LocationPoint>[];
          }
        });
      }
    });

    if (isOrigin) {
      _originSearchTimer = timer;
    } else {
      _destinationSearchTimer = timer;
    }
  }

  void _selectSuggestion(LocationPoint location, {required bool isOrigin}) {
    setState(() {
      if (isOrigin) {
        _selectedOrigin = location;
        _originController.text = location.label;
        _originSuggestions = const <LocationPoint>[];
      } else {
        _selectedDestination = location;
        _destinationController.text = location.label;
        _destinationSuggestions = const <LocationPoint>[];
      }
      _plannerError = null;
    });
    FocusScope.of(context).unfocus();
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
              _HeroBanner(
                plan: _plan,
                user: widget.user,
              ),
              const SizedBox(height: 18),
              _SavingsSummaryCard(
                user: widget.user,
                plan: _plan,
              ),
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
                        hintText: 'Search a real start point',
                        prefixIcon: Icon(Icons.my_location),
                      ),
                      onChanged: (value) => _scheduleLocationSearch(
                        query: value,
                        isOrigin: true,
                      ),
                    ),
                    _LocationSuggestionList(
                      suggestions: _originSuggestions,
                      onSelected: (location) =>
                          _selectSuggestion(location, isOrigin: true),
                    ),
                    const SizedBox(height: 18),
                    Text('Destination', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        hintText: 'Search a real destination',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      onChanged: (value) => _scheduleLocationSearch(
                        query: value,
                        isOrigin: false,
                      ),
                    ),
                    _LocationSuggestionList(
                      suggestions: _destinationSuggestions,
                      onSelected: (location) =>
                          _selectSuggestion(location, isOrigin: false),
                    ),
                    const SizedBox(height: 18),
                    Text('Quick trip ideas',
                        style: theme.textTheme.titleMedium),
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
                              color: Colors.white.withValues(alpha: 0.66),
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
                          color: Colors.white.withValues(alpha: 0.66),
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
                    if (_plannerError != null) ...<Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          _plannerError!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onErrorContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isPlanning ? null : _generatePlan,
                        icon: _isPlanning
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              )
                            : const Icon(Icons.route),
                        label: Text(
                          _isPlanning
                              ? 'Fetching real routes...'
                              : 'Find real low-emission routes',
                        ),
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
                    onTrackPressed: widget.onTrackJourney != null
                        ? () => widget.onTrackJourney!(option)
                        : null,
                  ),
                ),
              ),
              GlassPanel(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    scheme.tertiary.withValues(alpha: 0.2),
                    Colors.white.withValues(alpha: 0.82),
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
                scheme.primary.withValues(alpha: 0.2),
                scheme.tertiary.withValues(alpha: 0.02),
              ],
            ),
          ),
          Positioned(
            top: 260,
            left: -70,
            child: _GlowOrb(
              size: 190,
              colors: <Color>[
                scheme.secondary.withValues(alpha: 0.18),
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
                scheme.primary.withValues(alpha: 0.12),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationSuggestionList extends StatelessWidget {
  const _LocationSuggestionList({
    required this.suggestions,
    required this.onSelected,
  });

  final List<LocationPoint> suggestions;
  final ValueChanged<LocationPoint> onSelected;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
        ),
        child: Column(
          children: suggestions
              .map(
                (location) => InkWell(
                  onTap: () => onSelected(location),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.place_outlined,
                          color: scheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            location.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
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
  const _HeroBanner({
    required this.plan,
    required this.user,
  });

  final RoutePlan plan;
  final DemoUser user;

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
          scheme.primary.withValues(alpha: 0.32),
          scheme.tertiary.withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.78),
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
              _HeroTag(text: '${user.firstName}\'s dashboard'),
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

class _SavingsSummaryCard extends StatelessWidget {
  const _SavingsSummaryCard({
    required this.user,
    required this.plan,
  });

  final DemoUser user;
  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lifetimeSavedGrams =
        user.lifetimeCarbonSavedGrams + plan.headlineSavingGrams;
    final projectedWeeklyGrams = plan.headlineSavingGrams * user.weeklyEcoTrips;
    final updatedTripCount = user.greenerTripsCompleted + 1;

    return GlassPanel(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          scheme.primary.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.84),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 24,
                backgroundColor: scheme.primary.withValues(alpha: 0.14),
                foregroundColor: scheme.primary,
                child: Text(user.initials),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${user.firstName}, here is what you have saved',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _AccountMetric(
                label: 'CO2 avoided',
                value: _formatImpact(lifetimeSavedGrams),
                detail: 'Lifetime total including this route.',
              ),
              _AccountMetric(
                label: 'Fuel spend saved',
                value: 'INR ${user.lifetimeFuelSavingsInr.toStringAsFixed(0)}',
                detail: 'Based on your recent route history.',
              ),
              _AccountMetric(
                label: 'This route per week',
                value: _formatImpact(projectedWeeklyGrams),
                detail: 'If repeated ${user.weeklyEcoTrips} times each week.',
              ),
              _AccountMetric(
                label: 'Greener trips',
                value: '$updatedTripCount',
                detail: '${user.streakDays}-day lower-emission streak.',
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
        color: Colors.white.withValues(alpha: 0.56),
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
        color: Colors.white.withValues(alpha: 0.56),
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
        color: Colors.white.withValues(alpha: 0.66),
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

class _AccountMetric extends StatelessWidget {
  const _AccountMetric({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 152,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(detail, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

String _formatImpact(int grams) {
  if (grams >= 1000) {
    final digits = grams >= 10000 ? 0 : 1;
    return '${(grams / 1000).toStringAsFixed(digits)} kg';
  }
  return '$grams g';
}
