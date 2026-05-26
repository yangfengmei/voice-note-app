import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/record_item.dart';

/// SQLite 数据库服务
class DatabaseService {
  static Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'voice_note.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL DEFAULT '',
            original_text TEXT NOT NULL DEFAULT '',
            polished_text TEXT NOT NULL DEFAULT '',
            polish_mode TEXT NOT NULL DEFAULT '通用整理',
            audio_path TEXT NOT NULL DEFAULT '',
            duration INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  /// 插入新记录
  Future<int> insert(RecordItem item) async {
    final db = await _db;
    return await db.insert('records', item.toMap());
  }

  /// 获取所有记录（按时间倒序）
  Future<List<RecordItem>> getAll() async {
    final db = await _db;
    final maps = await db.query('records', orderBy: 'created_at DESC');
    return maps.map((m) => RecordItem.fromMap(m)).toList();
  }

  /// 根据ID获取记录
  Future<RecordItem?> getById(int id) async {
    final db = await _db;
    final maps = await db.query('records', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return RecordItem.fromMap(maps.first);
  }

  /// 更新记录
  Future<int> update(RecordItem item) async {
    final db = await _db;
    return await db.update(
      'records',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// 删除记录
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete('records', where: 'id = ?', whereArgs: [id]);
  }
}
