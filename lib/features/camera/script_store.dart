import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'script.dart';
import 'script_chunker.dart';
import 'script_schema.dart';

/// Videos and their scripts, saved on the device in SQLite.
///
/// [videos] is the in-memory array the screens read from. Every change is
/// written to the database first, then the array is refreshed.
class ScriptStore extends ChangeNotifier {
  ScriptStore._();
  static final instance = ScriptStore._();

  static const _selectedKey = 'selected_video';

  List<Video> videos = const [];
  String? _selectedId;

  Future<Database>? _db;
  int _lastId = 0;

  /// The video whose scripts the camera shows.
  Video? get selected {
    for (final video in videos) {
      if (video.id == _selectedId) return video;
    }
    return videos.isEmpty ? null : videos.last;
  }

  Future<Database> get _database => _db ??= _open().onError((Object e, s) {
    _db = null; // Try again next time.
    Error.throwWithStackTrace(e, s);
  });

  Future<Database> _open() async => openDatabase(
    '${await getDatabasesPath()}/vidpal.db',
    version: 2,
    // SQLite ignores "ON DELETE CASCADE" unless this is on.
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, _) async {
      await db.execute(createVideos);
      await db.execute(createScripts);
    },
    onUpgrade: (db, from, _) async {
      if (from < 2) {
        for (final sql in upgradeFromV1) {
          await db.execute(sql);
        }
      }
    },
  );

  String _newId(String kind) {
    final now = DateTime.now().microsecondsSinceEpoch;
    _lastId = now > _lastId ? now : _lastId + 1;
    return '${kind}_$_lastId';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedId = prefs.getString(_selectedKey);
    await _refresh(await _database);
  }

  Future<void> _refresh(Database db) async {
    final videoRows = await db.query('videos', orderBy: 'rowid');
    final scriptRows = await db.query('scripts', orderBy: 'rowid');
    final scripts = scriptRows.map(Script.fromMap).toList();
    videos = [
      for (final row in videoRows)
        Video(
          id: row['video_id'] as String,
          title: row['title'] as String,
          scripts: [
            for (final script in scripts)
              if (script.videoId == row['video_id']) script,
          ],
        ),
    ];
    notifyListeners();
  }

  Future<void> select(String videoId) async {
    _selectedId = videoId;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedKey, videoId);
  }

  /// Creates a video and makes it the one the camera shows.
  Future<String> addVideo(String title) async {
    final db = await _database;
    final id = _newId('video');
    await db.insert('videos', {'video_id': id, 'title': title});
    await _refresh(db);
    await select(id);
    return id;
  }

  Future<void> renameVideo(String id, String title) async {
    final db = await _database;
    await db.update(
      'videos',
      {'title': title},
      where: 'video_id = ?',
      whereArgs: [id],
    );
    await _refresh(db);
  }

  /// Deletes the video and all of its scripts.
  Future<void> deleteVideo(String id) async {
    final db = await _database;
    await db.delete('videos', where: 'video_id = ?', whereArgs: [id]);
    await _refresh(db);
  }

  Future<void> addScripts(String videoId, List<String> contents) async {
    final db = await _database;
    await db.transaction((txn) async {
      for (final text in contents) {
        final script = Script(
          id: _newId('script'),
          videoId: videoId,
          content: text,
        );
        await txn.insert('scripts', script.toMap());
      }
    });
    await _refresh(db);
  }

  /// Cuts [text] into memorizable bits and saves each one as a scene.
  /// Returns how many were added. Pasted and uploaded text both come here.
  Future<int> addText(String videoId, String text) async {
    final chunks = chunkText(text);
    if (chunks.isNotEmpty) await addScripts(videoId, chunks);
    return chunks.length;
  }

  Future<void> updateScript(String id, String content) async {
    final db = await _database;
    await db.update(
      'scripts',
      {'content': content},
      where: 'script_id = ?',
      whereArgs: [id],
    );
    await _refresh(db);
  }

  Future<void> deleteScript(String id) async {
    final db = await _database;
    await db.delete('scripts', where: 'script_id = ?', whereArgs: [id]);
    await _refresh(db);
  }
}
