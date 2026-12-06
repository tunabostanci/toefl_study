import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppUser {
  final int id;
  final String username;
  final String displayName;
  const AppUser(this.id, this.username, this.displayName);
}

/// Bir sorunun tekrar (Leitner) durumu.
class Progress {
  int box;
  int dueDay;
  bool wrong;
  int correctCount;
  int wrongCount;
  Progress(
      {this.box = 0,
      this.dueDay = 0,
      this.wrong = false,
      this.correctCount = 0,
      this.wrongCount = 0});
}

class Writing {
  final int id;
  final int promptIndex;
  final String text;
  final int words;
  final DateTime createdAt;
  const Writing(
      this.id, this.promptIndex, this.text, this.words, this.createdAt);
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Yerel SQLite veritabanı: kullanıcılar, ilerleme, sınav geçmişi, oturum.
class AppDb {
  AppDb._();
  static final AppDb I = AppDb._();
  late Database _db;

  Future<void> open() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'gunluk_sinav.db'),
      version: 2,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) await _createWritings(db);
      },
      onCreate: (db, v) async {
        await _createWritings(db);
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE COLLATE NOCASE,
            display_name TEXT NOT NULL,
            pass_hash TEXT NOT NULL,
            salt TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE progress(
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            item_key TEXT NOT NULL,
            box INTEGER NOT NULL DEFAULT 0,
            due_day INTEGER NOT NULL DEFAULT 0,
            wrong INTEGER NOT NULL DEFAULT 0,
            correct_count INTEGER NOT NULL DEFAULT 0,
            wrong_count INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY(user_id, item_key)
          )''');
        await db.execute('''
          CREATE TABLE history(
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            day TEXT NOT NULL,
            score INTEGER NOT NULL,
            total INTEGER NOT NULL,
            PRIMARY KEY(user_id, day)
          )''');
        await db.execute('''
          CREATE TABLE session(
            id INTEGER PRIMARY KEY CHECK(id = 1),
            user_id INTEGER REFERENCES users(id) ON DELETE CASCADE
          )''');
      },
    );
  }

  static Future<void> _createWritings(Database db) => db.execute('''
          CREATE TABLE writings(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            prompt_index INTEGER NOT NULL,
            body TEXT NOT NULL,
            word_count INTEGER NOT NULL,
            created_at TEXT NOT NULL
          )''');

  // ---------- Parola ----------
  static String _newSalt() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  /// Tuzlu, 10.000 tur SHA-256. Yerel bir uygulama için yeterli;
  /// parola hiçbir zaman düz metin olarak saklanmaz.
  static String _hash(String password, String salt) {
    List<int> bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < 10000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64.encode(bytes);
  }

  AppUser _userFrom(Map<String, Object?> r) => AppUser(
      r['id'] as int, r['username'] as String, r['display_name'] as String);

  // ---------- Kimlik ----------
  Future<AppUser> register(
      String username, String displayName, String password) async {
    final u = username.trim();
    if (u.length < 3) {
      throw AuthException('Kullanıcı adı en az 3 karakter olmalı.');
    }
    if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(u)) {
      throw AuthException(
          'Kullanıcı adında yalnızca harf, rakam, nokta ve alt çizgi olabilir.');
    }
    if (password.length < 6) {
      throw AuthException('Parola en az 6 karakter olmalı.');
    }
    final exists = await _db.query('users',
        columns: ['id'], where: 'username = ?', whereArgs: [u], limit: 1);
    if (exists.isNotEmpty) {
      throw AuthException('Bu kullanıcı adı zaten alınmış.');
    }
    final salt = _newSalt();
    final name = displayName.trim().isEmpty ? u : displayName.trim();
    final id = await _db.insert('users', {
      'username': u,
      'display_name': name,
      'pass_hash': _hash(password, salt),
      'salt': salt,
      'created_at': DateTime.now().toIso8601String(),
    });
    final user = AppUser(id, u, name);
    await _setSession(id);
    return user;
  }

  Future<AppUser> login(String username, String password) async {
    final rows = await _db.query('users',
        where: 'username = ?', whereArgs: [username.trim()], limit: 1);
    if (rows.isEmpty) throw AuthException('Kullanıcı adı veya parola hatalı.');
    final r = rows.first;
    if (_hash(password, r['salt'] as String) != r['pass_hash']) {
      throw AuthException('Kullanıcı adı veya parola hatalı.');
    }
    await _setSession(r['id'] as int);
    return _userFrom(r);
  }

  Future<void> _setSession(int userId) => _db.insert(
      'session', {'id': 1, 'user_id': userId},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> logout() => _db.delete('session');

  Future<AppUser?> currentUser() async {
    final rows = await _db.rawQuery(
        'SELECT u.* FROM session s JOIN users u ON u.id = s.user_id WHERE s.id = 1');
    return rows.isEmpty ? null : _userFrom(rows.first);
  }

  Future<List<AppUser>> allUsers() async {
    final rows = await _db.query('users', orderBy: 'username');
    return rows.map(_userFrom).toList();
  }

  Future<void> deleteUser(int userId) =>
      _db.delete('users', where: 'id = ?', whereArgs: [userId]);

  // ---------- İlerleme ----------
  Future<Map<String, Progress>> loadProgress(int userId) async {
    final rows = await _db
        .query('progress', where: 'user_id = ?', whereArgs: [userId]);
    return {
      for (final r in rows)
        r['item_key'] as String: Progress(
          box: r['box'] as int,
          dueDay: r['due_day'] as int,
          wrong: (r['wrong'] as int) == 1,
          correctCount: r['correct_count'] as int,
          wrongCount: r['wrong_count'] as int,
        ),
    };
  }

  Future<void> saveProgress(int userId, String key, Progress pr) =>
      _db.insert(
        'progress',
        {
          'user_id': userId,
          'item_key': key,
          'box': pr.box,
          'due_day': pr.dueDay,
          'wrong': pr.wrong ? 1 : 0,
          'correct_count': pr.correctCount,
          'wrong_count': pr.wrongCount,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<void> resetProgress(int userId) async {
    await _db.delete('progress', where: 'user_id = ?', whereArgs: [userId]);
    await _db.delete('history', where: 'user_id = ?', whereArgs: [userId]);
  }

  // ---------- Geçmiş ----------
  Future<Map<String, int>> loadHistory(int userId) async {
    final rows =
        await _db.query('history', where: 'user_id = ?', whereArgs: [userId]);
    return {for (final r in rows) r['day'] as String: r['score'] as int};
  }

  Future<void> saveHistory(int userId, String day, int percent, int total) =>
      _db.insert(
        'history',
        {'user_id': userId, 'day': day, 'score': percent, 'total': total},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---------- Yazılar ----------
  Future<int> saveWriting(
          int userId, int promptIndex, String body, int words) =>
      _db.insert('writings', {
        'user_id': userId,
        'prompt_index': promptIndex,
        'body': body,
        'word_count': words,
        'created_at': DateTime.now().toIso8601String(),
      });

  Future<void> updateWriting(int id, String body, int words) => _db.update(
      'writings', {'body': body, 'word_count': words},
      where: 'id = ?', whereArgs: [id]);

  Future<List<Writing>> loadWritings(int userId) async {
    final rows = await _db.query('writings',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'id DESC');
    return [
      for (final r in rows)
        Writing(
          r['id'] as int,
          r['prompt_index'] as int,
          r['body'] as String,
          r['word_count'] as int,
          DateTime.parse(r['created_at'] as String),
        ),
    ];
  }

  Future<void> deleteWriting(int id) =>
      _db.delete('writings', where: 'id = ?', whereArgs: [id]);
}
