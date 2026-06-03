import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RoutePreviewCard extends StatelessWidget {
  const RoutePreviewCard({
    super.key,
    required this.plan,
  });

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allPoints = plan.mapPoints;
    final startPoint = plan.options.first.pathPoints.first;
    final endPoint = plan.options.first.pathPoints.last;
    final routeKey =
        '${plan.request.origin.label}-${plan.request.destination.label}-${plan.generatedAt.microsecondsSinceEpoch}';

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${plan.request.origin.label} to ${plan.request.destination.label}',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${plan.routeSourceLabel} with ${plan.alternativesCount} option${plan.alternativesCount == 1 ? '' : 's'} plotted on OpenStreetMap tiles.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  plan.routeSourceLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: AspectRatio(
              aspectRatio: 1.45,
              child: Stack(
                children: <Widget>[
                  FlutterMap(
                    key: ValueKey<String>(routeKey),
                    options: MapOptions(
                      initialCameraFit: CameraFit.coordinates(
                        coordinates: allPoints,
                        padding: const EdgeInsets.all(32),
                        maxZoom: 14.5,
                      ),
                      minZoom: 3,
                      maxZoom: 18,
                    ),
                    children: <Widget>[
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.ecoroute',
                        maxZoom: 19,
                      ),
                      PolylineLayer(
                        polylines: plan.options
                            .map(
                              (option) => Polyline(
                                points: option.pathPoints,
                                strokeWidth: option.isRecommended ? 6.5 : 4.2,
                                color:
                                    _routeColor(option.id, scheme).withValues(
                                  alpha: option.isRecommended ? 0.95 : 0.75,
                                ),
                                borderStrokeWidth:
                                    option.isRecommended ? 3.2 : 2.4,
                                borderColor:
                                    Colors.white.withValues(alpha: 0.9),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      MarkerLayer(
                        markers: <Marker>[
                          _buildMarker(
                            point: startPoint,
                            icon: Icons.trip_origin,
                            color: scheme.onSurface,
                            label: 'Start',
                          ),
                          _buildMarker(
                            point: endPoint,
                            icon: Icons.flag_rounded,
                            color: scheme.primary,
                            label: 'End',
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.public, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Map data by OpenStreetMap contributors',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            children: plan.options
                .map(
                  (option) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _routeColor(option.id, scheme),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${option.label}: ${option.durationLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  Marker _buildMarker({
    required LatLng point,
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Marker(
      point: point,
      width: 86,
      height: 62,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              shape: BoxShape.circle,
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 18),
          ),
        ],
      ),
    );
  }

  static Color _routeColor(String id, ColorScheme scheme) {
    switch (id) {
      case 'fastest':
        return scheme.secondary;
      case 'balanced':
      case 'real-1':
        return const Color(0xFF827A22);
      case 'eco':
      case 'real-2':
        return scheme.primary;
      default:
        return scheme.primary;
    }
  }
}
