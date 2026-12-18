import 'package:flutter/widgets.dart';

import '../models/alarm.dart';
import '../models/dhikr.dart';
import '../models/prayer.dart';

/// All texts of the app, Arabic and English side by side.
class Strings {
  const Strings(this.language);

  final String language;

  static Strings of(BuildContext context) => Strings(Localizations.localeOf(context).languageCode);

  bool get isArabic => language == 'ar';
  String pick(String ar, String en) => isArabic ? ar : en;

  // navigation
  String get appName => pick('منبّه الفجر', 'Fajer Alarm');
  String get alarms => pick('المنبّهات', 'Alarms');
  String get prayers => pick('صلاتي', 'Prayers');
  String get adhkar => pick('الأذكار', 'Adhkar');
  String get qibla => pick('القبلة', 'Qibla');
  String get settings => pick('الإعدادات', 'Settings');

  // common
  String get save => pick('حفظ', 'Save');
  String get cancel => pick('إلغاء', 'Cancel');
  String get delete => pick('حذف', 'Delete');
  String get done => pick('تم', 'Done');
  String get ok => pick('حسنًا', 'OK');
  String get add => pick('إضافة', 'Add');
  String get am => pick('ص', 'AM');
  String get pm => pick('م', 'PM');

  // prayers
  String prayer(Prayer prayer) => switch (prayer) {
    Prayer.fajr => pick('الفجر', 'Fajr'),
    Prayer.dhuhr => pick('الظهر', 'Dhuhr'),
    Prayer.asr => pick('العصر', 'Asr'),
    Prayer.maghrib => pick('المغرب', 'Maghrib'),
    Prayer.isha => pick('العشاء', 'Isha'),
  };
  String get sunrise => pick('الشروق', 'Sunrise');
  String get nextPrayer => pick('الصلاة القادمة', 'Next prayer');
  String get remaining => pick('متبقٍّ', 'remaining');

  // alarms
  String get newAlarm => pick('منبّه جديد', 'New Alarm');
  String get editAlarm => pick('تعديل المنبّه', 'Edit Alarm');
  String get noAlarms => pick('لا توجد منبّهات', 'No alarms');
  String get noAlarmsHint =>
      pick('أضف منبّهًا للفجر ليوقظك قبل الأذان.', 'Add a Fajr alarm to wake you before the adhan.');
  String get prayerAlarm => pick('منبّه صلاة', 'Prayer');
  String get customAlarm => pick('منبّه خاص', 'Custom');
  String get ringBefore => pick('الرنين قبل الوقت', 'Ring before');
  String get repeat => pick('التكرار', 'Repeat');
  String get label => pick('الاسم', 'Label');
  String get labelHint => pick('منبّه', 'Alarm');
  String get sound => pick('الصوت', 'Sound');
  String get time => pick('الوقت', 'Time');
  String get challenge => pick('تحدّي المربعات', 'Squares challenge');
  String get challengeHint => pick(
    'اضغط 5 مربعات متتالية لإيقاف المنبّه. عند إلغائه يتوقف المنبّه بالطريقة العادية.',
    'Tap 5 squares in a row to stop the alarm. When off, the alarm stops the usual way.',
  );
  String get challengeHintIos => pick(
    'يظهر زر التحدّي في شاشة المنبّه. يبقى زر الإيقاف الخاص بالنظام متاحًا دائمًا على iPhone.',
    'The alarm screen gets a challenge button. The system stop button always stays available on iPhone.',
  );
  String get tryIt => pick('تجربة', 'Try it');
  String get vibrate => pick('الاهتزاز', 'Vibration');
  String get deleteAlarm => pick('حذف المنبّه', 'Delete Alarm');
  String get everyDayText => pick('كل يوم', 'Every day');
  String get onceText => pick('مرة واحدة', 'Once');

  String minutes(int count) {
    if (!isArabic) return '$count min';
    if (count == 1) return 'دقيقة واحدة';
    if (count == 2) return 'دقيقتان';
    return count >= 3 && count <= 10 ? '$count دقائق' : '$count دقيقة';
  }

