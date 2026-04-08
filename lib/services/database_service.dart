import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/entry.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'location_counter.db'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            timestamp TEXT NOT NULL,
            note TEXT
          )
        ''');
      },
      version: 1,
    );
  }

  Future<Entry> insertEntry(Entry entry) async {
    final db = await database;
    final id = await db.insert('entries', entry.toMap());
    return Entry(
      id: id,
      latitude: entry.latitude,
      longitude: entry.longitude,
      timestamp: entry.timestamp,
      note: entry.note,
    );
  }

  Future<List<Entry>> getAllEntries() async {
    final db = await database;
    final maps = await db.query('entries', orderBy: 'timestamp DESC');
    return maps.map(Entry.fromMap).toList();
  }

  Future<int> getCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM entries');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> updateEntry(Entry entry) async {
    final db = await database;
    await db.update(
      'entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteEntry(int id) async {
    final db = await database;
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, int>> getCountsByDate() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT DATE(timestamp) as date, COUNT(*) as count
      FROM entries
      GROUP BY DATE(timestamp)
      ORDER BY date DESC
      LIMIT 14
    ''');
    return {
      for (final row in result)
        row['date'] as String: row['count'] as int,
    };
  }
}
