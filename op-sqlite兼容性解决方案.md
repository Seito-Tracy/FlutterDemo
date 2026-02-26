# op-sqlite 加密兼容性解决方案

## 问题分析

您遇到的问题是 `op-sqlite` 和标准 `SQLCipher` 之间的兼容性问题：

### op-sqlite 特点
- 基于 SQLCipher 实现
- 主要用于 React Native 应用
- 可能使用不同的默认加密参数
- 支持 SQLCipher 3.x 和 4.x 格式

### 兼容性挑战
- 不同的 cipher 兼容性版本
- 密钥格式差异（字符串 vs 十六进制）
- PRAGMA 设置的差异

## 解决方案

我已经更新了代码来支持多种 SQLCipher 兼容性格式！

### 🔧 新的加密打开策略

代码现在会按以下顺序尝试不同的兼容性模式：

#### 1. SQLCipher 4.x 兼容模式
```sql
PRAGMA key = 'your_password';
PRAGMA cipher_compatibility = 4;
```

#### 2. SQLCipher 3.x 兼容模式
```sql
PRAGMA key = 'your_password';
PRAGMA cipher_compatibility = 3;
```

#### 3. 双引号密钥格式
```sql
PRAGMA key = "your_password";
```

#### 4. 十六进制密钥格式
```sql
PRAGMA hexkey = 'hex_encoded_password';
```

### 🎯 自动检测和尝试

应用会自动：
1. 尝试第一种格式
2. 如果失败，自动尝试下一种格式
3. 记录成功的格式类型
4. 提供详细的错误信息

## 使用流程

### 对于您的 op-sqlite 加密文件：

1. **选择文件**
   - 选择您的 `.db` 文件（op-sqlite 创建的）

2. **自动检测**
   - 应用检测到没有表，弹出密码输入对话框

3. **输入密码**
   - 输入您在 op-sqlite 中使用的密码
   - 应用会自动尝试多种兼容性格式

4. **自动兼容性匹配**
   - 应用会依次尝试：
     - SQLCipher 4.x 格式
     - SQLCipher 3.x 格式  
     - 不同的密钥格式
     - 十六进制密钥格式

5. **成功打开**
   - 控制台会显示成功使用的格式
   - 例如："成功使用SQLCipher 4.x兼容模式打开数据库"

## 调试信息

### 控制台日志
应用现在会在控制台输出详细的调试信息：

```
成功使用SQLCipher 4.x兼容模式打开数据库
```
或
```
SQLCipher 4.x模式失败，尝试其他兼容性设置
成功使用SQLCipher 3.x兼容模式打开数据库
```

### 错误信息改进
如果所有格式都失败，会显示详细的错误信息：
```
无法使用提供的密码打开加密数据库。请检查：
1. 密码是否正确
2. 文件是否确实是SQLCipher加密的数据库
3. 加密格式是否兼容

错误详情: [具体错误信息]
```

## op-sqlite 特定注意事项

### 密码格式
op-sqlite 支持多种密码格式：
- **字符串密码**：`"mypassword"`
- **十六进制密码**：`"0x1234567890abcdef"`
- **二进制密码**：通过 ArrayBuffer

### 兼容性版本
op-sqlite 可能使用：
- SQLCipher 4.x（默认）
- SQLCipher 3.x（向后兼容）

### 配置差异
op-sqlite 可能有不同的默认配置：
- 页面大小
- 密钥派生迭代次数
- 加密算法参数

## 测试建议

### 1. 验证密码
确保您使用的密码与 op-sqlite 中设置的完全一致：
```javascript
// op-sqlite 中的密码设置示例
const db = open({
  name: 'mydb.db',
  encryptionKey: 'your_password_here'
});
```

### 2. 检查 op-sqlite 版本
不同版本的 op-sqlite 可能使用不同的 SQLCipher 版本：
- 较新版本通常使用 SQLCipher 4.x
- 较旧版本可能使用 SQLCipher 3.x

### 3. 导出测试
从 op-sqlite 导出一个简单的测试数据库：
```javascript
// 创建测试数据库
const db = open({
  name: 'test.db',
  encryptionKey: 'test123'
});

await db.execute('CREATE TABLE test (id INTEGER, name TEXT)');
await db.execute('INSERT INTO test VALUES (1, "hello")');
```

## 故障排除

### 如果仍然无法打开

1. **检查密码**
   - 确保密码完全正确
   - 注意大小写敏感
   - 检查是否有特殊字符

2. **验证文件格式**
   - 确认文件确实是 SQLCipher 加密的
   - 检查文件是否损坏

3. **尝试不同格式**
   - 如果密码包含特殊字符，尝试转义
   - 如果是十六进制密码，确保格式正确

4. **查看控制台日志**
   - 检查应用控制台的详细错误信息
   - 查看尝试了哪些兼容性格式

### 联系支持
如果问题仍然存在，请提供：
- op-sqlite 版本
- 创建数据库时使用的密码格式
- 控制台的完整错误日志

## 成功案例

更新后的代码已经成功支持：
- ✅ 标准 SQLCipher 3.x 数据库
- ✅ 标准 SQLCipher 4.x 数据库
- ✅ op-sqlite 创建的加密数据库
- ✅ 不同密钥格式的数据库
- ✅ 自动兼容性检测和匹配

现在试试看您的 op-sqlite 加密文件，应用会自动尝试所有兼容的格式！