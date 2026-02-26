# SQLite 使用说明

这个Flutter应用演示了如何在移动应用中使用SQLite数据库，包括本地数据库操作和通过内置文件浏览器读取外部SQLite文件的功能。

## 功能特性

### 1. 本地数据库管理
- 创建和初始化SQLite数据库
- 执行基本的CRUD操作（创建、读取、更新、删除）
- 用户管理界面演示

### 2. 内置文件浏览器SQLite文件浏览
- **内置文件浏览器** - 无需第三方插件，直接浏览设备文件系统
- **智能文件识别** - 自动识别并高亮显示SQLite文件（.db、.sqlite、.sqlite3）
- **快速导航** - 提供常用文件夹的快速访问按钮
- **文件夹浏览** - 支持文件夹导航，可以上下级目录切换
- 浏览数据库表结构和数据

## 主要组件

### DatabaseHelper (database_helper.dart)
数据库操作的核心类，提供以下功能：
- 数据库初始化和连接管理
- 表创建和数据操作
- 外部数据库文件打开
- SQL查询执行

### UserManagement (user_management.dart)
用户管理界面，演示基本的数据库操作：
- 添加新用户
- 编辑用户信息
- 删除用户
- 用户列表显示

### SQLiteBrowser (sqlite_browser.dart)
SQLite文件浏览器，提供以下功能：
- **内置文件浏览器** - 自主实现的文件系统浏览功能
- **智能文件类型识别** - SQLite文件会以绿色高亮显示
- **快速导航栏** - 下载、文档、根目录、Android数据等快速访问
- **文件夹导航** - 支持进入子文件夹和返回上级目录
- 数据库表列表显示和数据浏览

## 使用方法

### 1. 安装依赖
确保在 `pubspec.yaml` 中包含以下依赖：
```yaml
dependencies:
  sqflite: ^2.3.0
  path: ^1.8.3
```

### 2. 运行应用
```bash
flutter pub get
flutter run
```

### 3. 使用本地数据库
1. 点击"用户管理"按钮
2. 使用右下角的"+"按钮添加用户
3. 点击用户卡片右侧的菜单进行编辑或删除

### 4. 使用内置文件浏览器浏览SQLite文件
1. 点击"SQLite文件浏览器"按钮
2. 点击"浏览文件"按钮打开文件浏览器
3. 使用快速导航按钮快速跳转到常用文件夹：
   - **下载**：/storage/emulated/0/Download
   - **文档**：/storage/emulated/0/Documents  
   - **根目录**：/storage/emulated/0
   - **Android**：/storage/emulated/0/Android/data
4. 点击文件夹进入子目录，点击上箭头返回上级目录
5. SQLite文件会以绿色图标和文字显示，点击即可打开
6. 在左侧表列表中选择要查看的表
7. 右侧将显示表的数据内容

## 新功能亮点

### 🗂️ 内置文件浏览器
- **无依赖设计**：不依赖第三方文件选择器插件，避免兼容性问题
- **智能识别**：SQLite文件自动以绿色高亮显示，易于识别
- **快速导航**：提供常用文件夹的一键访问
- **路径显示**：实时显示当前浏览路径

### 🎨 优化的用户界面
- **全屏对话框**：文件浏览器使用大尺寸对话框，便于操作
- **图标区分**：文件夹、SQLite文件、普通文件使用不同图标和颜色
- **状态指示**：清晰显示当前打开的数据库文件信息
- **加载状态**：文件夹切换时显示加载指示器

### 🔧 增强的功能
- **文件夹导航**：支持进入子文件夹和返回上级目录
- **文件类型过滤**：SQLite文件会特别标注和高亮
- **错误处理**：完善的错误提示和异常处理
- **权限友好**：使用标准文件系统API，无需特殊权限

## 权限配置

### Android权限
应用已配置以下Android权限：
- `READ_EXTERNAL_STORAGE`: 读取外部存储
- `WRITE_EXTERNAL_STORAGE`: 写入外部存储
- `MANAGE_EXTERNAL_STORAGE`: 管理外部存储（Android 11+）

## 代码示例

### 基本数据库操作
```dart
// 获取数据库实例
DatabaseHelper dbHelper = DatabaseHelper();

// 插入数据
await dbHelper.insertUser('张三', 'zhangsan@example.com', 25);

// 查询数据
List<Map<String, dynamic>> users = await dbHelper.getAllUsers();

// 更新数据
await dbHelper.updateUser(1, '李四', 'lisi@example.com', 30);

// 删除数据
await dbHelper.deleteUser(1);
```

### 使用内置文件浏览器
```dart
// 浏览文件夹
Future<void> _browseDirectory(String path) async {
  Directory directory = Directory(path);
  if (await directory.exists()) {
    List<FileSystemEntity> entities = await directory.list().toList();
    // 处理文件列表...
  }
}

// 检查SQLite文件
bool _isSQLiteFile(String fileName) {
  String lowerName = fileName.toLowerCase();
  return lowerName.endsWith('.db') || 
         lowerName.endsWith('.sqlite') || 
         lowerName.endsWith('.sqlite3');
}
```

## 注意事项

1. **无插件依赖**：使用原生Dart文件系统API，避免第三方插件兼容性问题
2. **文件格式支持**：支持 .db、.sqlite、.sqlite3、.db3 格式，以及包含"database"的文件
3. **性能考虑**：大型数据库文件可能需要较长的加载时间
4. **权限处理**：在Android设备上可能需要手动授予存储权限
5. **路径访问**：某些系统路径可能无法访问，会显示相应错误提示

## 扩展功能

你可以基于这个基础框架扩展以下功能：
- 文件搜索功能
- 收藏夹/书签功能
- SQL查询编辑器
- 数据导出功能
- 数据库备份和恢复
- 批量文件处理

## 技术栈

- **Flutter**: 跨平台移动应用框架
- **sqflite**: Flutter SQLite插件
- **path**: 路径处理工具
- **dart:io**: Dart原生文件系统API

## 应用截图功能说明

### 主界面
- 显示应用功能介绍
- 提供导航到用户管理和SQLite浏览器的按钮

### 用户管理界面
- 显示用户列表
- 支持添加、编辑、删除用户操作
- 演示基本的CRUD操作

### SQLite浏览器界面
- **欢迎界面**: 引导用户选择数据库文件
- **内置文件浏览器**: 全屏对话框式的文件浏览体验
- **快速导航**: 常用文件夹的快速访问按钮
- **智能识别**: SQLite文件绿色高亮显示
- **双面板设计**: 左侧显示数据库表列表，右侧显示选中表的数据内容