/// A sound that ships with the app ([asset]) or was added by the user ([file]).
class AlarmSound {
  const AlarmSound({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.durationMs,
    this.asset,
    this.file,
    this.isFajr = false,
    this.clipStartMs = 0,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final int durationMs;
  final String? asset;

  /// File name inside the sounds folder. Never a full path, because iOS moves
  /// the app folder between updates.
  final String? file;
  final bool isFajr;

  /// Where the 30 second part used by iPhone alarms starts.
  final int clipStartMs;

  bool get isUser => file != null;

  String name(String language) => language == 'ar' ? nameAr : nameEn;

  AlarmSound copyWith({String? name, int? clipStartMs}) => AlarmSound(
    id: id,
    nameAr: name ?? nameAr,
    nameEn: name ?? nameEn,
    durationMs: durationMs,
    asset: asset,
    file: file,
    isFajr: isFajr,
    clipStartMs: clipStartMs ?? this.clipStartMs,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': nameAr,
    'durationMs': durationMs,
    'file': file,
    'clipStartMs': clipStartMs,
  };

  factory AlarmSound.fromJson(Map<String, dynamic> json) => AlarmSound(
    id: json['id'] as String,
    nameAr: json['name'] as String,
    nameEn: json['name'] as String,
    durationMs: json['durationMs'] as int,
    file: json['file'] as String,
    clipStartMs: json['clipStartMs'] as int? ?? 0,
  );
}

const List<AlarmSound> bundledSounds = [
  AlarmSound(
    id: 'fajr_ya_qawmana',
    nameAr: 'يا قومنا أجيبوا داعي الله',
    nameEn: 'Answer the caller to Allah',
    durationMs: 18915,
    asset: 'assets/sounds/fajr_ya_qawmana.mp3',
    isFajr: true,
  ),
  AlarmSound(
    id: 'fajr_badir',
    nameAr: 'بادر لقد فاتتك الغنائم',
    nameEn: 'Hasten, the rewards are passing',
    durationMs: 24683,
    asset: 'assets/sounds/fajr_badir.mp3',
    isFajr: true,
  ),
  AlarmSound(
    id: 'tone_dawn_bells',
    nameAr: 'أجراس السَّحَر',
    nameEn: 'Dawn Bells',
    durationMs: 24000,
    asset: 'assets/sounds/tone_dawn_bells.mp3',
  ),
  AlarmSound(id: 'tone_nour', nameAr: 'نور', nameEn: 'Nour', durationMs: 24000, asset: 'assets/sounds/tone_nour.mp3'),
  AlarmSound(
    id: 'tone_oud_hijaz',
    nameAr: 'أوتار الحجاز',
    nameEn: 'Hijaz Strings',
    durationMs: 24000,
    asset: 'assets/sounds/tone_oud_hijaz.mp3',
  ),
  AlarmSound(
    id: 'tone_birds',
    nameAr: 'طيور الصباح',
    nameEn: 'Morning Birds',
    durationMs: 24000,
    asset: 'assets/sounds/tone_birds.mp3',
  ),
  AlarmSound(
    id: 'tone_classic',
    nameAr: 'المنبه الكلاسيكي',
    nameEn: 'Classic Alarm',
    durationMs: 24000,
    asset: 'assets/sounds/tone_classic.mp3',
  ),
];
