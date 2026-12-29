import 'package:geolocator/geolocator.dart';

import '../models/city.dart';

enum NearestStatus { found, tooFar, denied, deniedForever, serviceOff, failed }

class NearestResult {
  const NearestResult(this.status, {this.city, this.kilometres = 0});

  final NearestStatus status;
  final City? city;
  final int kilometres;
}

/// Suggests the closest city. The location is read once, approximately, only
/// when the user asks, and is used to pick from [cities] and then dropped.
class NearestCityService {
  const NearestCityService();

  /// Farther than this and none of the cities is really "near".
  static const double maxKilometres = 150;

  /// Pure maths, kept apart from the location so it can be tested.
  static NearestResult pick(List<City> cities, double latitude, double longitude) {
    City? best;
    var bestMetres = double.infinity;
    for (final city in cities) {
      final metres = Geolocator.distanceBetween(latitude, longitude, city.latitude, city.longitude);
      if (metres < bestMetres) {
        best = city;
        bestMetres = metres;
      }
    }
    final kilometres = (bestMetres / 1000).round();
    final status = kilometres > maxKilometres ? NearestStatus.tooFar : NearestStatus.found;
    return NearestResult(status, city: best, kilometres: kilometres);
  }

  Future<NearestResult> find(List<City> cities) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return const NearestResult(NearestStatus.serviceOff);
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) return const NearestResult(NearestStatus.deniedForever);
      if (permission == LocationPermission.denied || permission == LocationPermission.unableToDetermine) {
        return const NearestResult(NearestStatus.denied);
      }
      // Low accuracy asks for the coarse, city-level fix: on Android the
      // coarse permission is all that is requested, and iOS answers with its
      // approximate location when the user chose that.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)),
      );
      return pick(cities, position.latitude, position.longitude);
    } on Exception {
      return const NearestResult(NearestStatus.failed);
    }
  }
}
