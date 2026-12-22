import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class NearbyRecyclingSite {
  const NearbyRecyclingSite({
    required this.name,
    required this.distanceMeters,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final double distanceMeters;
  final double latitude;
  final double longitude;

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.round()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)} km';
}

abstract interface class NearbyRecyclingRepository {
  Future<List<NearbyRecyclingSite>> findNearby();
}

class OpenStreetMapRecyclingRepository implements NearbyRecyclingRepository {
  OpenStreetMapRecyclingRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static const _searchRadiusMeters = 10000;

  @override
  Future<List<NearbyRecyclingSite>> findNearby() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Aktifkan layanan lokasi untuk mencari bank sampah.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError('Izin lokasi diperlukan untuk mencari tempat terdekat.');
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
    final query =
        '''
[out:json][timeout:20];
(
  nwr(around:$_searchRadiusMeters,${position.latitude},${position.longitude})["name"~"bank sampah",i];
  nwr(around:$_searchRadiusMeters,${position.latitude},${position.longitude})["amenity"="recycling"]["recycling_type"="centre"];
);
out center tags;
''';
    final response = await _client
        .get(
          Uri.https('overpass-api.de', '/api/interpreter', {'data': query}),
          headers: const {'User-Agent': 'PlastikKode/1.0 recycling finder'},
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw StateError('Data OpenStreetMap tidak dapat dimuat saat ini.');
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['elements'] is! List) {
      throw const FormatException(
        'OpenStreetMap returned an invalid response.',
      );
    }
    final elements = payload['elements']! as List<dynamic>;
    final sitesById = <String, NearbyRecyclingSite>{};
    for (final element in elements) {
      if (element is! Map<String, dynamic>) continue;
      final tags = element['tags'];
      if (tags is! Map<String, dynamic>) continue;

      final coordinates = element['type'] == 'node'
          ? element
          : element['center'];
      if (coordinates is! Map<String, dynamic>) continue;
      final latitude = (coordinates['lat'] as num?)?.toDouble();
      final longitude = (coordinates['lon'] as num?)?.toDouble();
      if (latitude == null || longitude == null) continue;

      final name = (tags['name'] as String?)?.trim();
      final id = '${element['type']}/${element['id']}';
      sitesById[id] = NearbyRecyclingSite(
        name: name == null || name.isEmpty ? 'Pusat daur ulang' : name,
        distanceMeters: _distanceMeters(
          position.latitude,
          position.longitude,
          latitude,
          longitude,
        ),
        latitude: latitude,
        longitude: longitude,
      );
    }

    final sites = sitesById.values.toList()
      ..sort(
        (first, second) =>
            first.distanceMeters.compareTo(second.distanceMeters),
      );
    return sites.take(8).toList(growable: false);
  }

  double _distanceMeters(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    const earthRadiusMeters = 6371000.0;
    final latitudeDelta = _radians(endLatitude - startLatitude);
    final longitudeDelta = _radians(endLongitude - startLongitude);
    final a =
        math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(_radians(startLatitude)) *
            math.cos(_radians(endLatitude)) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * math.pi / 180;
}
