import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import '../storage/database_helper.dart';

class GeocodingService {
  GeocodingService._();
  static final GeocodingService instance = GeocodingService._();

  static const _nominatimUrl = 'https://nominatim.openstreetmap.org/reverse';
  static const _regionMetaPrefix = 'region_cache:';

  Future<String?> reverseGeocode(double lat, double lon) async {
    final cacheKey = _regionMetaPrefix + _cacheKeyFor(lat, lon);
    final cached = await _getMeta(cacheKey);
    if (cached != null) return cached;

    try {
      final uri = Uri.parse(_nominatimUrl).replace(
        queryParameters: {
          'lat': lat.toStringAsFixed(5),
          'lon': lon.toStringAsFixed(5),
          'format': 'json',
          'zoom': '10',
        },
      );

      final response = await http.get(
        uri,
        headers: const {'User-Agent': 'PocketMedic/1.0'},
      );

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>? ?? {};
      final region = _pickRegionLabel(address);
      if (region != null) {
        await _setMeta(cacheKey, region);
      }
      return region;
    } catch (_) {
      return null;
    }
  }

  Future<String?> getCachedRegion(double lat, double lon) async {
    return _getMeta(_regionMetaPrefix + _cacheKeyFor(lat, lon));
  }

  String? _pickRegionLabel(Map<String, dynamic> address) {
    final city = address['city'] ??
        address['town'] ??
        address['village'] ??
        address['suburb'];
    final state = address['state'];
    if (city != null && state != null) return '$city, $state';
    if (city != null) return city as String;
    if (state != null) return state as String;
    return address['county'] as String?;
  }

  String _cacheKeyFor(double lat, double lon) {
    return '${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}';
  }

  Future<String?> _getMeta(String key) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> _setMeta(String key, String value) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
