import 'package:ecoroute/models/travel_mode.dart';

class DemoUser {
  const DemoUser({
    required this.id,
    required this.username,
    required this.password,
    required this.fullName,
    required this.email,
    required this.title,
    required this.homeCity,
    required this.preferredMode,
    required this.weeklyEcoTrips,
    required this.lifetimeCarbonSavedGrams,
    required this.monthlyCarbonSavedGrams,
    required this.lifetimeFuelSavingsInr,
    required this.greenerTripsCompleted,
    required this.streakDays,
    required this.ecoPercentile,
    required this.consistencyPercentile,
  });

  final String id;
  final String username;
  final String password;
  final String fullName;
  final String email;
  final String title;
  final String homeCity;
  final TravelMode preferredMode;
  final int weeklyEcoTrips;
  final int lifetimeCarbonSavedGrams;
  final int monthlyCarbonSavedGrams;
  final double lifetimeFuelSavingsInr;
  final int greenerTripsCompleted;
  final int streakDays;
  final int ecoPercentile;
  final int consistencyPercentile;

  String get firstName => fullName.split(' ').first;

  String get initials {
    final parts = fullName
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .take(2)
        .toList(growable: false);
    if (parts.isEmpty) {
      return '';
    }
    return parts.map((part) => part[0].toUpperCase()).join();
  }

  double get lifetimeCarbonSavedKg => lifetimeCarbonSavedGrams / 1000;

  double get monthlyCarbonSavedKg => monthlyCarbonSavedGrams / 1000;

  DemoUser copyWith({
    String? id,
    String? username,
    String? password,
    String? fullName,
    String? email,
    String? title,
    String? homeCity,
    TravelMode? preferredMode,
    int? weeklyEcoTrips,
    int? lifetimeCarbonSavedGrams,
    int? monthlyCarbonSavedGrams,
    double? lifetimeFuelSavingsInr,
    int? greenerTripsCompleted,
    int? streakDays,
    int? ecoPercentile,
    int? consistencyPercentile,
  }) {
    return DemoUser(
      id: id ?? this.id,
      username: username ?? this.username,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      title: title ?? this.title,
      homeCity: homeCity ?? this.homeCity,
      preferredMode: preferredMode ?? this.preferredMode,
      weeklyEcoTrips: weeklyEcoTrips ?? this.weeklyEcoTrips,
      lifetimeCarbonSavedGrams:
          lifetimeCarbonSavedGrams ?? this.lifetimeCarbonSavedGrams,
      monthlyCarbonSavedGrams:
          monthlyCarbonSavedGrams ?? this.monthlyCarbonSavedGrams,
      lifetimeFuelSavingsInr:
          lifetimeFuelSavingsInr ?? this.lifetimeFuelSavingsInr,
      greenerTripsCompleted:
          greenerTripsCompleted ?? this.greenerTripsCompleted,
      streakDays: streakDays ?? this.streakDays,
      ecoPercentile: ecoPercentile ?? this.ecoPercentile,
      consistencyPercentile:
          consistencyPercentile ?? this.consistencyPercentile,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'username': username,
      'password': password,
      'fullName': fullName,
      'email': email,
      'title': title,
      'homeCity': homeCity,
      'preferredMode': preferredMode.name,
      'weeklyEcoTrips': weeklyEcoTrips,
      'lifetimeCarbonSavedGrams': lifetimeCarbonSavedGrams,
      'monthlyCarbonSavedGrams': monthlyCarbonSavedGrams,
      'lifetimeFuelSavingsInr': lifetimeFuelSavingsInr,
      'greenerTripsCompleted': greenerTripsCompleted,
      'streakDays': streakDays,
      'ecoPercentile': ecoPercentile,
      'consistencyPercentile': consistencyPercentile,
    };
  }

  factory DemoUser.fromJson(Map<String, dynamic> json) {
    return DemoUser(
      id: json['id'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      title: json['title'] as String,
      homeCity: json['homeCity'] as String,
      preferredMode: TravelMode.values.firstWhere(
        (mode) => mode.name == json['preferredMode'],
        orElse: () => TravelMode.car,
      ),
      weeklyEcoTrips: json['weeklyEcoTrips'] as int,
      lifetimeCarbonSavedGrams: json['lifetimeCarbonSavedGrams'] as int,
      monthlyCarbonSavedGrams: json['monthlyCarbonSavedGrams'] as int,
      lifetimeFuelSavingsInr:
          (json['lifetimeFuelSavingsInr'] as num).toDouble(),
      greenerTripsCompleted: json['greenerTripsCompleted'] as int,
      streakDays: json['streakDays'] as int,
      ecoPercentile: json['ecoPercentile'] as int,
      consistencyPercentile: json['consistencyPercentile'] as int,
    );
  }
}
