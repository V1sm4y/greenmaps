import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:flutter/material.dart';

class RoutePreviewCard extends StatelessWidget {
  const RoutePreviewCard({
    super.key,
    required this.plan,
  });

  final RoutePlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = Theme.of(context).colorScheme;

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
                      'Stylized route lines show how EcoRoute diverts away from the most congestion-heavy path.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Live concept',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1.45,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF4EFE4),
                borderRadius: BorderRadius.circular(26),
              ),
              child: CustomPaint(
                painter: _RoutePainter(
                  options: plan.options,
                  scheme: scheme,
                ),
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

  static Color _routeColor(String id, ColorScheme scheme) {
    switch (id) {
      case 'fastest':
        return scheme.secondary;
      case 'balanced':
        return const Color(0xFF827A22);
      case 'eco':
        return scheme.primary;
      default:
        return scheme.primary;
    }
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({
    required this.options,
    required this.scheme,
  });

  final List<RouteOption> options;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = scheme.primary.withOpacity(0.08);

    for (var i = 1; i < 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(18, y), Offset(size.width - 18, y), gridPaint);
    }

    final start = Offset(30, size.height - 28);
    final end = Offset(size.width - 34, 28);

    for (var index = 0; index < options.length; index++) {
      final option = options[index];
      final color = RoutePreviewCard._routeColor(option.id, scheme);
      final bend = size.height * (0.28 + option.trafficIndex / 260);
      final offsetDelta = index * 8.0;
      final endLift = option.distanceKm * 1.4;

      final shadowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = option.isRecommended ? 12 : 9
        ..color = Colors.white.withOpacity(0.75);

      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = option.isRecommended ? 7 : 4.8
        ..color = color.withOpacity(option.isRecommended ? 0.98 : 0.72);

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
          size.width * 0.22,
          size.height - bend - offsetDelta,
          size.width * 0.7,
          size.height * 0.3 + endLift + offsetDelta,
          end.dx,
          end.dy,
        );

      canvas.drawPath(path, shadowPaint);
      canvas.drawPath(path, linePaint);
    }

    final startPaint = Paint()..color = scheme.onSurface;
    final endPaint = Paint()..color = scheme.primary;
    canvas.drawCircle(start, 7, startPaint);
    canvas.drawCircle(end, 9, endPaint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.options != options || oldDelegate.scheme != scheme;
  }
}
