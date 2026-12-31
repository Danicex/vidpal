import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'script.dart';

/// The scripts, saved on the device in SQLite.
///
/// [scripts] is the in-memory array of objects the screens read from. Every
/// change is written to the database first, then the array is refreshed.
class ScriptStore {
  ScriptStore._();
  static final instance = ScriptStore._();

  static const _table = 'scripts';

  final scripts = ValueNotifier<List<Script>>(const []);

  Future<Database>? _db;
  int _lastId = 0;

  Future<Database> get _database => _db ??= _open().onError((Object e, s) {
    _db = null; // Try again next time.
    Error.throwWithStackTrace(e, s);
  });

  Future<Database> _open() async => openDatabase(
    '${await getDatabasesPath()}/vidpal.db',
    version: 1,
    onCreate: (db, _) async {
      await db.execute(
        'CREATE TABLE $_table (script_id TEXT PRIMARY KEY, content TEXT NOT NULL)',
      );
      // Examples, so the camera card has something to show on first run.
      for (final text in [
        'Hi, welcome to my channel. Today I want to show you something new.',
        'Thanks for watching. Follow for more!',
      ]) {
        await db.insert(_table, Script(id: _newId(), content: text).toMap());
      }
    },
  );

  String _newId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    _lastId = now > _lastId ? now : _lastId + 1;
    return 'script_$_lastId';
  }

  Future<void> load() async => _refresh(await _database);

  Future<void> _refresh(Database db) async {
    final rows = await db.query(_table, orderBy: 'rowid');
    scripts.value = rows.map(Script.fromMap).toList();
  }

  Future<void> add(List<String> contents) async {
    final db = await _database;
    await db.transaction((txn) async {
      for (final text in contents) {
        await txn.insert(_table, Script(id: _newId(), content: text).toMap());
      }
    });
    await _refresh(db);
  }

  Future<void> update(String id, String content) async {
    final db = await _database;
    await db.update(
      _table,
      {'content': content},
      where: 'script_id = ?',
      whereArgs: [id],
    );
    await _refresh(db);
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(_table, where: 'script_id = ?', whereArgs: [id]);
    await _refresh(db);
  }
}
