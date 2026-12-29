import 'dart:async';

import 'package:flutter/foundation.dart';

import 'json_store.dart';

/// The electronic tasbih: every pearl counted, kept between visits.
class TasbihService extends ChangeNotifier {
  TasbihService(this.store);

  final JsonStore store;

  /// Pearls on one strand before a new one starts.
  static const int perStrand = 30;

  /// Every pearl moved since the last reset.
  int count = 0;
  Timer? saving;

  int get strands => count ~/ perStrand;
  int get onStrand => count % perStrand;

  Future<void> load() async {
    final json = await store.read('tasbih') as Map<String, dynamic>?;
    count = json?['count'] as int? ?? 0;
  }

  void add() {
    count++;
    notifyListeners();
    // Fast counting writes once it pauses, not on every tap.
    saving?.cancel();
    saving = Timer(const Duration(milliseconds: 700), save);
  }

  void reset() {
    count = 0;
    notifyListeners();
    save();
  }

  Future<void> save() => store.write('tasbih', {'count': count});
}
