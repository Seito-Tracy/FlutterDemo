# 打开 shop.db 数据库

## 数据库信息

shop.db 是一个标准的未加密 SQLite 数据库，包含 **120+ 个表**，主要用于餐饮 POS 系统。

## 如何打开

### 方法 1：在应用中打开

1. 运行应用：`flutter run`
2. 点击"选择文件"按钮
3. 选择 `shop.db` 文件
4. 自动打开并显示所有表

### 方法 2：使用 SQLite 命令行

```bash
sqlite3 shop.db
```

然后可以执行 SQL 查询：
```sql
.tables                    -- 查看所有表
SELECT * FROM fb_item;     -- 查询菜品表
SELECT * FROM fb_keymap_hd; -- 查询键盘映射
```

### 方法 3：使用 DB Browser for SQLite

1. 下载 [DB Browser for SQLite](https://sqlitebrowser.org/)
2. 打开 shop.db 文件
3. 图形化浏览所有表和数据

## 主要数据表

### 菜品相关
- `fb_item` - 菜品主表
- `fb_item_price` - 菜品价格
- `fb_category` - 菜品分类
- `fb_item_group` - 菜品组

### 键盘映射（POS 界面）
- `fb_keymap_hd` - 键盘映射主表
- `fb_keymap_cat` - 分类键盘映射
- `fb_keymap_item` - 菜品键盘映射

### 口味相关
- `fb_catt_hd` - 口味主表
- `fb_catt_det` - 口味明细

### 订单相关
- `c_order` - 订单表
- `c_tran` - 交易表
- `c_pay` - 支付表

### 系统配置
- `cfg_module_setting` - 模块设置
- `mn_outlet` - 门店信息
- `mn_staff` - 员工信息

## 代码更新说明

已移除所有加密相关代码，现在应用只支持标准 SQLite 数据库：

- ✅ 简化的代码结构
- ✅ 更快的打开速度
- ✅ 更稳定的性能
- ✅ 无加密依赖

## 数据库统计

- 总表数：120+
- 文件大小：约 2-5 MB（取决于数据量）
- 格式：SQLite 3.x
- 加密：无

---

现在可以直接在应用中打开 shop.db 文件了！
