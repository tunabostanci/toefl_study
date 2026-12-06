import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/db.dart';

String dayKey([DateTime? d]) {
  final x = d ?? DateTime.now();
  return '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
}

/// Takvim gününü tam sayıya çevirir (saat diliminden bağımsız).
int dayNum([DateTime? d]) {
  final x = d ?? DateTime.now();
  return DateTime.utc(x.year, x.month, x.day).millisecondsSinceEpoch ~/
      86400000;
}

/// Leitner kutularına göre tekrar aralıkları (gün).
const intervals = [0, 1, 2, 4, 8, 16, 32];

/// Oturum açmış kullanıcı ve onun ilerlemesi.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState I = AppState._();

  AppUser? user;
  Map<String, Progress> progress = {};
  Map<String, int> history = {};

  bool get loggedIn => user != null;

  Future<void> restore() async {
    final u = await AppDb.I.currentUser();
    if (u != null) await _load(u);
  }

  Future<void> _load(AppUser u) async {
    user = u;
    progress = await AppDb.I.loadProgress(u.id);
    history = await AppDb.I.loadHistory(u.id);
    notifyListeners();
  }

  Future<void> login(String username, String password) async =>
      _load(await AppDb.I.login(username, password));

  Future<void> register(String username, String name, String password) async =>
      _load(await AppDb.I.register(username, name, password));

  Future<void> logout() async {
    await AppDb.I.logout();
    user = null;
    progress = {};
    history = {};
    notifyListeners();
  }

  Future<void> resetProgress() async {
    await AppDb.I.resetProgress(user!.id);
    progress = {};
    history = {};
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await AppDb.I.deleteUser(user!.id);
    await logout();
  }

  /// Bir cevabı kaydeder: doğruysa kutu ilerler, yanlışsa başa döner.
  Future<void> mark(String key, bool ok) async {
    final pr = progress[key] ?? Progress();
    pr.box = ok ? min(pr.box + 1, intervals.length - 1) : 0;
    pr.dueDay = dayNum() + intervals[pr.box];
    pr.wrong = !ok;
    if (ok) {
      pr.correctCount++;
    } else {
      pr.wrongCount++;
    }
    progress[key] = pr;
    await AppDb.I.saveProgress(user!.id, key, pr);
    notifyListeners();
  }

  Future<void> saveDaily(int percent, int total) async {
    final k = dayKey();
    history[k] = percent;
    await AppDb.I.saveHistory(user!.id, k, percent, total);
    notifyListeners();
  }

  int boxOf(String key) => progress[key]?.box ?? 0;

  /// Hatalarım ekranında tekrar edilebilen (kelime ve gramer) yanlışlar.
  List<String> get wrongKeys => progress.entries
      .where((e) =>
          e.value.wrong && (e.key.startsWith('v') || e.key.startsWith('g')))
      .map((e) => e.key)
      .toList();

  int get learnedWords => progress.entries
      .where((e) => e.key.startsWith('v') && e.value.box >= 3)
      .length;

  int get streak {
    var d = DateTime.now();
    if (!history.containsKey(dayKey(d))) {
      d = d.subtract(const Duration(days: 1));
    }
    var s = 0;
    while (history.containsKey(dayKey(d))) {
      s++;
      d = d.subtract(const Duration(days: 1));
    }
    return s;
  }
}
