import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class GeoPoint {
  final double latitude;
  final double longitude;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
  });
}

class LocationService {
  static const double defaultLat = -5.0892;
  static const double defaultLng = -42.8019;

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
}