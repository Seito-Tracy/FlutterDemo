import 'dart:io';
import 'package:sqflite/sqflite.dart';

void main() async {
  print('正在打开 shop.db...');
  
  try {
    // 打开数据库
    Database db = await openDatabase('shop.db', readOnly: true);
    
    // 获取所有表
    List<Map<String, dynamic>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
    );
    
    print('\n✓ 数据库打开成功！');
    print('找到 ${tables.length} 个表：\n');
    
    for (var table in tables) {
      String tableName = table['name'];
      
      // 获取表的行数
      List<Map<String, dynamic>> countResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      int rowCount = countResult.first['count'] as int;
      
      // 获取表的列数
      List<Map<String, dynamic>> columns = await db.rawQuery('PRAGMA table_info($tableName)');
      int columnCount = columns.length;
      
      print('  • $tableName ($rowCount 行, $columnCount 列)');
    }
    
    print('\n数据库信息：');
    print('  文件路径: ${File('shop.db').absolute.path}');
    print('  文件大小: ${(File('shop.db').lengthSync() / 1024 / 1024).toStringAsFixed(2)} MB');
    
    await db.close();
    print('\n✓ 测试完成！');
    
  } catch (e) {
    print('✗ 错误: $e');
  }
}
