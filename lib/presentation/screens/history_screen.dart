import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/models/user_trip_entry.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:ecoroute/services/trip_repository.dart';
import 'package:flutter/material.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.user,
    required this.tripRepository,
  });

  final DemoUser user;
  final TripRepository tripRepository;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late List<UserTripEntry> _trips;

  @override
  void initState() {
    super.initState();
    _trips = widget.tripRepository.loadTrips(widget.user.id);
    _loadLatestTrips();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _trips = widget.tripRepository.loadTrips(widget.user.id);
    _loadLatestTrips();
  }

  void _refreshTrips() {
    setState(() {
      _trips = widget.tripRepository.loadTrips(widget.user.id);
    });
  }

  Future<void> _loadLatestTrips() async {
    final trips = await widget.tripRepository.refreshTrips(widget.user.id);
    if (!mounted) {
      return;
    }
    setState(() {
      _trips = trips;
    });
  }

  Future<void> _toggleFavorite(String tripId) async {
    await widget.tripRepository.toggleFavorite(
      userId: widget.user.id,
      tripId: tripId,
    );
    _refreshTrips();
  }

  Future<void> _removeTrip(String tripId) async {
    await widget.tripRepository.removeTrip(
      userId: widget.user.id,
      tripId: tripId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Trip removed from history.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _refreshTrips();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final savedRoutes = _trips.where((entry) => entry.favorite).length;
    final totalSavedGrams =
        _trips.fold<int>(0, (total, entry) => total + entry.savedGrams);

    return Stack(
      children: <Widget>[
        _HistoryBackground(scheme: scheme),
        _trips.isEmpty
            ? _EmptyState(scheme: scheme, theme: theme)
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SectionHeading(
                      eyebrow: 'Route history',
                      title: 'Your tracked journeys',
                      subtitle:
                          'All routes you have tracked are saved here. Pin your favorites for quick access.',
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: <Widget>[
                        _HistoryMetric(
                          label: 'Saved routes',
                          value: '$savedRoutes',
                          detail: 'Pinned routes ready for quick reuse.',
                          accent: scheme.primary,
                          icon: Icons.bookmark_outline,
                        ),
                        _HistoryMetric(
                          label: 'Trips tracked',
                          value: '${_trips.length}',
                          detail: 'Total logged journeys in your history.',
                          accent: scheme.secondary,
                          icon: Icons.history,
                        ),
                        _HistoryMetric(
                          label: 'CO2 avoided',
                          value: _formatImpact(totalSavedGrams),
                          detail:
                              'Combined estimated savings across tracked trips.',
                          accent: scheme.tertiary,
                          icon: Icons.eco_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    GlassPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Route library',
                              style: theme.textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text(
                            '${widget.user.firstName} has logged ${_trips.length} trip${_trips.length == 1 ? '' : 's'} so far.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          ..._trips.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _TripEntryCard(
                                entry: entry,
                                onToggleFavorite: () =>
                                    _toggleFavorite(entry.id),
                                onRemove: () => _removeTrip(entry.id),
                              ),
                            ),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.scheme,
    required this.theme,
  });

  final ColorScheme scheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bookmark_add_outlined,
                size: 40,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No tracked routes yet',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Search for a route in the Planner tab, then tap "Track Journey" on any route option to start logging your trips.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryBackground extends StatelessWidget {
  const _HistoryBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -60,
            left: -80,
            child: _GlowBlob(
              size: 210,
              colors: <Color>[
                scheme.tertiary.withValues(alpha: 0.18),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            top: 280,
            right: -70,
            child: _GlowBlob(
              size: 240,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.14),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({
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

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 170,
      child: GlassPanel(
        padding: const EdgeInsets.all(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: 0.18),
            Colors.white.withValues(alpha: 0.82),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: accent),
            const SizedBox(height: 12),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(detail, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _TripEntryCard extends StatelessWidget {
  const _TripEntryCard({
    required this.entry,
    required this.onToggleFavorite,
    required this.onRemove,
  });

  final UserTripEntry entry;
  final VoidCallback onToggleFavorite;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = _modeColor(entry.mode, scheme);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(_modeIcon(entry.mode), color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(entry.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(entry.subtitle, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(entry.kindLabel, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              if (entry.distanceLabel != null)
                _Pill(label: entry.distanceLabel!),
              if (entry.durationLabel != null)
                _Pill(label: entry.durationLabel!),
              _Pill(label: _formatImpact(entry.savedGrams)),
              _Pill(label: _formatTimestamp(entry.timestamp)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              InkWell(
                onTap: onToggleFavorite,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        entry.favorite
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        size: 20,
                        color: entry.favorite
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        entry.favorite ? 'Pinned' : 'Pin',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: entry.favorite
                              ? scheme.primary
                              : scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: scheme.error,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Remove',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _modeColor(TravelMode mode, ColorScheme scheme) {
    switch (mode) {
      case TravelMode.car:
        return scheme.secondary;
      case TravelMode.twoWheeler:
        return const Color(0xFFBA8D3D);
      case TravelMode.transit:
        return scheme.primary;
      case TravelMode.walk:
        return scheme.tertiary;
    }
  }

  IconData _modeIcon(TravelMode mode) {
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

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: theme.textTheme.bodySmall),
    );
  }
}

String _formatImpact(int grams) {
  if (grams >= 1000) {
    final digits = grams >= 10000 ? 0 : 1;
    return '${(grams / 1000).toStringAsFixed(digits)} kg saved';
  }
  return '$grams g saved';
}

String _formatTimestamp(DateTime timestamp) {
  final now = DateTime.now();
  final difference = now.difference(timestamp);

  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';

  return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
}
