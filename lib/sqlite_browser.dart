import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'file_manager_service.dart';

class SQLiteBrowser extends StatefulWidget {
  const SQLiteBrowser({super.key});

  @override
  State<SQLiteBrowser> createState() => _SQLiteBrowserState();
}

class _SQLiteBrowserState extends State<SQLiteBrowser> {
  Database? _currentDatabase;
  String? _currentDatabasePath;
  List<String> _tables = [];
  String? _selectedTable;
  List<Map<String, dynamic>> _tableData = [];
  List<Map<String, dynamic>> _tableColumns = [];
  bool _isLoading = false;
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final FileManagerService _fileManagerService = FileManagerService();

  @override
  void initState() {
    super.initState();
    _loadShopDatabase();
  }

  Future<void> _loadShopDatabase() async {
    setState(() => _isLoading = true);
    
    try {
      // 自动打开 shop.db
      Database? db = await _dbHelper.openShopDatabase();
      
      if (db != null) {
        List<String> tables = await _dbHelper.getTableNames(db);
        
        _currentDatabase = db;
        _currentDatabasePath = _dbHelper.currentExternalDatabasePath;
        
        if (mounted) {
          setState(() {
            _tables = tables;
            _isLoading = false;
          });
          
          debugPrint('✓ 自动加载 shop.db 成功，找到 ${tables.length} 个表');
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          _showErrorDialog('加载失败', '无法加载 shop.db 数据库');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog('加载失败', e.toString());
      }
    }
  }

  Future<void> _pickAndCopyFile() async {
    // 功能已移除
  }

  Future<void> _openDatabase(String filePath) async {
    // 功能已移除
  }

  Future<void> _selectTable(String tableName) async {
    if (_currentDatabase == null) return;
    try {
      setState(() {
        _isLoading = true;
        _selectedTable = tableName;
      });
      List<Map<String, dynamic>> columns = await _dbHelper.getTableColumns(_currentDatabase!, tableName);
      List<Map<String, dynamic>> data = await _dbHelper.queryTable(_currentDatabase!, tableName);
      if (mounted) {
        setState(() {
          _tableColumns = columns;
          _tableData = data;
        });
      }
    } catch (e) {
      if (mounted) _showErrorDialog('查询表失败', e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('确定'))],
      ),
    );
  }

  void _showSuccessDialog(String title, String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('确定'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SQLite 数据库浏览器'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_currentDatabasePath != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    color: Colors.green[50],
                    child: Text('当前数据库: ${_currentDatabasePath!.split('/').last}', 
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ),
                Expanded(
                  child: _currentDatabasePath == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.storage, size: 100, color: Colors.grey[300]),
                              const SizedBox(height: 24),
                              const Text('正在加载数据库...', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              const CircularProgressIndicator(),
                            ],
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    color: Colors.grey[200],
                                    child: Text('数据表 (${_tables.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  Expanded(child: _buildTableList()),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    color: Colors.grey[200],
                                    child: Text(
                                      _selectedTable != null ? '表数据: $_selectedTable (${_tableData.length} 行)' : '表数据',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Expanded(child: _buildTableData()),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
      floatingActionButton: null,
    );
  }

  Widget _buildTableList() {
    if (_tables.isEmpty) {
      return const Center(child: Text('没有找到表'));
    }
    return ListView.builder(
      itemCount: _tables.length,
      itemBuilder: (context, index) {
        String tableName = _tables[index];
        bool isSelected = tableName == _selectedTable;
        return ListTile(
          title: Text(tableName),
          selected: isSelected,
          onTap: () => _selectTable(tableName),
          leading: const Icon(Icons.table_chart),
          trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
        );
      },
    );
  }

  Widget _buildTableData() {
    if (_selectedTable == null) {
      return const Center(child: Text('请选择一个表查看数据'));
    }
    if (_tableData.isEmpty) {
      return const Center(child: Text('表中没有数据'));
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columns: _tableColumns.map((col) => DataColumn(label: Text(col['name']))).toList(),
          rows: _tableData.map((row) {
            return DataRow(
              cells: _tableColumns.map((col) {
                dynamic value = row[col['name']];
                return DataCell(Text(value?.toString() ?? 'NULL'));
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