  String beforePrayer(Prayer value, int count) => count == 0
      ? pick('عند وقت ${prayer(value)}', 'At ${prayer(value)} time')
      : pick('قبل ${prayer(value)} بـ ${minutesAfterBi(count)}', '${minutes(count)} before ${prayer(value)}');

  String minutesAfterBi(int count) => count == 2 ? 'دقيقتين' : minutes(count);

  /// Monday first, matching [DateTime.weekday].
  String weekday(int day) => isArabic
      ? const ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][day - 1]
      : const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][day - 1];
  String weekdayShort(int day) => isArabic
      ? const ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'][day - 1]
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day - 1];
  String month(int month) => isArabic
      ? const [
          'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', //
          'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
        ][month - 1]
      : const [
          'January', 'February', 'March', 'April', 'May', 'June', //
          'July', 'August', 'September', 'October', 'November', 'December',
        ][month - 1];
  String date(DateTime day) => isArabic
      ? '${weekday(day.weekday)}، ${day.day} ${month(day.month)}'
      : '${weekday(day.weekday)}, ${month(day.month)} ${day.day}';

  String days(Set<int> days) {
    if (days.isEmpty) return onceText;
    if (days.length == 7) return everyDayText;
    // The week starts on Saturday here.
    return weekOrder.where(days.contains).map(weekdayShort).join(isArabic ? '، ' : ', ');
  }

  static const List<int> weekOrder = [6, 7, 1, 2, 3, 4, 5];

  String alarmTitle(Alarm alarm) {
    if (alarm.label.isNotEmpty) return alarm.label;
    final value = alarm.prayer;
    return value == null ? labelHint : pick('صلاة ${prayer(value)}', '${prayer(value)} prayer');
  }

  String alarmSubtitle(Alarm alarm) {
    final value = alarm.prayer;
    return value == null ? appName : beforePrayer(value, alarm.minutesBefore);
  }

  String ringsIn(Duration left) {
    final total = left.inMinutes + 1;
    final d = total ~/ 1440, h = total % 1440 ~/ 60, m = total % 60;
    final parts = [
      if (d > 0) pick('$d ي', '${d}d'),
      if (h > 0) pick('$h س', '${h}h'),
      if (m > 0 && d == 0) pick('$m د', '${m}m'),
    ];
    return pick('يرن بعد ${parts.join(' و')}', 'Rings in ${parts.join(' ')}');
  }

  // permissions
  String get permissionsTitle => pick('المنبّه يحتاج إذنك', 'The alarm needs your permission');
  String get permissionsBody =>
      pick('بدون هذه الأذونات قد لا يرن المنبّه في وقته.', 'Without these permissions the alarm may not ring on time.');
  String permission(String name) => switch (name) {
    'alarm' => pick('المنبّهات', 'Alarms'),
    'notifications' => pick('الإشعارات', 'Notifications'),
    'exactAlarm' => pick('المنبّه في الوقت الدقيق', 'Exact alarms'),
    'fullScreen' => pick('الظهور فوق شاشة القفل', 'Show over the lock screen'),
    _ => pick('العمل دون قيود البطارية', 'Unrestricted battery use'),
  };
  String get allow => pick('السماح', 'Allow');
  String get allGranted => pick('كل الأذونات مفعّلة', 'All permissions are on');

  // ringing
  String get stop => pick('إيقاف', 'Stop');
  String get slideToStop => pick('اسحب للإيقاف', 'slide to stop');
  String get openChallenge => pick('بدء التحدّي', 'Start challenge');
  String get tapSquare => pick('اضغط على المربع', 'Tap the square');
  String get prayerBetter => 'الصلاة خير من النوم';
  String get wakeDone => pick('صباح الخير والبركة', 'Good morning');

  // sounds
  String get fajrSounds => pick('أصوات الفجر', 'Fajr sounds');
  String get tones => pick('النغمات', 'Tones');
  String get mySounds => pick('أصواتي', 'My sounds');
  String get addSound => pick('إضافة صوت أو فيديو', 'Add audio or video');
  String get addSoundHint => pick(
    'حتى 10 دقائق. يُحفظ الفيديو كصوت فقط. يمكنك أيضًا مشاركة المقطع إلى التطبيق.',
    'Up to 10 minutes. Videos are saved as audio. You can also share a clip to the app.',
  );
  String get addSoundHintDesktop => pick(
    'حتى 10 دقائق. يُحفظ الفيديو كصوت فقط. يمكنك أيضًا سحب الملف وإفلاته هنا.',
    'Up to 10 minutes. Videos are saved as audio. You can also drop a file here.',
  );
  String get importing => pick('جارٍ حفظ الصوت…', 'Saving the sound…');
  String get imported => pick('تمت إضافة الصوت', 'Sound added');
  String get clipStart => pick('بداية المقطع على iPhone', 'Start point on iPhone');
  String get clipHint => pick(
    'يرن iPhone بجزء مدته 30 ثانية. اختر من أين يبدأ.',
    'iPhone alarms play a 30 second part. Choose where it starts.',
  );
  String get rename => pick('إعادة التسمية', 'Rename');
  String importError(String code) => switch (code) {
    'too_long' => pick(
      'المقطع أطول من 10 دقائق. اختر مقطعًا أقصر.',
      'The clip is longer than 10 minutes. Choose a shorter one.',
    ),
    'no_audio' => pick('لا يوجد صوت في هذا الملف.', 'This file has no audio.'),
    _ => pick('تعذّر فتح هذا الملف. جرّب صيغة أخرى مثل MP3 أو MP4.', 'This file could not be opened. Try MP3 or MP4.'),
  };

  // prayer log
  String get thisWeek => pick('شجرة هذا الأسبوع', "This week's tree");
  String get treeHint =>
      pick('كل صلاة تُنبت ورقة، واليوم المكتمل يُزهر.', 'Each prayer grows a leaf. A full day blooms.');
  String get today => pick('اليوم', 'Today');
  String get streak => pick('أيام متتالية', 'Day streak');
  String get best => pick('أفضل سلسلة', 'Best streak');
  String get weekTotal => pick('صلوات الأسبوع', 'This week');
  String get commitment => pick('الالتزام في آخر 30 يومًا', 'Last 30 days');
  String get notYet => pick('لم يحن وقتها بعد', 'Not yet');

  // adhkar
  String dhikrCategory(DhikrCategory category) => switch (category) {
    DhikrCategory.waking => pick('أذكار الاستيقاظ', 'Waking up'),
    DhikrCategory.morning => pick('أذكار الصباح', 'Morning adhkar'),
    DhikrCategory.evening => pick('أذكار المساء', 'Evening adhkar'),
  };
  String get reminderBody => pick('حان وقت قراءة الأذكار', 'Time to read your adhkar');
  String get reminders => pick('تذكير الأذكار', 'Adhkar reminders');
  String get eveningWording => 'وفي المساء يقول:';
  String get readAgain => pick('البدء من جديد', 'Start again');
  String get adhkarDone => pick('أتممت الأذكار، تقبّل الله', 'Completed, may Allah accept');
  String readOf(int done, int total) => pick('$done من $total', '$done of $total');

  // qibla
  String qiblaDegrees(int degrees) => pick('$degrees° من الشمال', '$degrees° from north');
  String get qiblaFacing => pick('أنت باتجاه القبلة', 'You are facing the qibla');
  String get qiblaTurn => pick('أدر الهاتف حتى يصل السهم إلى الأعلى', 'Turn until the arrow points up');
  String get qiblaStatic => pick(
    'لا توجد بوصلة في هذا الجهاز. السهم محسوب من الشمال.',
    'This device has no compass. The arrow is measured from north.',
  );
  String get qiblaCalibrate => pick(
    'أبعد الهاتف عن المعادن وحرّكه بشكل 8 إذا لم يكن الاتجاه دقيقًا.',
    'Keep away from metal and move the phone in a figure 8 if it seems off.',
  );
  String fromCity(String city) => pick('من $city', 'From $city');

  // welcome
  String get chooseLanguage => pick('اختر لغتك', 'Choose your language');
  String get welcomeLine =>
      pick('يوقظك للفجر، ويذكّرك بصلاتك وأذكارك.', 'Wakes you for Fajr and keeps your prayers close.');
  String get start => pick('ابدأ', 'Get started');
  String get languageHint => pick('يمكنك تغييرها لاحقًا من الإعدادات.', 'You can change it later in Settings.');

  // developer and about
  String get aboutDeveloper => pick('حول التطبيق والمطوّر', 'About & Developer');
  String version(String name, String build) => pick('الإصدار $name ($build)', 'Version $name ($build)');
  String get developer => pick('المطوّر', 'Developer');
  String get developerName => pick('حارث بشار', 'Harith Bashar');
  String get developerRole => pick('تصميم وتطوير التطبيق', 'Design and development');
  String get website => pick('الموقع الشخصي', 'Website');
  String get project => pick('المشروع', 'Project');
  String get sourceCode => pick('الشيفرة المصدرية', 'Source code');
  String get license => pick('الرخصة', 'License');
  String get openSourceLicenses => pick('تراخيص المكتبات مفتوحة المصدر', 'Open source licenses');
  String get privacy => pick('الخصوصية', 'Privacy');
  String get privacyBody => pick(
    'لا يجمع منبّه الفجر أي بيانات ولا يرسل شيئًا عبر الإنترنت. المنبّهات والأصوات وسجل الصلاة محفوظة على جهازك فقط، ولا يوجد حساب ولا إعلانات ولا تتبّع.',
    'Fajer Alarm collects no data and sends nothing over the internet. Your alarms, sounds and prayer log stay on your device. There is no account, no ads and no tracking.',
  );
  String get acknowledgements => pick('شكر وتقدير', 'Acknowledgements');
  String get adhkarSource => pick('نصوص الأذكار: كتاب حصن المسلم', 'Adhkar: Hisn al-Muslim');
  String get timesSource => pick('مواقيت الصلاة: تقويم مدينة الموصل', 'Prayer times: the Mosul timetable');
  String get madeIn => pick('صُنع بعناية في الموصل', 'Made with care in Mosul');
  String get back => pick('رجوع', 'Back');

  // settings
  String get languageText => pick('اللغة', 'Language');
  String get systemDefault => pick('النظام', 'System');
  String get appearance => pick('المظهر', 'Appearance');
  String get light => pick('فاتح', 'Light');
  String get dark => pick('داكن', 'Dark');
  String get city => pick('المدينة', 'City');
  String get cityHint =>
      pick('تتغير المواقيت والمنبّهات والودجت حسب المدينة', 'Prayer times, alarms and widgets follow the city');
  String get chooseCity => pick('اختر مدينتك', 'Choose your city');
  String get cityNote => pick(
    'التطبيق لا يستخدم الموقع الجغرافي أبدًا. اختر أقرب مدينة إليك وتُضاف مدن أخرى لاحقًا.',
    'The app never uses your location. Pick the nearest city; more are coming.',
  );
  String get sounds => pick('الأصوات', 'Sounds');
  String get openAtLogin => pick('التشغيل مع بدء الجهاز', 'Open at login');
  String get desktopNote => pick(
    'أبقِ التطبيق يعمل في شريط النظام ليرن المنبّه. لا يرن المنبّه إذا كان الجهاز نائمًا.',
    'Keep the app running in the system tray so alarms can ring. They cannot ring while the computer sleeps.',
  );
  String get showWindow => pick('فتح التطبيق', 'Open Fajer Alarm');
  String get quit => pick('إنهاء', 'Quit');
  String get permissions => pick('الأذونات', 'Permissions');
  String get about => pick('حول التطبيق', 'About');
  String get aboutBody => pick(
    'تطبيق مجاني مفتوح المصدر. كل بياناتك محفوظة على جهازك فقط.\nنصوص الأذكار من كتاب حصن المسلم.',
    'Free and open source. Your data stays on your device.\nAdhkar texts are from Hisn al-Muslim.',
  );
}

/// A clock time split the way the Clock app shows it: big digits, small period.
class ClockText {
  ClockText(int minutesOfDay, Strings strings)
    : digits = '${hour12(minutesOfDay)}:${'${minutesOfDay % 60}'.padLeft(2, '0')}',
      period = minutesOfDay % 1440 < 720 ? strings.am : strings.pm;

  final String digits;
  final String period;

  static int hour12(int minutes) {
    final hour = minutes % 1440 ~/ 60 % 12;
    return hour == 0 ? 12 : hour;
  }

  @override
  String toString() => '$digits $period';
}
