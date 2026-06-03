import 'package:ecoroute/models/travel_mode.dart';

class UserTripEntry {
  const UserTripEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.mode,
    required this.savedGrams,
    required this.lastUsedLabel,
    required this.weeklyRepeats,
    required this.favorite,
    required this.kindLabel,
    required this.timestamp,
    this.distanceLabel,
    this.durationLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final TravelMode mode;
  final int savedGrams;
  final String lastUsedLabel;
  final int weeklyRepeats;
  final bool favorite;
  final String kindLabel;
  final DateTime timestamp;
  final String? distanceLabel;
  final String? durationLabel;

  UserTripEntry copyWith({
    String? id,
    String? title,
    String? subtitle,
    TravelMode? mode,
    int? savedGrams,
    String? lastUsedLabel,
    int? weeklyRepeats,
    bool? favorite,
    String? kindLabel,
    DateTime? timestamp,
    String? distanceLabel,
    String? durationLabel,
  }) {
    return UserTripEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      mode: mode ?? this.mode,
      savedGrams: savedGrams ?? this.savedGrams,
      lastUsedLabel: lastUsedLabel ?? this.lastUsedLabel,
      weeklyRepeats: weeklyRepeats ?? this.weeklyRepeats,
      favorite: favorite ?? this.favorite,
      kindLabel: kindLabel ?? this.kindLabel,
      timestamp: timestamp ?? this.timestamp,
      distanceLabel: distanceLabel ?? this.distanceLabel,
      durationLabel: durationLabel ?? this.durationLabel,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'mode': mode.name,
      'savedGrams': savedGrams,
      'lastUsedLabel': lastUsedLabel,
      'weeklyRepeats': weeklyRepeats,
      'favorite': favorite,
      'kindLabel': kindLabel,
      'timestamp': timestamp.toIso8601String(),
      'distanceLabel': distanceLabel,
      'durationLabel': durationLabel,
    };
  }

  factory UserTripEntry.fromJson(Map<String, dynamic> json) {
    return UserTripEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      mode: TravelMode.values.firstWhere(
        (mode) => mode.name == json['mode'],
        orElse: () => TravelMode.car,
      ),
      savedGrams: json['savedGrams'] as int,
      lastUsedLabel: json['lastUsedLabel'] as String,
      weeklyRepeats: json['weeklyRepeats'] as int,
      favorite: json['favorite'] as bool,
      kindLabel: json['kindLabel'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      distanceLabel: json['distanceLabel'] as String?,
      durationLabel: json['durationLabel'] as String?,
    );
  }
}
