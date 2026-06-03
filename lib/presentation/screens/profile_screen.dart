import 'package:ecoroute/models/app_settings.dart';
import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/presentation/widgets/section_heading.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.settings,
    required this.onOpenSettings,
  });

  final DemoUser user;
  final AppSettings settings;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Stack(
      children: <Widget>[
        _ProfileBackground(scheme: scheme),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeading(
                eyebrow: 'Profile',
                title: 'Personalize the commute experience',
                subtitle:
                    'Account preferences shape how live route searches are scored, saved, and summarized.',
              ),
              const SizedBox(height: 18),
              GlassPanel(
                padding: const EdgeInsets.all(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    scheme.primary.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.86),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 28,
                          backgroundColor:
                              scheme.primary.withValues(alpha: 0.14),
                          foregroundColor: scheme.primary,
                          child: Text(
                            user.initials,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(user.fullName,
                                  style: theme.textTheme.titleLarge),
                              const SizedBox(height: 2),
                              Text(user.email,
                                  style: theme.textTheme.bodyMedium),
                              const SizedBox(height: 8),
                              Text(
                                '${user.title} in ${user.homeCity}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onOpenSettings,
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: <Widget>[
                        _ProfileStat(
                          label: 'Eco percentile',
                          value: 'Top ${100 - user.ecoPercentile}%',
                        ),
                        _ProfileStat(
                          label: 'Consistency',
                          value: 'Top ${100 - user.consistencyPercentile}%',
                        ),
                        _ProfileStat(
                          label: 'Preferred mode',
                          value: settings.preferredMode.label,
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
                    Text('Travel profile snapshot',
                        style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    const _ProfileRow(
                      icon: Icons.flag_outlined,
                      title: 'Current goal',
                      detail:
                          'Use live route comparison to choose lower-emission trips at least four days each week.',
                    ),
                    const SizedBox(height: 14),
                    _ProfileRow(
                      icon: Icons.insights_outlined,
                      title: 'Standing',
                      detail:
                          '${user.firstName} ranks in the ${user.ecoPercentile}th percentile for lower-emission commuting patterns among active users.',
                    ),
                    const SizedBox(height: 14),
                    _ProfileRow(
                      icon: Icons.alt_route_outlined,
                      title: 'Routine strength',
                      detail:
                          '${user.firstName} repeats preferred commute patterns ${user.weeklyEcoTrips} times each week with a ${user.streakDays}-day streak.',
                    ),
                    const SizedBox(height: 14),
                    _ProfileRow(
                      icon: Icons.tune_outlined,
                      title: 'Preference setup',
                      detail:
                          'Alerts are ${settings.activeModeSettings.routeAlertsEnabled ? 'on' : 'off'}, weekly summaries are ${settings.activeModeSettings.weeklySummaryEnabled ? 'on' : 'off'}, and auto-save is ${settings.activeModeSettings.autoSaveTrips ? 'enabled' : 'disabled'}.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text('Open settings'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileBackground extends StatelessWidget {
  const _ProfileBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -80,
            right: -50,
            child: _Aura(
              size: 230,
              colors: <Color>[
                scheme.secondary.withValues(alpha: 0.16),
                Colors.transparent,
              ],
            ),
          ),
          Positioned(
            bottom: 150,
            left: -70,
            child: _Aura(
              size: 220,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.16),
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

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 148,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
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

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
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
