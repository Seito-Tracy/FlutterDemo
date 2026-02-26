import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static Database? _database;
  static Database? _externalDatabase;
  static String? _currentExternalDatabasePath;
  static const String _databaseName = 'app_database.db';
  static const int _databaseVersion = 1;
  static const String _assetDatabaseName = 'shop.db';

  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Database? get currentExternalDatabase => _externalDatabase;
  String? get currentExternalDatabasePath => _currentExternalDatabasePath;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(path, version: _databaseVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    debugPrint('数据库创建完成，版本: $version');
  }

  /// 从 assets 加载 shop.db 到应用目录
  Future<String> _loadShopDatabase() async {
    try {
      // 获取应用文档目录
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String dbPath = join(appDocDir.path, 'databases', _assetDatabaseName);
      
      // 检查数据库是否已经存在
      if (await File(dbPath).exists()) {
        debugPrint('shop.db 已存在: $dbPath');
        return dbPath;
      }
      
      // 确保目录存在
      await Directory(dirname(dbPath)).create(recursive: true);
      
      // 从 assets 复制数据库文件
      debugPrint('正在从 assets 复制 shop.db...');
      ByteData data = await rootBundle.load(_assetDatabaseName);
      List<int> bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(dbPath).writeAsBytes(bytes, flush: true);
      
      debugPrint('✓ shop.db 复制成功: $dbPath');
      return dbPath;
    } catch (e) {
      debugPrint('加载 shop.db 失败: $e');
      rethrow;
    }
  }

  /// 自动打开 shop.db
  Future<Database?> openShopDatabase() async {
    try {
      if (_externalDatabase != null && _currentExternalDatabasePath != null) {
        debugPrint('shop.db 已打开');
        return _externalDatabase;
      }
      
      // 加载数据库文件
      String dbPath = await _loadShopDatabase();
      
      // 打开数据库
      Database db = await openDatabase(dbPath, readOnly: true);
      
      _externalDatabase = db;
      _currentExternalDatabasePath = dbPath;
      
      debugPrint('✓ shop.db 打开成功');
      return db;
    } catch (e) {
      debugPrint('打开 shop.db 失败: $e');
      return null;
    }
  }

  Future<Database?> openExternalDatabase(String filePath, {String? password}) async {
    try {
      if (_externalDatabase != null && _currentExternalDatabasePath == filePath) {
        return _externalDatabase;
      }
      
      if (_externalDatabase != null) {
        await _externalDatabase!.close();
        _externalDatabase = null;
        _currentExternalDatabasePath = null;
      }
      
      if (!await File(filePath).exists()) {
        throw Exception('文件不存在: $filePath');
      }
      
      // 直接打开数据库（不支持加密）
      Database db = await openDatabase(filePath, readOnly: true);
      
      _externalDatabase = db;
      _currentExternalDatabasePath = filePath;
      
      return db;
    } catch (e) {
      debugPrint('打开外部数据库失败: $e');
      return null;
    }
  }

  Future<List<String>> getTableNames(Database? db) async {
    try {
      if (db == null) return [];
      List<Map<String, dynamic>> tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
      );
      return tables.map((table) => table['name'] as String).toList();
    } catch (e) {
      debugPrint('获取表名失败: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTableColumns(Database? db, String tableName) async {
    try {
      if (db == null) return [];
      return await db.rawQuery('PRAGMA table_info($tableName)');
    } catch (e) {
      debugPrint('获取表结构失败: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> queryTable(Database? db, String tableName, {int limit = 100}) async {
    try {
      if (db == null) return [];
      return await db.query(tableName, limit: limit);
    } catch (e) {
      debugPrint('查询表数据失败: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> executeQuery(Database? db, String sql) async {
    try {
      if (db == null) return [];
      return await db.rawQuery(sql);
    } catch (e) {
      debugPrint('执行查询失败: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> performanceTest(Database? db) async {
    List<Map<String, dynamic>> results = [];
    try {
      List<String> tableNames = await getTableNames(db);
      for (String tableName in tableNames) {
        Stopwatch stopwatch = Stopwatch()..start();
        try {
          if (db == null) continue;
          List<Map<String, dynamic>> data = await db.rawQuery('SELECT * FROM $tableName');
          stopwatch.stop();
          List<Map<String, dynamic>> countResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
          int rowCount = countResult.first['count'] as int;
          List<Map<String, dynamic>> columns = await getTableColumns(db, tableName);
          int columnCount = columns.length;
          
          int estimatedSize = 0;
          for (var row in data) {
            for (var value in row.values) {
              if (value != null) estimatedSize += value.toString().length;
            }
          }
          results.add({
            'tableName': tableName,
            'rowCount': rowCount,
            'columnCount': columnCount,
            'queryTime': stopwatch.elapsedMilliseconds,
            'estimatedSizeBytes': estimatedSize,
            'estimatedSizeKB': (estimatedSize / 1024).toStringAsFixed(2),
            'avgTimePerRow': rowCount > 0 ? (stopwatch.elapsedMilliseconds / rowCount).toStringAsFixed(3) : '0',
            'status': 'success',
            'error': null,
          });
        } catch (e) {
          stopwatch.stop();
          results.add({
            'tableName': tableName,
            'rowCount': 0,
            'columnCount': 0,
            'queryTime': stopwatch.elapsedMilliseconds,
            'estimatedSizeBytes': 0,
            'estimatedSizeKB': '0',
            'avgTimePerRow': '0',
            'status': 'error',
            'error': e.toString(),
          });
        }
      }
    } catch (e) {
      results.add({
        'tableName': 'ERROR',
        'rowCount': 0,
        'columnCount': 0,
        'queryTime': 0,
        'estimatedSizeBytes': 0,
        'estimatedSizeKB': '0',
        'avgTimePerRow': '0',
        'status': 'error',
        'error': e.toString(),
      });
    }
    return results;
  }

  Future<Map<String, dynamic>> getTableStats(Database? db, String tableName) async {
    try {
      if (db == null) return {'tableName': tableName, 'error': 'Database is null'};
      
      List<Map<String, dynamic>> countResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      int rowCount = countResult.first['count'] as int;
      List<Map<String, dynamic>> columns = await getTableColumns(db, tableName);
      int columnCount = columns.length;
      List<Map<String, dynamic>> indexes = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='index' AND tbl_name='$tableName'");
      
      return {
        'tableName': tableName,
        'rowCount': rowCount,
        'columnCount': columnCount,
        'indexCount': indexes.length,
        'columns': columns.map((col) => {
          'name': col['name'],
          'type': col['type'],
          'notNull': col['notnull'] == 1,
          'primaryKey': col['pk'] == 1,
        }).toList(),
        'indexes': indexes.map((idx) => idx['name']).toList(),
      };
    } catch (e) {
      return {'tableName': tableName, 'error': e.toString()};
    }
  }

  Future<void> closeExternalDatabase() async {
    if (_externalDatabase != null) {
      await _externalDatabase!.close();
      _externalDatabase = null;
      _currentExternalDatabasePath = null;
    }
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
