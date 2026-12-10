import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class Place {
  const Place(this.latitude, this.longitude, {this.name, this.fromDevice = true});

  final double latitude;
  final double longitude;
  final String? name;

  /// false quand on n'a pas pu lire la position du téléphone.
  final bool fromDevice;
}

/// Position approximative du téléphone (suffisante pour la météo).
class LocationService {
  const LocationService();

  /// Renvoie null si la localisation est coupée ou refusée.
  Future<Place?> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return await _lastKnown();
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return Place(pos.latitude, pos.longitude,
          name: await _nameOf(pos.latitude, pos.longitude));
    } catch (_) {
      return await _lastKnown();
    }
  }

  Future<Place?> _lastKnown() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos == null) return null;
      return Place(pos.latitude, pos.longitude,
          name: await _nameOf(pos.latitude, pos.longitude));
    } catch (_) {
      return null;
    }
  }

  Future<String?> _nameOf(double lat, double lon) async {
    try {
      await setLocaleIdentifier('fr_FR');
      final marks = await placemarkFromCoordinates(lat, lon)
          .timeout(const Duration(seconds: 5));
      if (marks.isEmpty) return null;
      final m = marks.first;
      for (final candidate in [m.locality, m.subAdministrativeArea, m.name]) {
        if (candidate != null && candidate.trim().isNotEmpty) {
          return candidate.trim();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
