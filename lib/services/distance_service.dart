import 'package:geolocator/geolocator.dart';

class DistanceService {

  double calculateDistance(
      double userLat,
      double userLng,
      double storeLat,
      double storeLng) {

    return Geolocator.distanceBetween(
      userLat,
      userLng,
      storeLat,
      storeLng,
    );
  }
}
