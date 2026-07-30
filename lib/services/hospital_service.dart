import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/hospital.dart';
import '../storage/hospital_repository.dart';
import 'geocoding_service.dart';

const _overpassUrl = 'https://overpass-api.de/api/interpreter';

enum HospitalDataMode {
  bundledOnly,
  localCache,
  onlineRefresh,
}

class HospitalLookupResult {
  final List<Hospital> hospitals;
  final String? region;
  final HospitalDataMode mode;
  final bool usedOnlineRefresh;

  const HospitalLookupResult({
    required this.hospitals,
    required this.mode,
    this.region,
    this.usedOnlineRefresh = false,
  });
}

Future<HospitalLookupResult> lookupNearbyHospitals({
  required double lat,
  required double lon,
  double radiusKm = 10.0,
  int maxResults = 50,
  String? sourceFilter,
  bool tryOnlineRefresh = true,
  void Function(HospitalLookupResult partial)? onPartialResult,
}) async {
  await HospitalRepository.instance.ensureSeeded();

  var local = await HospitalRepository.instance.findNearby(
    lat: lat,
    lon: lon,
    radiusKm: radiusKm,
    maxResults: maxResults,
    sourceFilter: sourceFilter,
  );

  var mode = local.any((h) => h.source == 'online')
      ? HospitalDataMode.localCache
      : HospitalDataMode.bundledOnly;

  var region = await GeocodingService.instance.getCachedRegion(lat, lon) ??
      await HospitalRepository.instance.getSeedRegion();

  if (local.isNotEmpty) {
    onPartialResult?.call(
      HospitalLookupResult(
        hospitals: local,
        region: region,
        mode: mode,
      ),
    );
  }

  var usedOnlineRefresh = false;

  if (tryOnlineRefresh) {
    try {
      final onlineRegion = await GeocodingService.instance.reverseGeocode(lat, lon);
      region = onlineRegion ?? region;

      final fetched = await _fetchFromOverpass(
        lat: lat,
        lon: lon,
        radiusM: (radiusKm * 1000).toInt().clamp(10000, 50000),
      );

      if (fetched.isNotEmpty) {
        await HospitalRepository.instance.upsertHospitals(
          fetched,
          region: region,
        );
        usedOnlineRefresh = true;
        mode = HospitalDataMode.onlineRefresh;

        local = await HospitalRepository.instance.findNearby(
          lat: lat,
          lon: lon,
          radiusKm: radiusKm,
          maxResults: maxResults,
          sourceFilter: sourceFilter,
        );
      }
    } catch (_) {
      if (local.isNotEmpty) {
        mode = local.any((h) => h.source == 'online')
            ? HospitalDataMode.localCache
            : HospitalDataMode.bundledOnly;
      }
    }
  }

  return HospitalLookupResult(
    hospitals: local,
    region: region,
    mode: mode,
    usedOnlineRefresh: usedOnlineRefresh,
  );
}

Future<int> downloadAreaHospitals({
  required double lat,
  required double lon,
  int radiusM = 30000,
}) async {
  await HospitalRepository.instance.ensureSeeded();
  final region = await GeocodingService.instance.reverseGeocode(lat, lon) ??
      await HospitalRepository.instance.getSeedRegion();
  final fetched = await _fetchFromOverpass(
    lat: lat,
    lon: lon,
    radiusM: radiusM,
  );
  if (fetched.isNotEmpty) {
    await HospitalRepository.instance.upsertHospitals(
      fetched,
      region: region,
    );
  }
  return fetched.length;
}

Future<bool> checkOnlineConnectivity() async {
  try {
    final response = await http
        .get(
          Uri.parse('https://nominatim.openstreetmap.org/status.php?format=json'),
          headers: const {'User-Agent': 'PocketMedic/1.0'},
        )
        .timeout(const Duration(seconds: 4));
    return response.statusCode == 200;
  } catch (_) {
    return false;
  }
}

Future<List<HospitalRecord>> _fetchFromOverpass({
  required double lat,
  required double lon,
  required int radiusM,
}) async {
  final query = '''
[out:json][timeout:25];
(
  node["amenity"="hospital"](around:$radiusM,$lat,$lon);
  way["amenity"="hospital"](around:$radiusM,$lat,$lon);
  relation["amenity"="hospital"](around:$radiusM,$lat,$lon);
);
out center;
''';

  final response = await http.post(
    Uri.parse(_overpassUrl),
    body: {'data': query},
    headers: const {'User-Agent': 'PocketMedic/1.0'},
  );

  if (response.statusCode != 200) {
    throw Exception('Overpass API returned ${response.statusCode}');
  }

  final data = jsonDecode(response.body) as Map<String, dynamic>;
  final elements = data['elements'] as List<dynamic>? ?? [];

  final records = <HospitalRecord>[];
  final seen = <String>{};

  for (final element in elements) {
    final map = element as Map<String, dynamic>;
    final tags = map['tags'] as Map<String, dynamic>? ?? {};
    final name = tags['name'] as String?;
    if (name == null || name.trim().isEmpty) continue;

    double? hospitalLat;
    double? hospitalLon;
    if (map['type'] == 'node') {
      hospitalLat = (map['lat'] as num?)?.toDouble();
      hospitalLon = (map['lon'] as num?)?.toDouble();
    } else {
      final center = map['center'] as Map<String, dynamic>?;
      hospitalLat = (center?['lat'] as num?)?.toDouble();
      hospitalLon = (center?['lon'] as num?)?.toDouble();
    }
    if (hospitalLat == null || hospitalLon == null) continue;

    final osmType = map['type'] as String? ?? 'node';
    final osmNumericId = map['id'];
    final osmId = osmNumericId == null ? null : '$osmType/$osmNumericId';

    final key = '${name.toLowerCase()}|$hospitalLat|$hospitalLon';
    if (seen.contains(key)) continue;
    seen.add(key);

    records.add(
      HospitalRecord(
        osmId: osmId,
        name: name.trim(),
        lat: hospitalLat,
        lon: hospitalLon,
        source: 'online',
      ),
    );
  }

  return records;
}
