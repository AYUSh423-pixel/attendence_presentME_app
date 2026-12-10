import 'dart:math' as math;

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

/// Parses `(lat, lng)` from a Google Maps URL (e.g. `@28.545,77.192` or
/// `?q=28.545,77.192`) or a plain `"lat, lng"` string.
({double lat, double lng})? parseCoordinatesFromText(String input) {
  final regex = RegExp(r'(-?\d{1,2}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)');
  final match = regex.firstMatch(input);
  if (match == null) return null;
  final lat = double.tryParse(match.group(1)!);
  final lng = double.tryParse(match.group(2)!);
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return (lat: lat, lng: lng);
}
