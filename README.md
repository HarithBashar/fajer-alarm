# منبّه الفجر · Fajer Alarm

تطبيق منبّه مجاني ومفتوح المصدر يوقظك لصلاة الفجر، مع مواقيت الصلاة والأذكار واتجاه القبلة وشجرة الصلاة. يعمل على iPhone وAndroid وmacOS وWindows، وكل بياناتك تبقى على جهازك.

A free, open-source alarm clock that wakes you for Fajr, with prayer times, adhkar, the qibla and a prayer tree. It runs on iPhone, Android, macOS and Windows, and your data never leaves your device.

## الميزات · Features

- **منبّهات الصلاة**: اختر الصلاة، فيرن المنبّه قبلها بالمدة التي تحددها (10 دقائق افتراضيًا). أو أنشئ منبّهًا بوقت خاص.
- **تحدّي المربعات**: شاشة بيضاء متوهجة تظهر فيها 5 مربعات في أماكن عشوائية، ولا يتوقف المنبّه حتى تضغطها كلها. يمكن إلغاؤه لكل منبّه.
- **الأصوات**: صوتان للفجر و5 نغمات مصنوعة داخل المشروع، ويمكنك إضافة صوت أو فيديو حتى 10 دقائق (يُحفظ الفيديو كصوت)، أو مشاركته إلى التطبيق من أي تطبيق آخر.
- **ودجت الشاشة الرئيسية** بثلاثة أحجام (2×2 و2×4 و4×4): الصلاة القادمة، أو المنبّهات، أو كلاهما.
- **الأذكار**: الاستيقاظ والصباح والمساء من كتاب حصن المسلم، مع عدّاد وتذكير يومي محلي دون أي سيرفر.
- **شجرة الصلاة**: علامة لكل صلاة، وورقة تنمو لكل صلاة، وزهرة لكل يوم مكتمل، مع الأيام المتتالية ونسبة الالتزام.
- **القبلة**: بوصلة مع اهتزاز خفيف عند كل 5 درجات واهتزاز قوي عند الوصول للقبلة.
- **عربي وإنكليزي**، والأرقام غربية دائمًا. الأرقام العربية المكتوبة تتحول تلقائيًا.
- **تصميم كل نظام**: Cupertino على iPhone، وMaterial 3 على Android، وشريط جانبي على macOS، وFluent على Windows.

## كيف يرن المنبّه على كل نظام · How each system rings

| النظام | الطريقة | ملاحظات |
|---|---|---|
| Android 7+ | `AlarmManager.setAlarmClock` وخدمة رنين وشاشة فوق القفل | يرن بعد إعادة التشغيل حتى قبل فتح القفل |
| iOS 26+ | AlarmKit | يرن في الوضع الصامت. زر الإيقاف الخاص بالنظام ظاهر دائمًا، والتحدّي زر ثانٍ يفتح التطبيق |
| iOS 15–25 | إشعارات محلية | لا يرن في الوضع الصامت، والصوت 30 ثانية ويتكرر 4 مرات |
| macOS وWindows | التطبيق نفسه من شريط النظام | لا يرن إذا كان الجهاز نائمًا أو التطبيق مغلقًا تمامًا |

## التشغيل · Running

```bash
flutter pub get
flutter run
```

Preview another system's design while developing:

```bash
flutter run -d macos --dart-define=UI=windows
```

Debug builds have a "Debug: ring in 1 minute" row in Settings, which exercises the whole ringing path.

Tests:

```bash
flutter test
```

## بنية المشروع · Project layout

```
lib/
  models/     alarm, prayer, city, alarm_sound, dhikr
  services/   prayer times, alarm planning, ringing, sounds, adhkar, reminders, storage, native bridge
  screens/    alarms, alarm editor, ringing + challenge, sounds, prayers + tree, adhkar, qibla, settings
  widgets/    adaptive controls, motion, sky and skyline painters
  theme/      colours, icons, per-system style
  l10n/       Arabic and English strings
android/app/src/main/kotlin/…   alarm engine, ringing service, media import, home screen widgets
ios/Runner/                     AlarmKit, notifications fallback, media import, compass
ios/ShareExtension/             "Save as alarm sound" in the share sheet
ios/FajerWidgets/               WidgetKit widgets
assets/data/                    prayer times, cities, adhkar
tool/                           scripts that build the data, tones, icons and iOS targets
```

### أسلوب الكود · Code style

Widgets are built inline, top to bottom, inside `build`, with a short `// section` comment over each part. There are no `_buildX()` helpers: logic goes in plainly named methods after `build`, and a repeated piece of UI becomes a small class at the bottom of the file. File order: fields, `initState`, `build`, logic, `dispose`, extra classes.

## إضافة مدينة · Adding a city

1. Type the timetable into `tool/timetables/<city>.txt` (see `duhok.txt`) and run `python3 tool/build_prayer_times.py <city>`. It writes `assets/data/prayer_times_<city>.json`, keyed by `MM-dd`, and refuses a table with a missing day, times out of order, or a jump of more than 3 minutes between two days.
2. Add the city to `assets/data/cities.json` with its time zone, coordinates (for the qibla) and magnetic declination.
3. Run `flutter test`: the tests check that every day of a leap year has times.

## المصادر والحقوق · Sources and rights

- Mosul, Duhok and Erbil prayer times: transcribed from the timetables supplied by the project owner.
- Adhkar: *Hisn al-Muslim* by Saeed bin Ali bin Wahf Al-Qahtani. `tool/build_adhkar.py` documents the only changes made: brackets removed, the evening wording and repeat notes split out, and one repeat count corrected to match its own text.
- The two Fajr sounds in `assets/sounds/fajr_*.mp3` were supplied by the project owner.
- The five tones are synthesised by `tool/build_tones.py` and are part of this project.

## الرخصة · License

[MIT](LICENSE)
