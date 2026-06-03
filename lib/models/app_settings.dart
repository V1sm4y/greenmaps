import 'package:ecoroute/models/travel_mode.dart';
import 'package:ecoroute/models/vehicle_profile.dart';

class ModeSettings {
  const ModeSettings({
    required this.routeAlertsEnabled,
    required this.weeklySummaryEnabled,
    required this.autoSaveTrips,
    required this.compactCards,
    required this.vehicleProfile,
  });

  final bool routeAlertsEnabled;
  final bool weeklySummaryEnabled;
  final bool autoSaveTrips;
  final bool compactCards;
  final VehicleProfile vehicleProfile;

  factory ModeSettings.defaults() {
    return const ModeSettings(
      routeAlertsEnabled: true,
      weeklySummaryEnabled: true,
      autoSaveTrips: true,
      compactCards: false,
      vehicleProfile: VehicleProfile.petrol,
    );
  }

  ModeSettings copyWith({
    bool? routeAlertsEnabled,
    bool? weeklySummaryEnabled,
    bool? autoSaveTrips,
    bool? compactCards,
    VehicleProfile? vehicleProfile,
  }) {
    return ModeSettings(
      routeAlertsEnabled: routeAlertsEnabled ?? this.routeAlertsEnabled,
      weeklySummaryEnabled: weeklySummaryEnabled ?? this.weeklySummaryEnabled,
      autoSaveTrips: autoSaveTrips ?? this.autoSaveTrips,
      compactCards: compactCards ?? this.compactCards,
      vehicleProfile: vehicleProfile ?? this.vehicleProfile,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'routeAlertsEnabled': routeAlertsEnabled,
      'weeklySummaryEnabled': weeklySummaryEnabled,
      'autoSaveTrips': autoSaveTrips,
      'compactCards': compactCards,
      'vehicleProfile': vehicleProfile.name,
    };
  }

  factory ModeSettings.fromJson(Map<String, dynamic> json) {
    return ModeSettings(
      routeAlertsEnabled: json['routeAlertsEnabled'] as bool? ?? true,
      weeklySummaryEnabled: json['weeklySummaryEnabled'] as bool? ?? true,
      autoSaveTrips: json['autoSaveTrips'] as bool? ?? true,
      compactCards: json['compactCards'] as bool? ?? false,
      vehicleProfile: VehicleProfile.values.firstWhere(
        (e) => e.name == json['vehicleProfile'],
        orElse: () => VehicleProfile.petrol,
      ),
    );
  }
}

class AppSettings {
  const AppSettings({
    required this.preferredMode,
    required this.settingsMode,
    required this.modeSettings,
  });

  final TravelMode preferredMode;
  final TravelMode settingsMode;
  final Map<TravelMode, ModeSettings> modeSettings;

  factory AppSettings.initial() {
    return AppSettings(
      preferredMode: TravelMode.transit,
      settingsMode: TravelMode.transit,
      modeSettings: <TravelMode, ModeSettings>{
        TravelMode.car: ModeSettings.defaults(),
        TravelMode.twoWheeler: ModeSettings.defaults(),
        TravelMode.transit: ModeSettings.defaults(),
        TravelMode.walk: ModeSettings.defaults(),
      },
    );
  }

  ModeSettings get activeModeSettings =>
      modeSettings[settingsMode] ?? ModeSettings.defaults();

  AppSettings copyWith({
    TravelMode? preferredMode,
    TravelMode? settingsMode,
    Map<TravelMode, ModeSettings>? modeSettings,
  }) {
    return AppSettings(
      preferredMode: preferredMode ?? this.preferredMode,
      settingsMode: settingsMode ?? this.settingsMode,
      modeSettings: modeSettings ?? this.modeSettings,
    );
  }

  AppSettings copyModeSettings(
    TravelMode mode,
    ModeSettings settings,
  ) {
    return copyWith(
      modeSettings: <TravelMode, ModeSettings>{
        ...modeSettings,
        mode: settings,
      },
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'preferredMode': preferredMode.name,
      'settingsMode': settingsMode.name,
      'modeSettings': modeSettings.map(
        (mode, settings) => MapEntry(mode.name, settings.toJson()),
      ),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeSettingsJson =
        json['modeSettings'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final modeSettings = <TravelMode, ModeSettings>{};
    for (final mode in TravelMode.values) {
      final raw = modeSettingsJson[mode.name];
      if (raw is Map<String, dynamic>) {
        modeSettings[mode] = ModeSettings.fromJson(raw);
      } else {
        modeSettings[mode] = ModeSettings.defaults();
      }
    }

    return AppSettings(
      preferredMode: TravelMode.values.firstWhere(
        (mode) => mode.name == json['preferredMode'],
        orElse: () => TravelMode.transit,
      ),
      settingsMode: TravelMode.values.firstWhere(
        (mode) => mode.name == json['settingsMode'],
        orElse: () => TravelMode.transit,
      ),
      modeSettings: modeSettings,
    );
  }
}
