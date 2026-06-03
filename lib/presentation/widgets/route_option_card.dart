import 'dart:math';

import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:flutter/material.dart';

class RouteOptionCard extends StatelessWidget {
  const RouteOptionCard({
    super.key,
    required this.option,
    required this.fastestOption,
    this.onTrackPressed,
  });

  final RouteOption option;
  final RouteOption fastestOption;

  /// When provided, a "Track Journey" button is rendered at the bottom of the
  /// card. The callback fires when the user taps the button.
  final VoidCallback? onTrackPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _accentForOption(context, option.id);
    final savedGrams =
        max(0, fastestOption.emissionGrams - option.emissionGrams);

    return GlassPanel(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          accent.withValues(alpha: option.isRecommended ? 0.24 : 0.14),
          Colors.white.withValues(alpha: 0.84),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(option.label, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text(option.summary, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (option.isRecommended)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Recommended',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    '${option.ecoScore}/100',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: accent,
                    ),
                  ),
                  Text('eco score', style: theme.textTheme.bodySmall),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _MetricTile(label: 'ETA', value: option.durationLabel),
              _MetricTile(label: 'Distance', value: option.distanceLabel),
              _MetricTile(
                label: 'CO2',
                value: '${option.emissionKg.toStringAsFixed(2)} kg',
              ),
              _MetricTile(
                label: 'Stops',
                value: '${option.stopCount}',
              ),
            ],
          ),
          if (savedGrams > 0) ...<Widget>[
            const SizedBox(height: 14),
            Text(
              'Saves $savedGrams g CO2 versus the fastest option.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: option.highlights
                .map(
                  (highlight) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(highlight, style: theme.textTheme.bodySmall),
                  ),
                )
                .toList(growable: false),
          ),
          if (onTrackPressed != null) ...<Widget>[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTrackPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.navigation_rounded, size: 20),
                label: const Text('Start Navigation'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _accentForOption(BuildContext context, String optionId) {
    final scheme = Theme.of(context).colorScheme;
    switch (optionId) {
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 130,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(22),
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
