import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Representa um par de coordenadas geográficas simples.
class GeoPoint {
  final double latitude;
  final double longitude;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
  });
}

/// Resultado do cálculo de rota entre dois pontos no mapa.
class RouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;

  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}

/// Serviço responsável por GPS, geocodificação (Nominatim) e cálculo de rotas (OSRM).
class LocationService {
  static const double defaultLat = -5.0892;
  static const double defaultLng = -42.8019;

  /// Obtém a posição atual do dispositivo validando permissões de GPS.
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('O serviço de localização (GPS) está desativado.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permissão de localização recusada.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Permissão de localização bloqueada nas definições do telemóvel.',
      );
    }

    return await Geolocator.getCurrentPosition();
  }

  /// Converte coordenadas (latitude/longitude) em endereço legível.
  Future<String> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$latitude&lon=$longitude',
      );
      final response = await http.get(
        uri,
        headers: <String, String>{'User-Agent': 'OrganizaiMobileApp/1.0'},
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null) {
          final street = address['road'] as String? ?? '';
          final suburb = (address['suburb'] ??
                  address['neighbourhood'] ??
                  '') as String;
          final city = (address['city'] ??
                  address['town'] ??
                  address['municipality'] ??
                  '') as String;
          final parts = <String>[
            if (street.isNotEmpty) street,
            if (suburb.isNotEmpty) suburb,
            if (city.isNotEmpty) city,
          ];
          if (parts.isNotEmpty) {
            return parts.join(', ');
          }
        }
      }
    } catch (_) {}

    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }

  /// Busca coordenadas geográficas a partir de um endereço textual.
  Future<GeoPoint?> getCoordinatesFromAddress(String address) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=jsonv2&limit=1&q=${Uri.encodeComponent(address)}',
      );
      final response = await http.get(
        uri,
        headers: <String, String>{'User-Agent': 'OrganizaiMobileApp/1.0'},
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final list =
            jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
        if (list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          final lat = double.tryParse(first['lat'].toString());
          final lon = double.tryParse(first['lon'].toString());
          if (lat != null && lon != null) {
            return GeoPoint(latitude: lat, longitude: lon);
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Calcula a rota viária, distância (km) e tempo estimado entre origem e destino.
  Future<RouteResult> calculateRoute(LatLng origin, LatLng destination) async {
    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${origin.longitude},${origin.latitude};'
        '${destination.longitude},${destination.latitude}'
        '?overview=full&geometries=geojson',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>;
        if (routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final distanceMeters = (route['distance'] as num).toDouble();
          final durationSeconds = (route['duration'] as num).toDouble();
          final coords = (route['geometry']['coordinates'] as List<dynamic>);

          final points = coords
              .map((c) => LatLng(
                    (c[1] as num).toDouble(),
                    (c[0] as num).toDouble(),
                  ))
              .toList();

          return RouteResult(
            points: points,
            distanceKm: distanceMeters / 1000,
            durationMinutes: (durationSeconds / 60).ceil(),
          );
        }
      }
    } catch (_) {}

    // Fallback em linha reta caso o serviço externo esteja offline
    final meters = Geolocator.distanceBetween(
      origin.latitude,
      origin.longitude,
      destination.latitude,
      destination.longitude,
    );
    return RouteResult(
      points: [origin, destination],
      distanceKm: meters / 1000,
      durationMinutes: ((meters / 1000) * 2).ceil(),
    );
  }
}