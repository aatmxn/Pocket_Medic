class Hospital {
  final String? osmId;
  final String name;
  final double lat;
  final double lon;
  final double distanceKm;
  final String source;
  final String? region;
  final DateTime? fetchedAt;

  const Hospital({
    this.osmId,
    required this.name,
    required this.lat,
    required this.lon,
    required this.distanceKm,
    this.source = 'local',
    this.region,
    this.fetchedAt,
  });

  bool get isOnlineCached => source == 'online';
  bool get isBundledExtract => source == 'bundled';

  String get sourceLabel {
    if (source == 'online') {
      return 'Downloaded while online';
    } else if (source == 'bundled') {
      return 'Regional OSM extract';
    }
    return 'Local SQLite DB';
  }

  String get staleStatus {
    if (fetchedAt == null) {
      return 'Bundled offline extract';
    }
    final diff = DateTime.now().difference(fetchedAt!);
    if (diff.inDays > 7) {
      return 'Stale (${diff.inDays}d ago) • Check if traveling';
    } else if (diff.inDays > 0) {
      return 'Cached ${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return 'Cached ${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return 'Cached ${diff.inMinutes}m ago';
    }
    return 'Cached just now';
  }
}
