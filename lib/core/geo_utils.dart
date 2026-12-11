import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/campus_zone.dart';

class ZoneMatch {
  const ZoneMatch({
    required this.zone,
    required this.distanceMeters,
  });

  final CampusZone zone;
  final double distanceMeters;
}

/// Pure-Dart Haversine distance in meters between two WGS84 coordinates.
double distanceMeters(
  double lat1,
  double lng1,
  double lat2,
  double lng2,
) {
  const earthRadiusMeters = 6371000.0;
  final dLat = _toRadians(lat2 - lat1);
  final dLng = _toRadians(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRadians(lat1)) *
          math.cos(_toRadians(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusMeters * c;
}

double _toRadians(double degrees) => degrees * math.pi / 180.0;

/// Returns the first exclusion [CampusZone] containing `(lat, lng)`, or `null`.
ZoneMatch? findExclusionZone(
  double lat,
  double lng,
  List<CampusZone> zones,
) {
  for (final zone in zones) {
    if (!zone.isExclusion) continue;
    final dist = distanceMeters(lat, lng, zone.lat, zone.lng);
    if (dist <= zone.radiusMeters) {
      return ZoneMatch(zone: zone, distanceMeters: dist);
    }
  }
  return null;
}

/// Returns the closest valid [CampusZone] containing `(lat, lng)` within its
/// radius, or `null` if outside all zones or inside an exclusion zone.
ZoneMatch? findMatchingZone(
  double lat,
  double lng,
  List<CampusZone> zones,
) {
  if (findExclusionZone(lat, lng, zones) != null) return null;
  ZoneMatch? best;
  for (final zone in zones) {
    if (zone.isExclusion) continue;
    final dist = distanceMeters(lat, lng, zone.lat, zone.lng);
    if (dist <= zone.radiusMeters) {
      if (best == null || dist < best.distanceMeters) {
        best = ZoneMatch(zone: zone, distanceMeters: dist);
      }
    }
  }
  return best;
}

/// Builds a Google Maps link for `(lat, lng)`.
Uri googleMapsUri(double lat, double lng) {
  return Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
}

/// Parses `(lat, lng)` from a Google Maps URL (e.g. `@28.545,77.192`,
/// `?q=28.545,77.192`, `!3d28.545!4d77.192`, `%2C`-encoded) or plain `"lat, lng"`.
({double lat, double lng})? parseCoordinatesFromText(String input) {
  final normalized = Uri.decodeFull(input);
  final dataMatch = RegExp(
    r'!3d(-?\d{1,2}\.\d+)!4d(-?\d{1,3}\.\d+)',
  ).firstMatch(normalized);
  if (dataMatch != null) {
    final lat = double.tryParse(dataMatch.group(1)!);
    final lng = double.tryParse(dataMatch.group(2)!);
    if (lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180) {
      return (lat: lat, lng: lng);
    }
  }

  final regex = RegExp(r'(-?\d{1,2}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)');
  final match = regex.firstMatch(normalized);
  if (match == null) return null;
  final lat = double.tryParse(match.group(1)!);
  final lng = double.tryParse(match.group(2)!);
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return (lat: lat, lng: lng);
}

/// Resolves direct coordinates OR short Google Maps links (`maps.app.goo.gl`).
Future<({double lat, double lng})?> resolveGoogleMapsLink(String input) async {
  final direct = parseCoordinatesFromText(input);
  if (direct != null) return direct;

  final urlMatch = RegExp(r'https?://\S+').firstMatch(input.trim());
  if (urlMatch == null || kIsWeb) return null;

  try {
    final uri = Uri.parse(urlMatch.group(0)!);
    final res = await http.get(
      uri,
      headers: {'User-Agent': 'Mozilla/5.0'},
    ).timeout(const Duration(seconds: 8));
    final finalUrl = res.request?.url.toString() ?? '';
    return parseCoordinatesFromText(finalUrl) ??
        parseCoordinatesFromText(res.body);
  } catch (_) {
    return null;
  }
}
