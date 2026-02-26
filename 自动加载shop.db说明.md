# 自动加载 shop.db 功能说明

## 功能概述

应用现在会在启动时自动加载内置的 `shop.db` 数据库，无需手动选择文件。

## 工作原理

### 1. 资源打包

`shop.db` 文件被打包到应用的 assets 中：

```yaml
# pubspec.yaml
flutter:
  assets:
    - shop.db
```

### 2. 自动加载流程

应用启动时：

1. **检查本地文件**
   - 检查应用文档目录是否已有 `shop.db`
   - 路径：`/data/user/0/com.posapp.restaurant/files/databases/shop.db`

2. **首次运行**
   - 从 assets 复制 `shop.db` 到应用目录
   - 显示：`正在从 assets 复制 shop.db...`
   - 完成：`✓ shop.db 复制成功`

3. **后续运行**
   - 直接使用已复制的文件
   - 显示：`shop.db 已存在`

4. **打开数据库**
   - 自动打开数据库
   - 显示：`✓ shop.db 打开成功`
   - 加载所有表（120+ 个表）

### 3. 用户体验

启动应用后：
- 显示"正在加载数据库..."
- 自动加载完成
- 直接显示所有表，可以立即浏览

## 代码实现

### DatabaseHelper 新增方法

```dart
/// 从 assets 加载 shop.db 到应用目录
Future<String> _loadShopDatabase() async {
  // 获取应用文档目录
  final Directory appDocDir = await getApplicationDocumentsDirectory();
  final String dbPath = join(appDocDir.path, 'databases', 'shop.db');
  
  // 检查是否已存在
  if (await File(dbPath).exists()) {
    return dbPath;
  }
  
  // 从 assets 复制
  ByteData data = await rootBundle.load('shop.db');
  List<int> bytes = data.buffer.asUint8List();
  await File(dbPath).writeAsBytes(bytes);
  
  return dbPath;
}

/// 自动打开 shop.db
Future<Database?> openShopDatabase() async {
  String dbPath = await _loadShopDatabase();
  Database db = await openDatabase(dbPath, readOnly: true);
  return db;
}
```

### SQLiteBrowser 自动加载

```dart
@override
void initState() {
  super.initState();
  _loadShopDatabase();  // 启动时自动加载
}

Future<void> _loadShopDatabase() async {
  Database? db = await _dbHelper.openShopDatabase();
  // 显示表列表
}
```

## 打包说明

### Android APK

```bash
flutter build apk --release
```

打包后的 APK 包含：
- ✅ shop.db 文件（在 assets 中）
- ✅ 自动加载代码
- ✅ 所有必要的依赖

### 文件大小

- shop.db: ~2-5 MB
- APK 增加: ~2-5 MB（取决于数据库大小）

### 首次运行

用户首次安装并运行应用时：
1. 应用从 assets 复制 shop.db 到私有目录
2. 耗时：< 1 秒（取决于设备性能）
3. 后续运行直接使用已复制的文件

## 优势

### 用户体验
- ✅ 无需手动选择文件
- ✅ 启动即可使用
- ✅ 零配置

### 开发便利
- ✅ 数据库随应用分发
- ✅ 版本控制简单
- ✅ 更新方便

### 性能
- ✅ 首次复制后直接使用本地文件
- ✅ 读取速度快
- ✅ 无网络依赖

## 更新数据库

如果需要更新 shop.db：

1. **替换文件**
   - 用新的 shop.db 替换项目根目录的文件

2. **重新打包**
   ```bash
   flutter build apk --release
   ```

3. **用户更新**
   - 用户安装新版本
   - 应用检测到 assets 中的数据库更新
   - 自动替换本地文件（可选实现）

## 保留手动选择功能

应用仍然保留"选择文件"功能：
- 点击应用栏的"+"按钮
- 可以打开其他数据库文件
- 用于测试或查看其他数据库

## 控制台日志

启动时的日志输出：

```
正在从 assets 复制 shop.db...
✓ shop.db 复制成功: /data/user/0/com.posapp.restaurant/files/databases/shop.db
✓ shop.db 打开成功
✓ 自动加载 shop.db 成功，找到 120 个表
```

后续运行：

```
shop.db 已存在: /data/user/0/com.posapp.restaurant/files/databases/shop.db
✓ shop.db 打开成功
✓ 自动加载 shop.db 成功，找到 120 个表
```

## 故障排除

### 问题：加载失败

**可能原因：**
- shop.db 文件损坏
- assets 配置错误
- 权限问题

**解决方案：**
1. 检查 pubspec.yaml 中的 assets 配置
2. 运行 `flutter clean` 和 `flutter pub get`
3. 重新打包

### 问题：找不到文件

**错误信息：**
```
Unable to load asset: shop.db
```

**解决方案：**
1. 确认 shop.db 在项目根目录
2. 确认 pubspec.yaml 中有 `assets: - shop.db`
3. 运行 `flutter pub get`

## 总结

现在应用会：
- ✅ 自动加载内置的 shop.db
- ✅ 启动即可使用，无需配置
- ✅ 打包时自动包含数据库文件
- ✅ 首次运行自动复制到应用目录
- ✅ 后续运行直接使用本地文件

用户体验：打开应用 → 自动加载 → 立即可用！

