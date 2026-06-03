import 'package:ecoroute/models/app_settings.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/models/vehicle_profile.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
  }

  void _updateSettings(AppSettings next) {
    setState(() {
      _settings = next;
    });
    widget.onSettingsChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: <Widget>[
          _SettingsBackground(scheme: scheme),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SectionHeading(
                  eyebrow: 'Preferences',
                  title: 'Adjust the app experience',
                  subtitle:
                      'These preferences tune how route alerts, summaries, and saved live searches behave for each travel mode.',
                ),
                const SizedBox(height: 18),
                GlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Vehicle type settings',
                          style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Select a travel mode below and adjust the settings used when real routes are scored for that vehicle type.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: TravelMode.values
                            .map(
                              (mode) => ChoiceChip(
                                label: Text(mode.label),
                                selected: _settings.settingsMode == mode,
                                selectedColor: scheme.secondary,
                                labelStyle:
                                    theme.textTheme.bodyMedium?.copyWith(
                                  color: _settings.settingsMode == mode
                                      ? scheme.onSecondary
                                      : scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                                onSelected: (_) {
                                  _updateSettings(
                                    _settings.copyWith(
                                      preferredMode: mode,
                                      settingsMode: mode,
                                    ),
                                  );
                                },
                              ),
                            )
                            .toList(growable: false),
                      ),
                      if (_settings.settingsMode == TravelMode.car) ...[
                        const SizedBox(height: 18),
                        Text('Vehicle profile',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<VehicleProfile>(
                          initialValue: _settings.activeModeSettings.vehicleProfile,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.64),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: VehicleProfile.values
                              .map(
                                (profile) => DropdownMenuItem(
                                  value: profile,
                                  child: Text(profile.label),
                                ),
                              )
                              .toList(),
                          onChanged: (profile) {
                            if (profile != null) {
                              _updateSettings(
                                _settings.copyModeSettings(
                                  _settings.settingsMode,
                                  _settings.activeModeSettings.copyWith(
                                    vehicleProfile: profile,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('App behavior', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Currently editing ${_settings.settingsMode.label} preferences.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggle(
                        title: 'Route alerts',
                        subtitle:
                            'Show helpful travel reminders before the commute starts.',
                        value: _settings.activeModeSettings.routeAlertsEnabled,
                        onChanged: (value) {
                          _updateSettings(
                            _settings.copyModeSettings(
                              _settings.settingsMode,
                              _settings.activeModeSettings.copyWith(
                                routeAlertsEnabled: value,
                              ),
                            ),
                          );
                        },
                      ),
                      _SettingsToggle(
                        title: 'Weekly summary',
                        subtitle:
                            'Surface a weekly carbon savings digest in the UI.',
                        value:
                            _settings.activeModeSettings.weeklySummaryEnabled,
                        onChanged: (value) {
                          _updateSettings(
                            _settings.copyModeSettings(
                              _settings.settingsMode,
                              _settings.activeModeSettings.copyWith(
                                weeklySummaryEnabled: value,
                              ),
                            ),
                          );
                        },
                      ),
                      _SettingsToggle(
                        title: 'Auto-save trips',
                        subtitle:
                            'Add frequently used routes to your history automatically.',
                        value: _settings.activeModeSettings.autoSaveTrips,
                        onChanged: (value) {
                          _updateSettings(
                            _settings.copyModeSettings(
                              _settings.settingsMode,
                              _settings.activeModeSettings.copyWith(
                                autoSaveTrips: value,
                              ),
                            ),
                          );
                        },
                      ),
                      _SettingsToggle(
                        title: 'Compact route cards',
                        subtitle:
                            'Use a denser card layout for route and history screens.',
                        value: _settings.activeModeSettings.compactCards,
                        onChanged: (value) {
                          _updateSettings(
                            _settings.copyModeSettings(
                              _settings.settingsMode,
                              _settings.activeModeSettings.copyWith(
                                compactCards: value,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsBackground extends StatelessWidget {
  const _SettingsBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -70,
            left: -70,
            child: _Glow(
              size: 220,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.16),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            bottom: 120,
            right: -60,
            child: _Glow(
              size: 210,
              colors: <Color>[
                scheme.secondary.withValues(alpha: 0.16),
                Colors.transparent,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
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

class _SettingsToggle extends StatelessWidget {
  const _SettingsToggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.64),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(subtitle, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
