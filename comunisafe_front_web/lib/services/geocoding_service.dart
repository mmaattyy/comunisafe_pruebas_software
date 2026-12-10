import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/report.dart';
import '../config/map_config.dart';

class AddressSuggestion {
  final String id;
  final String label;
  final String details;
  final Coordinates coordinates;

  AddressSuggestion({
    required this.id,
    required this.label,
    required this.details,
    required this.coordinates,
  });
}

class GeocodingService {
  static const String _photonApiBase = 'https://photon.komoot.io';
  static const int _maxSuggestions = 5;

  static String _buildMainAddress(Map<String, dynamic> props) {
    final street = props['street'] as String?;
    final houseNumber = props['housenumber'] as String?;
    final name = props['name'] as String?;
    final suburb = props['suburb'] as String?;
    final district = props['district'] as String?;
    final locality = props['locality'] as String?;
    final city = props['city'] as String?;
    final county = props['county'] as String?;
    final state = props['state'] as String?;
    final country = props['country'] as String?;

    final streetLineList = [street, houseNumber].whereType<String>().toList();
    final streetLine = streetLineList.join(' ').trim();

    final primary = streetLine.isNotEmpty
        ? streetLine
        : (name ??
            suburb ??
            district ??
            locality ??
            city ??
            county ??
            state ??
            country ??
            '');

    final localityList = [city, county]
        .whereType<String>()
        .where((val) => val != primary)
        .toList();
    final loc = localityList.join(', ');

    if (primary.isEmpty) return '';
    return loc.isNotEmpty ? '$primary, $loc' : primary;
  }

  static String _buildAddressDetails(Map<String, dynamic> props) {
    final suburb = props['suburb'] as String?;
    final city = props['city'] as String?;
    final state = props['state'] as String?;
    final country = props['country'] as String?;

    final list = [suburb, city, state, country].whereType<String>().toList();
    return list.toSet().join(' • ');
  }

  static int _scoreFeature(Map<String, dynamic> props) {
    int score = 0;
    final city = props['city'] as String?;
    final county = props['county'] as String?;
    final state = props['state'] as String?;
    final country = props['country'] as String?;

    final localityText = [city, county, state, country]
        .whereType<String>()
        .join(' ')
        .toLowerCase();

    if (props['street'] != null) {
      score += 3;
    }
    if (props['housenumber'] != null) {
      score += 1;
    }
    final countryCode = props['countrycode'] as String?;
    if (countryCode?.toLowerCase() == 'cl') {
      score += 3;
    }
    if (localityText.contains('temuco')) {
      score += 3;
    }
    if (localityText.contains('araucan')) {
      score += 1;
    }
    return score;
  }

  static String _formatCoordinateFallback(Coordinates coords) {
    return '${coords.lat.toStringAsFixed(5)}, ${coords.lng.toStringAsFixed(5)}';
  }

  static AddressSuggestion? _normalizeFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    final coordinatesList = geometry?['coordinates'] as List<dynamic>?;
    final properties = (feature['properties'] as Map<String, dynamic>?) ?? {};

    if (coordinatesList == null || coordinatesList.length < 2) {
      return null;
    }

    final double lng = (coordinatesList[0] as num).toDouble();
    final double lat = (coordinatesList[1] as num).toDouble();
    final coords = Coordinates(lat: lat, lng: lng);

    final label = _buildMainAddress(properties);
    final finalLabel = label.isNotEmpty ? label : _formatCoordinateFallback(coords);

    return AddressSuggestion(
      id: '$lat-$lng-$finalLabel',
      label: finalLabel,
      details: _buildAddressDetails(properties),
      coordinates: coords,
    );
  }

  static List<AddressSuggestion> _dedupeSuggestions(List<AddressSuggestion> items) {
    final seen = <String>{};
    final unique = <AddressSuggestion>[];

    for (var item in items) {
      final key =
          '${item.label}-${item.coordinates.lat.toStringAsFixed(5)}-${item.coordinates.lng.toStringAsFixed(5)}';
      if (!seen.contains(key)) {
        seen.add(key);
        unique.add(item);
      }
    }
    return unique;
  }
  static Future<List<AddressSuggestion>> searchAddressSuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return [];

    try {
      final uri = Uri.parse(
        '$_photonApiBase/api/?q=${Uri.encodeComponent(trimmed)}'
        '&limit=$_maxSuggestions'
        '&lat=${defaultLatLng.latitude}'
        '&lon=${defaultLatLng.longitude}',
      );

      final response = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'com.comunisafe.app'
      });
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body) as Map<String, dynamic>;
      final features = (data['features'] as List<dynamic>?) ?? [];

      final sortedFeatures = features.cast<Map<String, dynamic>>().toList()
        ..sort((a, b) {
          final scoreA = _scoreFeature((a['properties'] as Map<String, dynamic>?) ?? {});
          final scoreB = _scoreFeature((b['properties'] as Map<String, dynamic>?) ?? {});
          return scoreB.compareTo(scoreA);
        });

      final suggestions = sortedFeatures
          .map((f) => _normalizeFeature(f))
          .whereType<AddressSuggestion>()
          .toList();

      return _dedupeSuggestions(suggestions).take(_maxSuggestions).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<AddressSuggestion> reverseGeocodeCoordinates(Coordinates coords) async {
    try {
      final uri = Uri.parse(
        '$_photonApiBase/reverse?lat=${coords.lat}&lon=${coords.lng}',
      );

      final response = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'com.comunisafe.app'
      });
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final features = (data['features'] as List<dynamic>?) ?? [];

        final suggestions = features
            .cast<Map<String, dynamic>>()
            .map((f) => _normalizeFeature(f))
            .whereType<AddressSuggestion>()
            .toList();

        final deduped = _dedupeSuggestions(suggestions);
        if (deduped.isNotEmpty) {
          return deduped.first;
        }
      }
    } catch (_) {
      // Fallback
    }

    return AddressSuggestion(
      id: 'fallback-${coords.lat}-${coords.lng}',
      label: _formatCoordinateFallback(coords),
      details: 'Ubicación seleccionada desde el mapa',
      coordinates: coords,
    );
  }
}
