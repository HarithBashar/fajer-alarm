class City {
  const City({
    required this.id,
    required this.name,
    required this.country,
    required this.timezone,
    required this.latitude,
    required this.longitude,
    required this.timesAsset,
    this.declination = 0,
  });

  final String id;
  final Map<String, String> name;
  final Map<String, String> country;
  final String timezone;
  final double latitude;
  final double longitude;
  final String timesAsset;

  /// Degrees between magnetic and true north, east positive.
  final double declination;

  factory City.fromJson(Map<String, dynamic> json) => City(
    id: json['id'] as String,
    name: Map<String, String>.from(json['name'] as Map),
    country: Map<String, String>.from(json['country'] as Map),
    timezone: json['timezone'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    timesAsset: json['times'] as String,
    declination: (json['declination'] as num?)?.toDouble() ?? 0,
  );
}
