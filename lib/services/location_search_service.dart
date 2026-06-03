import 'dart:convert';

import 'package:ecoroute/models/location_point.dart';
import 'package:http/http.dart' as http;

class LocationSearchException implements Exception {
  const LocationSearchException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocationSearchService {
  LocationSearchService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const _baseUrl = 'https://nominatim.openstreetmap.org/search';
  static const _headers = <String, String>{
    'User-Agent': 'EcoRoute student route planner',
    'Accept': 'application/json',
  };

  Future<List<LocationPoint>> search(String query, {int limit = 5}) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      return const <LocationPoint>[];
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: <String, String>{
        'q': trimmed,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '$limit',
      },
    );

    final response = await _client.get(uri, headers: _headers);
    if (response.statusCode != 200) {
      throw const LocationSearchException(
        'Location search is temporarily unavailable.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const LocationSearchException(
          'Location search returned no results.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(_locationFromJson)
        .where((location) =>
            location.latitude != null && location.longitude != null)
        .toList(growable: false);
  }

  Future<LocationPoint> resolve(String query) async {
    final matches = await search(query, limit: 1);
    if (matches.isEmpty) {
      throw LocationSearchException('No location found for "$query".');
    }
    return matches.first;
  }

  LocationPoint _locationFromJson(Map<String, dynamic> json) {
    final lat = double.tryParse('${json['lat']}');
    final lon = double.tryParse('${json['lon']}');
    final rawName = '${json['display_name'] ?? ''}'.trim();
    final label = rawName.isEmpty ? 'Unnamed location' : rawName;

    return LocationPoint(
      label: label,
      latitude: lat,
      longitude: lon,
    );
  }
}
