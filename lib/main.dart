import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sqlite_browser.dart';
import 'pos_ordering_page.dart';
import 'database_helper.dart';

void main() {
  // 捕获所有未处理的错误
  runZonedGuarded(() {
    // 捕获Flutter框架错误
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('=== Flutter错误 ===');
      debugPrint('异常: ${details.exception}');
      debugPrint('堆栈: ${details.stack}');
      debugPrint('==================');
    };
    
    // 确保Flutter绑定初始化
    WidgetsFlutterBinding.ensureInitialized();
    
    // 设置系统UI样式
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
      ),
    );
    
    runApp(const MyApp());
  }, (error, stack) {
    // 捕获Dart异步错误
    debugPrint('=== Dart异步错误 ===');
    debugPrint('错误: $error');
    debugPrint('堆栈: $stack');
    debugPrint('====================');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POS点餐系统',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
      home: const MyHomePage(title: 'POS点餐系统'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isDatabaseLoading = true;
  bool _isDatabaseLoaded = false;
  
  @override
  void initState() {
    super.initState();
    _initializeDatabase();
  }
  
  Future<void> _initializeDatabase() async {
    try {
      debugPrint('正在自动打开 shop.db...');
      await _dbHelper.openShopDatabase();
      if (mounted) {
        setState(() {
          _isDatabaseLoading = false;
          _isDatabaseLoaded = true;
        });
      }
      debugPrint('✓ shop.db 自动打开成功');
    } catch (e) {
      debugPrint('自动打开 shop.db 失败: $e');
      if (mounted) {
        setState(() {
          _isDatabaseLoading = false;
          _isDatabaseLoaded = false;
        });
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '欢迎使用 POS点餐系统',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            
            // 数据库加载状态提示
            if (_isDatabaseLoading)
              const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    '正在加载数据库...',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              )
            else if (_isDatabaseLoaded)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.green[600], size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '数据库已就绪',
                    style: TextStyle(fontSize: 14, color: Colors.green[700]),
                  ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning, color: Colors.orange[600], size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '数据库加载失败',
                    style: TextStyle(fontSize: 14, color: Colors.orange[700]),
                  ),
                ],
              ),
            
            const SizedBox(height: 32),
            const Text(
              '这个应用演示了如何在Flutter中使用SQLite数据库，包括：',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              '• 从系统文件管理器选择SQLite文件\n'
              '• 浏览数据库表结构和数据\n'
              '• 支持加密SQLite数据库(SQLCipher)\n'
              '• 持久化数据库连接\n',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 48),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  try {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SQLiteBrowser(),
                      ),
                    );
                  } catch (e, stack) {
                    debugPrint('导航到SQLiteBrowser失败: $e');
                    debugPrint('堆栈: $stack');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('打开失败: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.folder_open),
                label: const Text('SQLite 文件浏览器'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isDatabaseLoading ? null : () {
                  try {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const POSOrderingPage(),
                      ),
                    );
                  } catch (e, stack) {
                    debugPrint('导航到POSOrderingPage失败: $e');
                    debugPrint('堆栈: $stack');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('打开失败: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.restaurant_menu),
                label: const Text('POS点菜系统'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  textStyle: const TextStyle(fontSize: 16),
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}