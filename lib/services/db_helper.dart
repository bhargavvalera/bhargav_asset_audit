import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../model/asset_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('asset_audit.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE assets (
        assetId TEXT PRIMARY KEY,
        assetCode TEXT NOT NULL,
        assetName TEXT NOT NULL,
        category TEXT NOT NULL,
        location TEXT NOT NULL,
        rfidTag TEXT NOT NULL,
        isAudited INTEGER NOT NULL,
        condition TEXT,
        remarks TEXT,
        auditedAt TEXT,
        syncStatus TEXT NOT NULL
      )
    ''');
  }

  // Insert/Update from API without overwriting unsynced local audits
  Future<void> upsertAssetsFromApi(List<AssetModel> assets) async {
    final db = await instance.database;
    final batch = db.batch();

    for (var asset in assets) {
      final existing = await db.query(
        'assets',
        where: 'assetId = ?',
        whereArgs: [asset.assetId],
      );

      if (existing.isEmpty) {
        batch.insert('assets', asset.toMap());
      } else {
        final localStatus = existing.first['syncStatus'] as String?;
        // Sirf tabhi update karein jab local par unsynced audit na ho
        if (localStatus != 'pending' && localStatus != 'failed') {
          batch.update(
            'assets',
            asset.toMap(),
            where: 'assetId = ?',
            whereArgs: [asset.assetId],
          );
        }
      }
    }
    await batch.commit(noResult: true);
  }

  Future<List<AssetModel>> getAllAssets() async {
    final db = await instance.database;
    final result = await db.query('assets', orderBy: 'assetCode ASC');
    return result.map((map) => AssetModel.fromMap(map)).toList();
  }

  // Save offline audit (prevents duplicate by updating the same assetId row)
  Future<void> saveAudit(AssetModel asset) async {
    final db = await instance.database;
    await db.update(
      'assets',
      asset.toMap(),
      where: 'assetId = ?',
      whereArgs: [asset.assetId],
    );
  }

  Future<List<AssetModel>> getPendingSyncAssets() async {
    final db = await instance.database;
    final result = await db.query(
      'assets',
      where: 'syncStatus = ? OR syncStatus = ?',
      whereArgs: ['pending', 'failed'],
    );
    return result.map((map) => AssetModel.fromMap(map)).toList();
  }

  Future<void> updateSyncStatus(String assetId, String status) async {
    final db = await instance.database;
    await db.update(
      'assets',
      {'syncStatus': status},
      where: 'assetId = ?',
      whereArgs: [assetId],
    );
  }
}
