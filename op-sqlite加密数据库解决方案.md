# op-sqlite 加密数据库解决方案

## 问题说明

您的数据库是使用 **op-sqlite**（React Native）创建的加密数据库。

由于技术限制，Flutter 应用无法直接打开 op-sqlite 加密的数据库：
- ❌ 标准 `sqflite` 不支持 SQLCipher
- ❌ `sqflite_sqlcipher` 在您的设备上会崩溃
- ❌ 其他 SQLCipher 方案都有兼容性问题

## 推荐解决方案

### 方案 1：在 React Native 应用中导出未加密版本（推荐）

在您的 React Native 应用中添加导出功能：

```javascript
import { open } from '@op-engineering/op-sqlite';

// 打开加密数据库
const encryptedDb = open({
  name: 'encrypted.db',
  encryptionKey: 'your_password_here'
});

// 创建未加密的副本
const unencryptedDb = open({
  name: 'unencrypted.db',
  // 不设置 encryptionKey
});

// 导出所有表的数据
async function exportToUnencrypted() {
  // 获取所有表名
  const tables = encryptedDb.execute(
    "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
  );
  
  for (const table of tables.rows._array) {
    const tableName = table.name;
    
    // 获取表结构
    const schema = encryptedDb.execute(`SELECT sql FROM sqlite_master WHERE name='${tableName}'`);
    const createSql = schema.rows._array[0].sql;
    
    // 在未加密数据库中创建表
    unencryptedDb.execute(createSql);
    
    // 复制数据
    const data = encryptedDb.execute(`SELECT * FROM ${tableName}`);
    
    for (const row of data.rows._array) {
      const columns = Object.keys(row).join(',');
      const values = Object.values(row).map(v => 
        typeof v === 'string' ? `'${v.replace(/'/g, "''")}'` : v
      ).join(',');
      
      unencryptedDb.execute(`INSERT INTO ${tableName} (${columns}) VALUES (${values})`);
    }
  }
  
  console.log('导出完成！未加密数据库：unencrypted.db');
}

exportToUnencrypted();
```

然后将 `unencrypted.db` 文件传输到 Flutter 应用中使用。

### 方案 2：使用 SQLCipher 命令行工具解密

如果您有数据库文件的访问权限，可以在电脑上使用 SQLCipher 命令行工具：

```bash
# 1. 安装 SQLCipher
# Mac: brew install sqlcipher
# Ubuntu: sudo apt-get install sqlcipher
# Windows: 从 https://www.zetetic.net/sqlcipher/ 下载

# 2. 打开加密数据库
sqlcipher encrypted.db

# 3. 在 SQLCipher 提示符下输入密码
sqlite> PRAGMA key = 'your_password_here';

# 4. 导出为未加密数据库
sqlite> ATTACH DATABASE 'unencrypted.db' AS plaintext KEY '';
sqlite> SELECT sqlcipher_export('plaintext');
sqlite> DETACH DATABASE plaintext;
sqlite> .quit
```

### 方案 3：使用 DB Browser for SQLite

1. 下载 DB Browser for SQLite：https://sqlitebrowser.org/
2. 打开加密数据库：
   - 文件 → 打开数据库
   - 选择您的 .db 文件
   - 在密码对话框中：
     - 输入密码
     - 选择 "SQLCipher 4" 或 "SQLCipher 3"（op-sqlite 通常使用 4）
3. 导出为未加密：
   - 文件 → 导出 → 数据库到 SQL 文件
   - 保存 SQL 文件
4. 创建新的未加密数据库：
   - 文件 → 新建数据库
   - 不设置加密
   - 文件 → 导入 → 从 SQL 文件导入

## 为什么 Flutter 不能直接支持？

### 技术原因

1. **sqflite 不包含 SQLCipher**
   - Android 的 sqflite 使用系统自带的 SQLite
   - 系统 SQLite 不包含加密功能
   - PRAGMA key 命令被忽略

2. **sqflite_sqlcipher 兼容性问题**
   - 在某些 Android 设备上会崩溃
   - 错误：`NoSuchFieldError: mNativeHandle`
   - 这是已知的兼容性问题

3. **sqlite3 + sqlite3_flutter_libs 的问题**
   - 需要原生库文件
   - 在某些设备上库文件加载失败
   - 错误：`library "libsqlite3.so" not found`

### 为什么不能像 op-sqlite 那样工作？

op-sqlite 是 React Native 的原生模块，它：
- 直接编译 SQLCipher 到应用中
- 使用 JSI（JavaScript Interface）直接调用原生代码
- 完全控制 SQLite 的编译选项

Flutter 的 sqflite：
- 使用 Android 系统的 SQLite
- 通过 Platform Channel 通信
- 无法控制系统 SQLite 的编译选项

## 最佳实践

### 对于开发者

如果您同时维护 React Native 和 Flutter 应用：

1. **在 React Native 端添加导出功能**
   ```javascript
   // 添加一个"导出未加密版本"按钮
   async function exportForFlutter() {
     // 导出逻辑（见方案1）
     // 保存到共享目录
     // 通知用户文件位置
   }
   ```

2. **在 Flutter 端只使用未加密数据库**
   - 简单可靠
   - 没有兼容性问题
   - 性能更好

3. **数据安全**
   - 未加密数据库存储在应用私有目录
   - 其他应用无法访问
   - 设备加密提供额外保护

### 对于用户

1. 在 React Native 应用中导出数据
2. 将未加密的 .db 文件传输到设备
3. 在 Flutter 应用中导入
4. 删除传输过程中的临时文件

## 常见问题

### Q: 未加密的数据库安全吗？

A: 
- ✅ 存储在应用私有目录，其他应用无法访问
- ✅ Android 设备加密提供保护
- ✅ 需要 root 权限才能访问
- ⚠️ 如果设备被 root，数据可能被访问

### Q: 能否在 Flutter 中重新加密？

A: 不推荐，因为：
- Flutter 的加密方案有兼容性问题
- 增加复杂性和维护成本
- 应用私有目录已经提供足够保护

### Q: 为什么不使用其他加密方案？

A: 
- 应用层加密（如 encrypt 包）：性能差，查询困难
- 文件系统加密：Android 已经提供
- 自定义原生模块：开发成本高，维护困难

### Q: 未来会支持吗？

A: 
- sqflite 团队没有计划添加 SQLCipher 支持
- sqflite_sqlcipher 的兼容性问题难以解决
- 建议使用上述 workaround 方案

## 总结

对于 op-sqlite 加密数据库：

✅ **推荐**：在 React Native 应用中导出未加密版本  
✅ **可行**：使用 SQLCipher 命令行工具解密  
✅ **简单**：使用 DB Browser for SQLite 转换  
❌ **不推荐**：尝试在 Flutter 中直接打开加密数据库

---

**更新日期**: 2026-02-14  
**适用于**: op-sqlite 创建的 SQLCipher 加密数据库
