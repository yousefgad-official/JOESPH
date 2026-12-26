/// A place the prayer times can be calculated for.
class PrayerCity {
  const PrayerCity(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;

  static const all = <PrayerCity>[
    PrayerCity('المنصورة', 31.0409, 31.3785),
    PrayerCity('القاهرة', 30.0444, 31.2357),
    PrayerCity('الإسكندرية', 31.2001, 29.9187),
    PrayerCity('طنطا', 30.7865, 31.0004),
    PrayerCity('أسيوط', 27.1809, 31.1837),
    PrayerCity('أسوان', 24.0889, 32.8998),
    PrayerCity('مكة المكرمة', 21.4225, 39.8262),
    PrayerCity('المدينة المنورة', 24.5247, 39.5692),
    PrayerCity('الرياض', 24.7136, 46.6753),
    PrayerCity('جدة', 21.4858, 39.1925),
    PrayerCity('دبي', 25.2048, 55.2708),
    PrayerCity('الدوحة', 25.2854, 51.5310),
    PrayerCity('الكويت', 29.3759, 47.9774),
    PrayerCity('عمّان', 31.9539, 35.9106),
    PrayerCity('بيروت', 33.8938, 35.5018),
    PrayerCity('بغداد', 33.3152, 44.3661),
    PrayerCity('الخرطوم', 15.5007, 32.5599),
    PrayerCity('تونس', 36.8065, 10.1815),
    PrayerCity('الجزائر', 36.7538, 3.0588),
    PrayerCity('الدار البيضاء', 33.5731, -7.5898),
    PrayerCity('إستانبول', 41.0082, 28.9784),
    PrayerCity('لندن', 51.5074, -0.1278),
    PrayerCity('برلين', 52.5200, 13.4050),
    PrayerCity('نيويورك', 40.7128, -74.0060),
  ];

  /// The closest known city to a pair of coordinates, so a saved custom point
  /// still gets a readable name when one is nearby.
  static PrayerCity? nearest(double latitude, double longitude) {
    PrayerCity? best;
    var bestDistance = double.infinity;
    for (final city in all) {
      final dLat = city.latitude - latitude;
      final dLng = city.longitude - longitude;
      final distance = dLat * dLat + dLng * dLng;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = city;
      }
    }
    return bestDistance <= 0.25 ? best : null;
  }
}
