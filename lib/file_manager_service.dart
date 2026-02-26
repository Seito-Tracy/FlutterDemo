import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class FileManagerService {
  static final FileManagerService _instance = FileManagerService._internal();
  factory FileManagerService() => _instance;
  FileManagerService._internal();

  static const MethodChannel _channel = MethodChannel('file_manager_service');

  // 选择文件并自动复制到应用目录
  Future<String?> pickAndCopyFile() async {
    try {
      final String? result = await _channel.invokeMethod('pickAndCopyFile');
      return result;
    } catch (e) {
      debugPrint('选择和复制文件失败: $e');
      rethrow;
    }
  }

  // 获取应用Documents目录路径
  Future<String> getAppDocumentsPath() async {
    Directory appDocDir = await getApplicationDocumentsDirectory();
    return appDocDir.path;
  }

  // 创建数据库目录
  Future<String> createDatabaseDirectory() async {
    Directory appDocDir = await getApplicationDocumentsDirectory();
    Directory dbDir = Directory(path.join(appDocDir.path, 'databases'));
    
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }
    
    return dbDir.path;
  }

  // 扫描应用数据库目录中的SQLite文件
  Future<List<FileInfo>> scanDatabaseFiles() async {
    try {
      String dbDirPath = await createDatabaseDirectory();
      Directory dbDir = Directory(dbDirPath);
      
      List<FileSystemEntity> entities = await dbDir.list().toList();
      List<FileInfo> files = [];

      for (FileSystemEntity entity in entities) {
        if (entity is File) {
          String fileName = path.basename(entity.path);
          if (_isSQLiteFile(fileName)) {
            FileStat stat = await entity.stat();
            files.add(FileInfo(
              name: fileName,
              path: entity.path,
              size: stat.size,
              modified: stat.modified,
            ));
          }
        }
      }

      // 按修改时间排序（最新的在前）
      files.sort((a, b) => b.modified.compareTo(a.modified));
      return files;
    } catch (e) {
      debugPrint('扫描数据库文件失败: $e');
      return [];
    }
  }

  // 检查是否是SQLite文件
  bool _isSQLiteFile(String fileName) {
    String lowerName = fileName.toLowerCase();
    return lowerName.endsWith('.db') || 
           lowerName.endsWith('.sqlite') || 
           lowerName.endsWith('.sqlite3') ||
           lowerName.endsWith('.db3') ||
           lowerName.endsWith('.cipher') ||
           lowerName.endsWith('.sqlcipher') ||
           lowerName.contains('database');
  }

  // 检查文件是否可能加密
  bool isPossiblyEncrypted(String fileName) {
    String lowerName = fileName.toLowerCase();
    return lowerName.contains('cipher') || 
           lowerName.contains('encrypt') ||
           lowerName.contains('secure') ||
           lowerName.endsWith('.cipher') ||
           lowerName.endsWith('.sqlcipher');
  }

  // 删除数据库文件
  Future<bool> deleteFile(String filePath) async {
    try {
      File file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        debugPrint('文件已删除: $filePath');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('删除文件失败: $e');
      return false;
    }
  }

  // 验证SQLite文件
  Future<bool> validateSQLiteFile(String filePath) async {
    try {
      File file = File(filePath);
      if (!await file.exists()) {
        return false;
      }

      // 读取文件头部，检查SQLite魔数
      List<int> header = await file.openRead(0, 16).first;
      String headerString = String.fromCharCodes(header);
      
      return headerString.startsWith('SQLite format 3');
    } catch (e) {
      debugPrint('验证SQLite文件失败: $e');
      return false;
    }
  }
}

// 文件信息类
class FileInfo {
  final String name;
  final String path;
  final int size;
  final DateTime modified;

  FileInfo({
    required this.name,
    required this.path, 
    required this.size,
    required this.modified,
  });

  String get sizeFormatted {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get modifiedFormatted {
    return '${modified.year}-${modified.month.toString().padLeft(2, '0')}-${modified.day.toString().padLeft(2, '0')} '
           '${modified.hour.toString().padLeft(2, '0')}:${modified.minute.toString().padLeft(2, '0')}';
  }
}