import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../models/hospital.dart';
import '../services/location_service.dart';
import 'database_helper.dart';

class HospitalRecord {
  final String? osmId;
  final String name;
  final double lat;
  final double lon;
  final String? region;
  final String source;

  const HospitalRecord({
    this.osmId,
    required this.name,
    required this.lat,
    required this.lon,
    this.region,
    required this.source,
  });
}

class HospitalRepository {
  HospitalRepository._();
  static final HospitalRepository instance = HospitalRepository._();

  static const _seedAssetPath = 'assets/data/hospitals_seed.json';
  static const _seedMetaKey = 'hospitals_seeded';
  static const _seedRegionMetaKey = 'seed_region';

  Future<void> ensureSeeded() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [_seedMetaKey],
      limit: 1,
    );
    if (rows.isNotEmpty && rows.first['value'] == 'true') return;

    final raw = await rootBundle.loadString(_seedAssetPath);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final region = data['region'] as String? ?? 'Regional extract';
    final hospitals = data['hospitals'] as List<dynamic>? ?? [];
    final now = DateTime.now().toIso8601String();

    final batch = db.batch();
    for (final item in hospitals) {
      final map = item as Map<String, dynamic>;
      batch.insert(
        'hospitals',
        {
          'osm_id': map['osm_id'] as String?,
          'name': map['name'] as String,
          'lat': (map['lat'] as num).toDouble(),
          'lon': (map['lon'] as num).toDouble(),
          'region': region,
          'source': 'bundled',
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    batch.insert(
      'app_meta',
      {'key': _seedMetaKey, 'value': 'true'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert(
      'app_meta',
      {'key': _seedRegionMetaKey, 'value': region},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await batch.commit(noResult: true);
  }

  Future<String?> getSeedRegion() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [_seedRegionMetaKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> upsertHospitals(
    List<HospitalRecord> records, {
    String? region,
  }) async {
    if (records.isEmpty) return;
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now().toIso8601String();
    final batch = db.batch();

    for (final record in records) {
      final osmId = record.osmId ?? _syntheticOsmId(record);
      batch.insert(
        'hospitals',
        {
          'osm_id': osmId,
          'name': record.name,
          'lat': record.lat,
          'lon': record.lon,
          'region': region ?? record.region,
          'source': record.source,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Hospital>> findNearby({
    required double lat,
    required double lon,
    double radiusKm = 10,
    int maxResults = 50,
    String? sourceFilter,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final latDelta = radiusKm / 111.0;
    final lonDelta = radiusKm / (111.0 * cos(lat * pi / 180));

    final rows = await db.query(
      'hospitals',
      where: 'lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?',
      whereArgs: [
        lat - latDelta,
        lat + latDelta,
        lon - lonDelta,
        lon + lonDelta,
      ],
    );

    final hospitals = <Hospital>[];
    for (final row in rows) {
      final hospitalLat = (row['lat'] as num).toDouble();
      final hospitalLon = (row['lon'] as num).toDouble();
      final dist = distanceKm(lat, lon, hospitalLat, hospitalLon);
      if (dist > radiusKm) continue;

      final source = row['source'] as String? ?? 'local';
      if (sourceFilter != null && sourceFilter != 'all' && source != sourceFilter) {
        continue;
      }

      hospitals.add(
        Hospital(
          osmId: row['osm_id'] as String?,
          name: row['name'] as String,
          lat: hospitalLat,
          lon: hospitalLon,
          distanceKm: dist,
          source: source,
          region: row['region'] as String?,
          fetchedAt: row['updated_at'] != null
              ? DateTime.tryParse(row['updated_at'] as String)
              : null,
        ),
      );
    }

    hospitals.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return hospitals.take(maxResults).toList();
  }

  Future<List<Hospital>> searchLocalByName({
    required String query,
    required double userLat,
    required double userLon,
    int maxResults = 50,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'hospitals',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
    );

    final hospitals = <Hospital>[];
    for (final row in rows) {
      final hospitalLat = (row['lat'] as num).toDouble();
      final hospitalLon = (row['lon'] as num).toDouble();
      final dist = distanceKm(userLat, userLon, hospitalLat, hospitalLon);

      hospitals.add(
        Hospital(
          osmId: row['osm_id'] as String?,
          name: row['name'] as String,
          lat: hospitalLat,
          lon: hospitalLon,
          distanceKm: dist,
          source: row['source'] as String? ?? 'local',
          region: row['region'] as String?,
          fetchedAt: row['updated_at'] != null
              ? DateTime.tryParse(row['updated_at'] as String)
              : null,
        ),
      );
    }

    hospitals.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return hospitals.take(maxResults).toList();
  }

  Future<Map<String, int>> getHospitalStats() async {
    final db = await DatabaseHelper.instance.database;
    final total = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM hospitals'),
        ) ??
        0;
    final bundled = Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM hospitals WHERE source = 'bundled'"),
        ) ??
        0;
    final online = Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM hospitals WHERE source = 'online'"),
        ) ??
        0;
    return {
      'total': total,
      'bundled': bundled,
      'online': online,
    };
  }

  Future<int> clearOnlineCache() async {
    final db = await DatabaseHelper.instance.database;
    return await db.delete('hospitals', where: 'source = ?', whereArgs: ['online']);
  }

  String _syntheticOsmId(HospitalRecord record) {
    final hash = '${record.name}|${record.lat}|${record.lon}'.hashCode;
    return 'local:$hash';
  }
}
