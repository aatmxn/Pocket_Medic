import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

Future<Position?> getCurrentPosition() async {
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return null;

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return null;
  }
  if (permission == LocationPermission.deniedForever) return null;

  return await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.high,
  );
}

// Haversine formula — straight-line distance in km between two coordinates
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = _toRad(lat2 - lat1);
  final dLon = _toRad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return r * c;
}

double _toRad(double deg) => deg * (pi / 180);

Future<void> openDirections(double lat, double lon) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon',
  );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

String formatCoordinates(double lat, double lon) {
  final latDir = lat >= 0 ? 'N' : 'S';
  final lonDir = lon >= 0 ? 'E' : 'W';
  return '${lat.abs().toStringAsFixed(4)}° $latDir, ${lon.abs().toStringAsFixed(4)}° $lonDir';
}

String formatCopyAddress({
  required String name,
  required double lat,
  required double lon,
  String? region,
}) {
  final coords = formatCoordinates(lat, lon);
  if (region != null && region.isNotEmpty) {
    return '$name ($region)\nCoordinates: $coords ($lat, $lon)';
  }
  return '$name\nCoordinates: $coords ($lat, $lon)';
}