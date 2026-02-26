import 'package:flutter/material.dart';
import 'dart:async';
import 'database_helper.dart';
import 'package:sqflite/sqflite.dart';

class POSOrderingPage extends StatefulWidget {
  const POSOrderingPage({super.key});

  @override
  State<POSOrderingPage> createState() => _POSOrderingPageState();
}

class _POSOrderingPageState extends State<POSOrderingPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // 数据库相关
  Database? _currentDatabase;
  List<Map<String, dynamic>> _keymapList = []; // 餐牌列表
  String? _selectedKeymapCode; // 选中的餐牌code
  List<Map<String, dynamic>> categories = []; // 类别列表（包含code和desc1）
  Map<String, List<Map<String, dynamic>>> allMenuItems = {}; // 所有类别的菜品，key为keycat_code
  List<Map<String, dynamic>> menuItems = []; // 当前显示的菜品列表
  bool _isLoadingData = false; // 是否正在加载数据
  
  // 模拟数据
  List<Map<String, dynamic>> selectedItems = [];

  int selectedCategoryIndex = 0;
  int categoryPageIndex = 0; // 分类页面索引
  int menuPageIndex = 0; // 菜品页面索引
  static const int categoriesPerPage = 12; // 每页分类数量 (2行×6列)
  static const int menuItemsPerPage = 20; // 每页菜品数量 (4行×5列)

  // 缓存计算结果（改为可变变量，因为切换餐牌时需要重新计算）
  int totalCategoryPages = 0;
  int totalMenuPages = 0;
  
  // 已选菜品列表的滚动控制器
  final ScrollController _selectedItemsScrollController = ScrollController();
  
  // PageView控制器（延迟初始化）
  PageController? _categoryPageController;
  PageController? _menuPageController;
  
  // 高亮效果相关
  String? _highlightedMenuItemId; // 当前高亮的菜品唯一ID（改为使用ID）
  Timer? _highlightTimer; // 高亮计时器
  String? _highlightedSelectedItem; // 当前高亮的已选菜品名称
  Timer? _selectedHighlightTimer; // 已选菜品高亮计时器
  
  // 副组别导航相关
  String? _currentParentCode; // 当前所在的副组别code，null表示在第一层
  String? _currentParentName; // 当前副组别的名称，用于显示面包屑
  List<Map<String, dynamic>> _navigationStack = []; // 导航栈，用于返回上一层
  
  // 口味选择相关
  bool _isFlavorMode = false; // 是否在口味选择模式
  Map<String, dynamic>? _currentFlavorItem; // 当前选择口味的菜品
  List<Map<String, dynamic>> _flavorGroups = []; // 口味组别列表
  Map<String, List<Map<String, dynamic>>> _allFlavorDetails = {}; // 所有组别的口味内容，key为组别code
  Map<String, List<Map<String, dynamic>>> _selectedFlavors = {}; // 已选口味，key为组别code
  int? _selectedItemIndex; // 当前选中的菜品索引（用于口味选择）
  List<Map<String, dynamic>> _originalCategories = []; // 保存原始类别数据
  List<Map<String, dynamic>> _originalMenuItems = []; // 保存原始菜品数据
  int _originalCategoryIndex = 0; // 保存原始选中的类别索引
  
  @override
  void initState() {
    super.initState();
    _categoryPageController = PageController();
    _menuPageController = PageController();
    // 延迟初始化，确保widget已经构建完成
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }
  
  // 初始化数据
  Future<void> _initializeData() async {
    try {
      // 获取当前打开的数据库
      _currentDatabase = _dbHelper.currentExternalDatabase;
      
      if (_currentDatabase == null) {
        // 如果没有打开的数据库，显示提示
        if (mounted) {
          _showNoDatabaseDialog();
        }
        return;
      }
    } catch (e) {
      debugPrint('初始化数据失败: $e');
      if (mounted) {
        _showErrorDialog('初始化失败', '无法初始化数据：\n${e.toString()}');
      }
    }
    
    try {
      // 加载餐牌列表
      await _loadKeymapList();
      
      // 显示餐牌选择对话框
      if (_keymapList.isNotEmpty) {
        _showKeymapSelectionDialog();
      } else {
        _showErrorDialog('没有餐牌数据', '数据库中没有找到餐牌数据（fb_keymap_hd表为空）');
      }
      
    } catch (e) {
      debugPrint('初始化数据失败: $e');
      _showErrorDialog('加载数据失败', '无法从数据库加载数据：\n${e.toString()}');
    }
  }
  
  // 加载餐牌列表
  Future<void> _loadKeymapList() async {
    if (_currentDatabase == null) return;
    
    try {
      List<Map<String, dynamic>> results = await _currentDatabase!.rawQuery(
        'SELECT code, desc1 FROM fb_keymap_hd ORDER BY code'
      );
      
      setState(() {
        _keymapList = results;
      });
      
      debugPrint('加载了 ${_keymapList.length} 个餐牌');
    } catch (e) {
      debugPrint('加载餐牌列表失败: $e');
      rethrow;
    }
  }
  
  // 加载类别列表
  Future<void> _loadCategories(String keymapCode) async {
    if (_currentDatabase == null) return;
    
    try {
      debugPrint('开始加载类别，餐牌代码: $keymapCode');
      
      List<Map<String, dynamic>> results = await _currentDatabase!.rawQuery(
        'SELECT keycat_code, desc1 FROM fb_keymap_cat WHERE keymap_code = ? ORDER BY seq',
        [keymapCode]
      );
      
      debugPrint('查询结果: $results');
      
      setState(() {
        categories = results; // 保存完整的类别信息（包含code和desc1）
        selectedCategoryIndex = 0; // 重置选中的类别
        categoryPageIndex = 0; // 重置分类页面索引
        menuPageIndex = 0; // 重置菜品页面索引
        allMenuItems = {}; // 清空所有菜品数据
        menuItems = []; // 清空当前显示的菜品
        selectedItems = []; // 清空已选菜品列表
        
        // 预计算总页数
        totalCategoryPages = (categories.length / categoriesPerPage).ceil();
        totalMenuPages = 0; // 先设为0，加载菜品后再更新
      });
      
      debugPrint('加载了 ${categories.length} 个类别，总页数: $totalCategoryPages');
      
      // 一次性加载所有类别的菜品
      await _loadAllMenuItems(keymapCode);
      
      // 显示第一个类别的菜品
      if (categories.isNotEmpty) {
        _switchToCategory(0);
      }
    } catch (e) {
      debugPrint('加载类别失败: $e');
      rethrow;
    }
  }
  
  // 一次性加载所有类别的菜品
  Future<void> _loadAllMenuItems(String keymapCode) async {
    if (_currentDatabase == null) {
      debugPrint('错误：数据库连接为空');
      return;
    }
    
    try {
      debugPrint('========== 开始加载所有类别的菜品 ==========');
      debugPrint('餐牌代码: $keymapCode');
      debugPrint('类别数量: ${categories.length}');
      
      Map<String, List<Map<String, dynamic>>> tempAllMenuItems = {};
      
      // 遍历所有类别
      for (int i = 0; i < categories.length; i++) {
        var category = categories[i];
        String keycatCode = category['keycat_code'] ?? '';
        
        if (keycatCode.isEmpty) {
          debugPrint('警告：类别 $i 的 keycat_code 为空，跳过');
          tempAllMenuItems[keycatCode] = [];
          continue;
        }
        
        debugPrint('[$i/${categories.length}] 正在加载类别: $keycatCode');
        
        try {
          // 查询fb_keymap_item表（只查询第一层，parent_code为空、null或纯空格）
          List<Map<String, dynamic>> items = await _currentDatabase!.rawQuery(
            '''SELECT key_type, item_code, group_desc1, seq, key_code, parent_code
               FROM fb_keymap_item 
               WHERE keymap_code = ? AND keycat_code = ? 
               AND (parent_code IS NULL OR parent_code = '' OR TRIM(parent_code) = '')
               ORDER BY seq''',
            [keymapCode, keycatCode]
          );
          
          debugPrint('  查询到 ${items.length} 个按键项');
          
          List<Map<String, dynamic>> categoryMenuItems = [];
          
          for (int j = 0; j < items.length; j++) {
            var item = items[j];
            String keyType = item['key_type'] ?? '';
            
            if (keyType == 'I') {
              // 食品按键
              String itemCode = item['item_code'] ?? '';
              
              if (itemCode.isEmpty) {
                debugPrint('  警告：按键项 $j 的 item_code 为空');
                continue;
              }
              
              try {
                // 查询食品基本信息
                List<Map<String, dynamic>> foodInfo = await _currentDatabase!.rawQuery(
                  'SELECT code, desc1 FROM fb_item WHERE code = ?',
                  [itemCode]
                );
                
                if (foodInfo.isNotEmpty) {
                  String foodName = foodInfo[0]['desc1'] ?? '未命名';
                  String foodCode = foodInfo[0]['code'] ?? itemCode;
                  
                  // 查询价格信息
                  double price = 0.0;
                  try {
                    List<Map<String, dynamic>> priceInfo = await _currentDatabase!.rawQuery(
                      "SELECT price FROM fb_item_price WHERE item = ? AND type = '01'",
                      [itemCode]
                    );
                    
                    if (priceInfo.isNotEmpty && priceInfo[0]['price'] != null) {
                      price = (priceInfo[0]['price'] as num).toDouble();
                      debugPrint('  食品 $itemCode 价格: $price');
                    } else {
                      debugPrint('  警告：食品 $itemCode 没有找到type=01的价格');
                    }
                  } catch (e) {
                    debugPrint('  警告：查询食品 $itemCode 价格失败: $e');
                  }
                  
                  categoryMenuItems.add({
                    'type': 'food',
                    'name': foodName,
                    'code': foodCode,
                    'price': price,
                    'image': '🍽️',
                    'uniqueId': '${keycatCode}_${item['seq']}', // 添加唯一标识
                  });
                } else {
                  debugPrint('  警告：找不到食品代码 $itemCode');
                  categoryMenuItems.add({
                    'type': 'food',
                    'name': '未知($itemCode)',
                    'code': itemCode,
                    'price': 0.0,
                    'image': '❓',
                    'uniqueId': '${keycatCode}_${item['seq']}', // 添加唯一标识
                  });
                }
              } catch (e) {
                debugPrint('  错误：查询食品 $itemCode 失败: $e');
                categoryMenuItems.add({
                  'type': 'food',
                  'name': '错误($itemCode)',
                  'code': itemCode,
                  'price': 0.0,
                  'image': '⚠️',
                  'uniqueId': '${keycatCode}_${item['seq']}', // 添加唯一标识
                });
              }
            } else if (keyType == 'E') {
              // 空白键
              categoryMenuItems.add({
                'type': 'empty',
                'name': '',
                'code': '',
                'price': 0.0,
                'image': '',
                'uniqueId': '${keycatCode}_${item['seq']}_empty', // 添加唯一标识
              });
            } else if (keyType == 'G') {
              // 副组别
              categoryMenuItems.add({
                'type': 'group',
                'name': item['group_desc1'] ?? '未命名组',
                'code': '',
                'price': 0.0,
                'image': '📁',
                'uniqueId': '${keycatCode}_${item['seq']}_group',
                'keyCode': item['key_code'], // 保存key_code用于进入副组别
                'keymapCode': keymapCode, // 保存keymapCode
                'keycatCode': keycatCode, // 保存keycatCode
              });
            } else {
              debugPrint('  警告：未知的按键类型: $keyType');
            }
          }
          
          tempAllMenuItems[keycatCode] = categoryMenuItems;
          debugPrint('  完成，加载了 ${categoryMenuItems.length} 个菜品项');
        } catch (e) {
          debugPrint('  错误：加载类别 $keycatCode 失败: $e');
          tempAllMenuItems[keycatCode] = [];
        }
      }
      
      debugPrint('========== 所有类别加载完成 ==========');
      debugPrint('成功加载 ${tempAllMenuItems.length} 个类别');
      
      setState(() {
        allMenuItems = tempAllMenuItems;
      });
    } catch (e) {
      debugPrint('========== 加载失败 ==========');
      debugPrint('错误: $e');
      debugPrint('堆栈: ${StackTrace.current}');
      setState(() {
        allMenuItems = {};
      });
      rethrow;
    }
  }
  
  // 切换到指定类别（从缓存中获取菜品）
  void _switchToCategory(int categoryIndex) {
    if (categoryIndex < 0 || categoryIndex >= categories.length) return;
    
    String keycatCode = categories[categoryIndex]['keycat_code'];
    List<Map<String, dynamic>> categoryMenuItems = allMenuItems[keycatCode] ?? [];
    
    setState(() {
      menuItems = categoryMenuItems;
      menuPageIndex = 0; // 重置菜品页面索引
      _currentParentCode = null; // 重置为第一层
      _currentParentName = null;
      _navigationStack = []; // 清空导航栈
      
      // 重新计算菜品总页数
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('切换到类别 $categoryIndex，显示 ${menuItems.length} 个菜品项');
  }
  
  // 进入副组别
  Future<void> _enterSubGroup(Map<String, dynamic> groupItem) async {
    if (_currentDatabase == null) return;
    
    final keyCode = groupItem['keyCode'] as String?;
    final groupName = groupItem['name'] as String;
    final keymapCode = groupItem['keymapCode'] as String;
    final keycatCode = groupItem['keycatCode'] as String;
    
    if (keyCode == null || keyCode.isEmpty) {
      debugPrint('警告：副组别没有key_code');
      return;
    }
    
    try {
      debugPrint('进入副组别: $groupName (key_code: $keyCode)');
      
      // 查询该副组别下的子项目
      List<Map<String, dynamic>> items = await _currentDatabase!.rawQuery(
        '''SELECT key_type, item_code, group_desc1, seq, key_code, parent_code
           FROM fb_keymap_item 
           WHERE keymap_code = ? AND keycat_code = ? AND parent_code = ?
           ORDER BY seq''',
        [keymapCode, keycatCode, keyCode]
      );
      
      debugPrint('查询到 ${items.length} 个子项目');
      
      // 保存当前状态到导航栈
      _navigationStack.add({
        'menuItems': List<Map<String, dynamic>>.from(menuItems),
        'parentCode': _currentParentCode,
        'parentName': _currentParentName,
      });
      
      // 构建子项目列表
      List<Map<String, dynamic>> subMenuItems = [];
      
      for (var item in items) {
        String keyType = item['key_type'] ?? '';
        
        if (keyType == 'I') {
          // 食品按键
          String itemCode = item['item_code'] ?? '';
          
          if (itemCode.isNotEmpty) {
            try {
              // 查询食品基本信息
              List<Map<String, dynamic>> foodInfo = await _currentDatabase!.rawQuery(
                'SELECT code, desc1 FROM fb_item WHERE code = ?',
                [itemCode]
              );
              
              if (foodInfo.isNotEmpty) {
                String foodName = foodInfo[0]['desc1'] ?? '未命名';
                String foodCode = foodInfo[0]['code'] ?? itemCode;
                
                // 查询价格信息
                double price = 0.0;
                try {
                  List<Map<String, dynamic>> priceInfo = await _currentDatabase!.rawQuery(
                    "SELECT price FROM fb_item_price WHERE item = ? AND type = '01'",
                    [itemCode]
                  );
                  
                  if (priceInfo.isNotEmpty && priceInfo[0]['price'] != null) {
                    price = (priceInfo[0]['price'] as num).toDouble();
                  }
                } catch (e) {
                  debugPrint('  警告：查询食品 $itemCode 价格失败: $e');
                }
                
                subMenuItems.add({
                  'type': 'food',
                  'name': foodName,
                  'code': foodCode,
                  'price': price,
                  'image': '🍽️',
                  'uniqueId': '${keycatCode}_${keyCode}_${item['seq']}',
                });
              }
            } catch (e) {
              debugPrint('  错误：查询食品 $itemCode 失败: $e');
            }
          }
        } else if (keyType == 'E') {
          // 空白键
          subMenuItems.add({
            'type': 'empty',
            'name': '',
            'code': '',
            'price': 0.0,
            'image': '',
            'uniqueId': '${keycatCode}_${keyCode}_${item['seq']}_empty',
          });
        } else if (keyType == 'G') {
          // 嵌套副组别（如果有的话）
          subMenuItems.add({
            'type': 'group',
            'name': item['group_desc1'] ?? '未命名组',
            'code': '',
            'price': 0.0,
            'image': '📁',
            'uniqueId': '${keycatCode}_${keyCode}_${item['seq']}_group',
            'keyCode': item['key_code'],
            'keymapCode': keymapCode,
            'keycatCode': keycatCode,
          });
        }
      }
      
      setState(() {
        menuItems = subMenuItems;
        _currentParentCode = keyCode;
        _currentParentName = groupName;
        menuPageIndex = 0;
        totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
      });
      
      debugPrint('已进入副组别，显示 ${subMenuItems.length} 个项目');
    } catch (e) {
      debugPrint('进入副组别失败: $e');
    }
  }
  
  // 返回上一层
  void _goBack() {
    if (_navigationStack.isEmpty) return;
    
    final previousState = _navigationStack.removeLast();
    
    setState(() {
      menuItems = previousState['menuItems'] as List<Map<String, dynamic>>;
      _currentParentCode = previousState['parentCode'] as String?;
      _currentParentName = previousState['parentName'] as String?;
      menuPageIndex = 0;
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('返回上一层，显示 ${menuItems.length} 个项目');
  }
  
  // 进入口味选择模式
  Future<void> _enterFlavorMode() async {
    if (selectedItems.isEmpty) {
      _showErrorDialog('提示', '请先选择菜品');
      return;
    }
    
    // 如果没有选中菜品，默认选择最后一个
    if (_selectedItemIndex == null) {
      _selectedItemIndex = selectedItems.length - 1;
    }
    
    final selectedItem = selectedItems[_selectedItemIndex!];
    final itemName = selectedItem['name'] as String;
    
    // 从menuItems中找到对应的菜品获取code
    final menuItem = menuItems.firstWhere(
      (item) => item['name'] == itemName && item['type'] == 'food',
      orElse: () => {},
    );
    
    if (menuItem.isEmpty || menuItem['code'] == null) {
      _showErrorDialog('错误', '无法找到菜品信息');
      return;
    }
    
    final itemCode = menuItem['code'] as String;
    
    try {
      // 先保存原始数据（在加载口味前保存）- 使用深拷贝
      _originalCategories = categories.map((e) => Map<String, dynamic>.from(e)).toList();
      _originalMenuItems = menuItems.map((e) => Map<String, dynamic>.from(e)).toList();
      _originalCategoryIndex = selectedCategoryIndex;
      
      debugPrint('保存原始数据 - 类别数量: ${_originalCategories.length}, 菜品数量: ${_originalMenuItems.length}');
      
      // 加载口味组别（不更新界面）
      Map<String, dynamic> flavorGroupData = await _loadFlavorGroups(itemCode);
      List<Map<String, dynamic>> groups = flavorGroupData['groups'] as List<Map<String, dynamic>>;
      int itemAttMin = flavorGroupData['itemAttMin'] as int;
      int itemAttMax = flavorGroupData['itemAttMax'] as int;
      
      if (groups.isEmpty) {
        // 如果没有口味，恢复原始数据
        _showErrorDialog('提示', '该菜品没有可选口味');
        return;
      }
      
      // 保存口味组别到成员变量
      _flavorGroups = groups;
      
      // 一次性加载所有组别的口味内容
      await _loadAllFlavorDetails();
      
      // 构建口味组别的类别列表
      List<Map<String, dynamic>> categoriesWithAll = [
        {
          'keycat_code': 'ALL',
          'desc1': '全部口味',
          'att_min': itemAttMin,
          'att_max': itemAttMax,
        }
      ];
      
      categoriesWithAll.addAll(groups.map((g) => {
        'keycat_code': g['code'],
        'desc1': g['name'],
        'att_min': g['att_min'],
        'att_max': g['att_max'],
      }).toList());
      
      // 获取第一个组别的口味（"全部口味"）
      List<Map<String, dynamic>> firstGroupFlavors = _allFlavorDetails['ALL'] ?? [];
      
      // 一次性更新所有状态，避免界面闪烁
      setState(() {
        _isFlavorMode = true;
        _currentFlavorItem = {
          'name': itemName,
          'code': itemCode,
          ...menuItem,
        };
        _selectedFlavors = {};
        
        // 更新类别为口味组别
        categories = categoriesWithAll;
        totalCategoryPages = (categories.length / categoriesPerPage).ceil();
        
        selectedCategoryIndex = 0;
        categoryPageIndex = 0;
        menuPageIndex = 0;
        
        // 同时更新菜品列表为第一个组别的口味
        menuItems = firstGroupFlavors;
        totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
      });
      
      debugPrint('进入口味模式，显示 ${groups.length} 个组别，${firstGroupFlavors.length} 个口味');
      
    } catch (e) {
      debugPrint('进入口味模式失败: $e');
      _showErrorDialog('错误', '加载口味数据失败：\n${e.toString()}');
    }
  }
  
  // 加载口味组别（不更新界面，只返回数据）
  Future<Map<String, dynamic>> _loadFlavorGroups(String itemCode) async {
    if (_currentDatabase == null) {
      return {'groups': [], 'itemAttMin': 0, 'itemAttMax': 0};
    }
    
    try {
      debugPrint('加载菜品 $itemCode 的口味组别');
      
      // 先查询fb_item获取菜品的att_min和att_max
      List<Map<String, dynamic>> itemResults = await _currentDatabase!.rawQuery(
        'SELECT att_min, att_max FROM fb_item WHERE code = ?',
        [itemCode]
      );
      
      int itemAttMin = 0;
      int itemAttMax = 0;
      
      if (itemResults.isNotEmpty) {
        itemAttMin = itemResults[0]['att_min'] as int? ?? 0;
        itemAttMax = itemResults[0]['att_max'] as int? ?? 0;
        debugPrint('菜品 $itemCode 的 att_min: $itemAttMin, att_max: $itemAttMax');
      }
      
      // 查询fb_item_catt获取口味组别
      List<Map<String, dynamic>> itemCattResults = await _currentDatabase!.rawQuery(
        '''SELECT common_att, att_min, att_max 
           FROM fb_item_catt 
           WHERE item = ?''',
        [itemCode]
      );
      
      debugPrint('查询到 ${itemCattResults.length} 个口味组别关联');
      
      List<Map<String, dynamic>> groups = [];
      
      for (var catt in itemCattResults) {
        String commonAtt = catt['common_att'] ?? '';
        
        if (commonAtt.isEmpty) continue;
        
        // 查询fb_catt_hd获取组别名称
        List<Map<String, dynamic>> cattHdResults = await _currentDatabase!.rawQuery(
          'SELECT code, desc1 FROM fb_catt_hd WHERE code = ?',
          [commonAtt]
        );
        
        if (cattHdResults.isNotEmpty) {
          groups.add({
            'code': commonAtt,
            'name': cattHdResults[0]['desc1'] ?? '未命名组别',
            'att_min': catt['att_min'] ?? 0,
            'att_max': catt['att_max'] ?? 0,
          });
        }
      }
      
      debugPrint('加载了 ${groups.length} 个口味组别');
      
      return {
        'groups': groups,
        'itemAttMin': itemAttMin,
        'itemAttMax': itemAttMax,
      };
      
    } catch (e) {
      debugPrint('加载口味组别失败: $e');
      rethrow;
    }
  }
  
  // 一次性加载所有组别的口味内容
  Future<void> _loadAllFlavorDetails() async {
    if (_currentDatabase == null) return;
    
    try {
      debugPrint('========== 开始加载所有口味内容 ==========');
      
      Map<String, List<Map<String, dynamic>>> allFlavors = {};
      
      // 先加载"全部口味"（包含所有组别的所有口味）
      List<Map<String, dynamic>> allFlavorsList = [];
      for (var group in _flavorGroups) {
        String gCode = group['code'];
        
        List<Map<String, dynamic>> results = await _currentDatabase!.rawQuery(
          '''SELECT code, desc1 
             FROM fb_catt_det 
             WHERE g_code = ?''',
          [gCode]
        );
        
        for (var flavor in results) {
          allFlavorsList.add({
            'type': 'flavor',
            'code': flavor['code'] ?? '',
            'name': flavor['desc1'] ?? '未命名',
            'groupCode': gCode,
            'uniqueId': '${gCode}_${flavor['code']}',
          });
        }
      }
      
      allFlavors['ALL'] = allFlavorsList;
      debugPrint('加载了全部口味，共 ${allFlavorsList.length} 个');
      
      // 加载每个组别的口味
      for (var group in _flavorGroups) {
        String groupCode = group['code'];
        
        debugPrint('加载口味组别 $groupCode 的详情');
        
        List<Map<String, dynamic>> results = await _currentDatabase!.rawQuery(
          '''SELECT code, desc1 
             FROM fb_catt_det 
             WHERE g_code = ?''',
          [groupCode]
        );
        
        List<Map<String, dynamic>> flavors = [];
        for (var flavor in results) {
          flavors.add({
            'type': 'flavor',
            'code': flavor['code'] ?? '',
            'name': flavor['desc1'] ?? '未命名',
            'groupCode': groupCode,
            'uniqueId': '${groupCode}_${flavor['code']}',
          });
        }
        
        allFlavors[groupCode] = flavors;
        debugPrint('组别 $groupCode 加载了 ${flavors.length} 个口味');
      }
      
      setState(() {
        _allFlavorDetails = allFlavors;
      });
      
      debugPrint('========== 所有口味加载完成 ==========');
      debugPrint('共加载 ${_allFlavorDetails.length} 个组别的口味');
      
    } catch (e) {
      debugPrint('加载所有口味失败: $e');
      rethrow;
    }
  }
  
  // 切换到指定口味组别（从缓存中获取）
  void _switchToFlavorGroup(int groupIndex) {
    String groupCode;
    
    if (groupIndex == 0) {
      // 第一个是"全部口味"
      groupCode = 'ALL';
    } else if (groupIndex - 1 < _flavorGroups.length) {
      // 其他是具体组别
      groupCode = _flavorGroups[groupIndex - 1]['code'];
    } else {
      debugPrint('警告：组别索引 $groupIndex 超出范围');
      return;
    }
    
    List<Map<String, dynamic>> flavors = _allFlavorDetails[groupCode] ?? [];
    
    setState(() {
      menuItems = flavors;
      menuPageIndex = 0;
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('切换到口味组别 $groupCode，显示 ${flavors.length} 个口味');
  }
  
  // 加载口味详情（保留此方法以兼容，但现在从缓存获取）
  Future<void> _loadFlavorDetails(String groupCode) async {
    // 直接从缓存中获取
    List<Map<String, dynamic>> flavors = _allFlavorDetails[groupCode] ?? [];
    
    setState(() {
      menuItems = flavors;
      menuPageIndex = 0;
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('从缓存加载口味组别 $groupCode，共 ${flavors.length} 个口味');
  }
  
  // 退出口味选择模式
  void _exitFlavorMode() {
    debugPrint('退出口味模式，原始类别数量: ${_originalCategories.length}');
    debugPrint('退出口味模式，原始菜品数量: ${_originalMenuItems.length}');
    
    setState(() {
      _isFlavorMode = false;
      _currentFlavorItem = null;
      _selectedFlavors = {};
      _allFlavorDetails = {}; // 清空口味缓存
      // 不清除 _selectedItemIndex，保持选中状态
      
      // 恢复原始的类别和菜品数据
      categories = _originalCategories.map((e) => Map<String, dynamic>.from(e)).toList();
      menuItems = _originalMenuItems.map((e) => Map<String, dynamic>.from(e)).toList();
      selectedCategoryIndex = _originalCategoryIndex;
      categoryPageIndex = 0;
      menuPageIndex = 0;
      
      // 重新计算总页数
      totalCategoryPages = (categories.length / categoriesPerPage).ceil();
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('退出口味模式后，类别数量: ${categories.length}');
    debugPrint('退出口味模式后，菜品数量: ${menuItems.length}');
    debugPrint('退出口味模式，恢复到类别 $selectedCategoryIndex');
    debugPrint('保持选中菜品索引: $_selectedItemIndex');
  }
  
  // 切换口味选择
  void _toggleFlavor(Map<String, dynamic> flavor) {
    final groupCode = flavor['groupCode'] as String;
    final flavorCode = flavor['code'] as String;
    final flavorName = flavor['name'] as String;
    
    // 找到对应的组别配置
    final group = _flavorGroups.firstWhere(
      (g) => g['code'] == groupCode,
      orElse: () => {'att_min': 0, 'att_max': 0},
    );
    
    final attMin = group['att_min'] as int;
    final attMax = group['att_max'] as int;
    
    // 如果最小和最大都是0，表示无限制
    final isUnlimited = (attMin == 0 && attMax == 0);
    
    setState(() {
      if (_selectedFlavors[groupCode] == null) {
        _selectedFlavors[groupCode] = [];
      }
      
      final selectedList = _selectedFlavors[groupCode]!;
      final index = selectedList.indexWhere((f) => f['code'] == flavorCode);
      
      if (index >= 0) {
        // 已选中，取消选择 - 从菜品名称中移除口味
        selectedList.removeAt(index);
        
        // 从已选菜品中移除口味名称
        if (_selectedItemIndex != null && _selectedItemIndex! < selectedItems.length) {
          final selectedItem = selectedItems[_selectedItemIndex!];
          String currentName = selectedItem['name'] as String;
          String flavorSuffix = ' - $flavorName';
          
          if (currentName.contains(flavorSuffix)) {
            selectedItem['name'] = currentName.replaceAll(flavorSuffix, '');
            debugPrint('移除口味: $flavorName，新名称: ${selectedItem['name']}');
          }
        }
      } else {
        // 未选中，检查是否超过最大数量（如果有限制）
        if (!isUnlimited && attMax > 0 && selectedList.length >= attMax) {
          _showErrorDialog('提示', '该组别最多只能选择 $attMax 个口味');
          return;
        }
        selectedList.add(flavor);
        
        // 将口味名称添加到已选菜品
        if (_selectedItemIndex != null && _selectedItemIndex! < selectedItems.length) {
          final selectedItem = selectedItems[_selectedItemIndex!];
          String currentName = selectedItem['name'] as String;
          String flavorSuffix = ' - $flavorName';
          
          // 检查是否已经包含这个口味（避免重复）
          if (!currentName.contains(flavorSuffix)) {
            selectedItem['name'] = currentName + flavorSuffix;
            debugPrint('添加口味: $flavorName 到菜品，新名称: ${selectedItem['name']}');
          }
        }
      }
    });
  }
  
  // 确认口味选择
  void _confirmFlavors() {
    // TODO: 将选中的口味添加到订单项
    _showErrorDialog('提示', '口味选择功能开发中');
    _exitFlavorMode();
  }
  
  // 显示餐牌选择对话框
  void _showKeymapSelectionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.restaurant_menu, color: Colors.blue),
            SizedBox(width: 8),
            Text('选择餐牌'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _keymapList.length,
            itemBuilder: (context, index) {
              final keymap = _keymapList[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue[100],
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: Colors.blue[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    keymap['desc1'] ?? keymap['code'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text('代码: ${keymap['code']}'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final selectedCode = keymap['code'];
                    
                    // 关闭选择对话框
                    Navigator.of(context).pop();
                    
                    // 设置加载状态
                    setState(() {
                      _isLoadingData = true;
                      _selectedKeymapCode = selectedCode;
                    });
                    
                    try {
                      await _loadCategories(selectedCode);
                    } catch (e) {
                      debugPrint('加载失败: $e');
                      if (mounted) {
                        _showErrorDialog('加载失败', '无法加载类别数据：\n${e.toString()}');
                      }
                    } finally {
                      // 完成加载
                      if (mounted) {
                        setState(() {
                          _isLoadingData = false;
                        });
                      }
                    }
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // 关闭对话框
              Navigator.of(context).pop(); // 返回上一页
            },
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }
  
  // 显示没有数据库的对话框
  void _showNoDatabaseDialog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.orange),
              SizedBox(width: 8),
              Text('未打开数据库'),
            ],
          ),
          content: const Text(
            '请先在SQLite浏览器中打开包含餐牌数据的数据库。\n\n'
            '需要的表：\n'
            '• fb_keymap_hd (餐牌定义)\n'
            '• fb_keymap_cat (类别定义)',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // 关闭对话框
                Navigator.of(context).pop(); // 返回上一页
              },
              child: const Text('返回'),
            ),
          ],
        ),
      );
    });
  }
  
  // 显示错误对话框
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  // 构建菜品名称的文本样式（口味部分使用更小的字体）
  List<TextSpan> _buildItemNameSpans(String itemName, bool isSelected) {
    List<TextSpan> spans = [];
    
    // 检查是否包含口味（格式：菜品名 - 口味1 - 口味2）
    if (itemName.contains(' - ')) {
      List<String> parts = itemName.split(' - ');
      
      // 第一部分是菜品名称（正常大小）
      spans.add(TextSpan(
        text: parts[0],
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
          fontSize: 14,
          color: isSelected ? Colors.blue[900] : Colors.black87,
        ),
      ));
      
      // 后续部分是口味（更小的字体）
      for (int i = 1; i < parts.length; i++) {
        spans.add(TextSpan(
          text: ' - ${parts[i]}',
          style: TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 11,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
            height: 1.2,
          ),
        ));
      }
    } else {
      // 没有口味，只显示菜品名称
      spans.add(TextSpan(
        text: itemName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
          fontSize: 14,
          color: isSelected ? Colors.blue[900] : Colors.black87,
        ),
      ));
    }
    
    return spans;
  }


  @override
  void dispose() {
    _selectedItemsScrollController.dispose();
    _categoryPageController?.dispose();
    _menuPageController?.dispose();
    _highlightTimer?.cancel(); // 取消高亮计时器
    _selectedHighlightTimer?.cancel(); // 取消已选菜品高亮计时器
    super.dispose();
  }

  double get totalAmount {
    return selectedItems.fold(0.0, (sum, item) => sum + (item['price'] * item['quantity']));
  }

  // 移除不必要的计算方法，直接在需要时计算

  // 构建分类网格 - 优化版本
  Widget _buildCategoryGrid(List<Map<String, dynamic>> pageCategories, int startIndex) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          for (int rowIndex = 0; rowIndex < 2; rowIndex++)
            Expanded(
              child: Container(
                margin: EdgeInsets.only(bottom: rowIndex < 1 ? 4 : 0),
                child: Row(
                  children: [
                    for (int colIndex = 0; colIndex < 6; colIndex++)
                      _buildCategoryItem(pageCategories, startIndex, rowIndex, colIndex),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 单独的分类项构建方法
  Widget _buildCategoryItem(List<Map<String, dynamic>> pageCategories, int startIndex, int rowIndex, int colIndex) {
    int itemIndex = rowIndex * 6 + colIndex;
    if (itemIndex >= pageCategories.length) {
      return const Expanded(child: SizedBox()); // 空占位
    }
    
    final category = pageCategories[itemIndex];
    final globalIndex = startIndex + itemIndex;
    final isSelected = selectedCategoryIndex == globalIndex;
    
    // 获取类别名称（从desc1字段）
    final categoryName = category['desc1'] ?? '';
    
    // 在口味模式下，显示最小最大值
    final attMin = category['att_min'] as int?;
    final attMax = category['att_max'] as int?;
    String? rangeText;
    
    if (_isFlavorMode && attMin != null && attMax != null) {
      if (attMin == 0 && attMax == 0) {
        rangeText = '无限制';
      } else if (attMin == attMax) {
        rangeText = '需选$attMin个';
      } else {
        rangeText = '$attMin-$attMax个';
      }
    }
    
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(right: colIndex < 5 ? 4 : 0),
        child: Material(
          elevation: isSelected ? 4 : 1,
          borderRadius: BorderRadius.circular(8),
          color: isSelected ? Colors.blue[100] : Colors.white,
          child: InkWell(
            onTap: () => _onCategoryTap(globalIndex),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        categoryName,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.blue[800] : Colors.black87,
                          fontSize: 13,
                          height: 1.1,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (rangeText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        rangeText,
                        style: TextStyle(
                          fontSize: 9,
                          color: isSelected ? Colors.blue[600] : Colors.grey[600],
                          height: 1.0,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 分离点击处理逻辑
  void _onCategoryTap(int globalIndex) {
    if (selectedCategoryIndex != globalIndex) {
      setState(() {
        selectedCategoryIndex = globalIndex;
      });
      
      // 如果在口味模式，从缓存切换口味组别；否则切换类别
      if (_isFlavorMode) {
        _switchToFlavorGroup(globalIndex);
      } else {
        // 从缓存中切换到选中类别的菜品
        _switchToCategory(globalIndex);
      }
    }
  }

  // 构建菜品卡片 - 优化版本
  Widget _buildMenuItemCard(Map<String, dynamic> item) {
    final itemType = item['type'] as String;
    final itemName = item['name'] as String;
    
    // 空白键，返回完全透明的空白占位
    if (itemType == 'empty') {
      return const SizedBox.shrink(); // 完全不显示，不占空间
    }
    
    final isHighlighted = _highlightedMenuItemId != null && 
                          _highlightedMenuItemId == item['uniqueId'];
    
    // 口味按键（在口味选择模式下）
    if (itemType == 'flavor') {
      final groupCode = item['groupCode'] as String;
      final isSelected = _selectedFlavors[groupCode]?.any((f) => f['code'] == item['code']) ?? false;
      
      return RepaintBoundary(
        child: Card(
          elevation: isSelected ? 4 : 2,
          margin: EdgeInsets.zero,
          color: isSelected ? Colors.green[100] : Colors.grey[50],
          child: InkWell(
            onTap: () => _toggleFlavor(item),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
              child: Column(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.center,
                      child: Text(
                        itemName,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: isSelected ? Colors.green[900] : const Color(0xFF4A5568),
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.visible,
                        softWrap: true,
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 2),
                    height: 1,
                    color: isSelected ? Colors.green[300] : Colors.grey[400],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        size: 12,
                        color: isSelected ? Colors.green[700] : Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isSelected ? '已选' : '未选',
                        style: TextStyle(
                          fontSize: 10,
                          color: isSelected ? Colors.green[700] : Colors.grey[600],
                          fontWeight: FontWeight.w500,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    
    // 副组别按键
    if (itemType == 'group') {
      return RepaintBoundary(
        child: Card(
          elevation: 2,
          margin: EdgeInsets.zero,
          color: Colors.orange[50], // 使用浅橙色背景区分
          child: InkWell(
            onTap: () => _enterSubGroup(item), // 点击进入副组别
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
              child: Column(
                children: [
                  // 上部：组别名称（占据大部分空间）
                  Expanded(
                    child: Align(
                      alignment: Alignment.center,
                      child: Text(
                        itemName,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Colors.orange[900],
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  
                  // 分隔线 - 靠近底部
                  Container(
                    margin: const EdgeInsets.only(bottom: 2),
                    height: 1,
                    color: Colors.orange[300],
                  ),
                  
                  // 下部：组别标识 - 紧贴底部
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(Icons.folder, size: 14, color: Colors.orange[700]),
                      const SizedBox(width: 4),
                      Text(
                        '副组别',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[700],
                          fontWeight: FontWeight.w500,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    
    // 食品按键
    return RepaintBoundary(
      child: Card(
        elevation: 2,
        margin: EdgeInsets.zero,
        color: Colors.grey[50],
        child: InkWell(
          onTap: () async => await _onMenuItemTap(item),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: Column(
              children: [
                // 上部：菜品名称（占据大部分空间，但留出底部固定区域）
                Expanded(
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      itemName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF4A5568),
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                
                // 分隔线 - 靠近底部
                Container(
                  margin: const EdgeInsets.only(bottom: 2),
                  height: 1,
                  color: Colors.grey[400],
                ),
                
                // 下部：左边code，右边价格 - 紧贴底部
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                      // 左下角：code（只显示后四位）
                      Flexible(
                        child: Text(
                          () {
                            String code = item['code'] as String;
                            return code.length > 4 ? code.substring(code.length - 4) : code;
                          }(),
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            height: 1.0, // 减少行高，更贴底部
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // 右下角：价格
                      Text(
                        '\$${(item['price'] as double).toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF4A5568),
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                          height: 1.0, // 减少行高，更贴底部
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 分离菜品点击处理逻辑（优化：极速响应，添加唯一ID防止闪烁）
  Future<void> _onMenuItemTap(Map<String, dynamic> item) async {
    final itemName = item['name'] as String;
    final itemCode = item['code'] as String;
    
    // 如果在口味模式下，处理口味选择
    if (_isFlavorMode && _selectedItemIndex != null && _selectedItemIndex! < selectedItems.length) {
      // 获取当前选择的菜品
      final selectedItem = selectedItems[_selectedItemIndex!];
      
      // 拼接口味名称到菜品名称后面
      String currentName = selectedItem['name'] as String;
      
      // 检查是否已经包含这个口味
      String flavorSuffix = ' - $itemName';
      if (!currentName.contains(flavorSuffix)) {
        setState(() {
          selectedItem['name'] = currentName + flavorSuffix;
        });
        
        debugPrint('添加口味: $itemName 到菜品: $currentName，新名称: ${selectedItem['name']}');
      } else {
        debugPrint('口味已存在，跳过: $itemName');
      }
      
      return;
    }
    
    // 正常模式：添加菜品到购物车
    // 查找是否已存在
    final existingIndex = selectedItems.indexWhere(
      (selected) => selected['name'] == itemName
    );
    
    int targetIndex = -1;
    
    if (existingIndex >= 0) {
      // 已存在，直接增加数量
      selectedItems[existingIndex]['quantity']++;
      _selectedItemIndex = existingIndex;
      targetIndex = existingIndex;
    } else {
      // 不存在，添加新项（带唯一ID）
      selectedItems.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString() + itemName, // 唯一ID
        'name': itemName,
        'price': item['price'],
        'quantity': 1,
      });
      _selectedItemIndex = selectedItems.length - 1;
      targetIndex = selectedItems.length - 1;
    }
    
    // 立即触发UI更新
    if (mounted) {
      setState(() {});
    }
    
    // 滚动到目标位置
    if (targetIndex >= 0) {
      _scrollToItem(targetIndex);
    }
    
    // 异步检查口味（完全不阻塞UI）
    if (_currentDatabase != null) {
      _currentDatabase!.rawQuery(
        'SELECT att_min FROM fb_item WHERE code = ?',
        [itemCode]
      ).then((itemInfo) {
        if (itemInfo.isNotEmpty) {
          final attMin = itemInfo[0]['att_min'] as int?;
          if (attMin != null && attMin > 0) {
            _preloadFlavorData(itemCode, item).then((flavorData) {
              if (flavorData != null) {
                _applyFlavorMode(flavorData);
              }
            });
          }
        }
      }).catchError((e) {
        debugPrint('检查口味要求失败: $e');
      });
    }
  }
  
  // 预加载口味数据（不更新界面）
  Future<Map<String, dynamic>?> _preloadFlavorData(String itemCode, Map<String, dynamic> menuItem) async {
    try {
      // 保存原始数据
      final originalCategories = categories.map((e) => Map<String, dynamic>.from(e)).toList();
      final originalMenuItems = menuItems.map((e) => Map<String, dynamic>.from(e)).toList();
      final originalCategoryIndex = selectedCategoryIndex;
      
      // 加载口味组别
      Map<String, dynamic> flavorGroupData = await _loadFlavorGroups(itemCode);
      List<Map<String, dynamic>> groups = flavorGroupData['groups'] as List<Map<String, dynamic>>;
      int itemAttMin = flavorGroupData['itemAttMin'] as int;
      int itemAttMax = flavorGroupData['itemAttMax'] as int;
      
      if (groups.isEmpty) {
        return null;
      }
      
      // 临时保存口味组别
      _flavorGroups = groups;
      
      // 加载所有口味内容
      await _loadAllFlavorDetails();
      
      // 构建口味组别的类别列表
      List<Map<String, dynamic>> categoriesWithAll = [
        {
          'keycat_code': 'ALL',
          'desc1': '全部口味',
          'att_min': itemAttMin,
          'att_max': itemAttMax,
        }
      ];
      
      categoriesWithAll.addAll(groups.map((g) => {
        'keycat_code': g['code'],
        'desc1': g['name'],
        'att_min': g['att_min'],
        'att_max': g['att_max'],
      }).toList());
      
      // 获取第一个组别的口味
      List<Map<String, dynamic>> firstGroupFlavors = _allFlavorDetails['ALL'] ?? [];
      
      return {
        'originalCategories': originalCategories,
        'originalMenuItems': originalMenuItems,
        'originalCategoryIndex': originalCategoryIndex,
        'categories': categoriesWithAll,
        'menuItems': firstGroupFlavors,
        'itemCode': itemCode,
        'menuItem': menuItem,
      };
    } catch (e) {
      debugPrint('预加载口味数据失败: $e');
      return null;
    }
  }
  
  // 应用口味模式（使用预加载的数据）
  void _applyFlavorMode(Map<String, dynamic> flavorData) {
    final itemName = flavorData['menuItem']['name'] as String;
    final itemCode = flavorData['itemCode'] as String;
    
    setState(() {
      // 保存原始数据
      _originalCategories = flavorData['originalCategories'] as List<Map<String, dynamic>>;
      _originalMenuItems = flavorData['originalMenuItems'] as List<Map<String, dynamic>>;
      _originalCategoryIndex = flavorData['originalCategoryIndex'] as int;
      
      // 切换到口味模式
      _isFlavorMode = true;
      _currentFlavorItem = {
        'name': itemName,
        'code': itemCode,
        ...flavorData['menuItem'] as Map<String, dynamic>,
      };
      _selectedFlavors = {};
      
      // 更新类别和菜品
      categories = flavorData['categories'] as List<Map<String, dynamic>>;
      menuItems = flavorData['menuItems'] as List<Map<String, dynamic>>;
      
      totalCategoryPages = (categories.length / categoriesPerPage).ceil();
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
      
      selectedCategoryIndex = 0;
      categoryPageIndex = 0;
      menuPageIndex = 0;
    });
    
    debugPrint('应用口味模式，显示 ${menuItems.length} 个口味');
  }
  
  // 检查菜品是否需要口味选择，如果att_min > 0则自动进入口味模式（保留用于手动点击口味按钮）
  // 高亮菜品效果（使用唯一ID）（优化：减少setState调用）
  void _highlightMenuItem(String itemId) {
    // 取消之前的计时器
    _highlightTimer?.cancel();
    
    // 如果已经是当前高亮的项，不需要重复设置
    if (_highlightedMenuItemId == itemId) {
      // 重新设置计时器即可
      _highlightTimer = Timer(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _highlightedMenuItemId = null;
          });
        }
      });
      return;
    }
    
    // 立即设置新的高亮（不调用setState）
    _highlightedMenuItemId = itemId;
    
    // 设置计时器，100ms后取消高亮
    _highlightTimer = Timer(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _highlightedMenuItemId = null;
        });
      }
    });
  }

  // 高亮已选菜品效果（优化：极短的持续时间）
  void _highlightSelectedItem(String itemName) {
    // 取消之前的计时器
    _selectedHighlightTimer?.cancel();
    
    setState(() {
      _highlightedSelectedItem = itemName;
    });
    
    // 设置计时器，150ms后取消高亮（从 300ms 减少到 150ms）
    _selectedHighlightTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _highlightedSelectedItem = null;
        });
      }
    });
  }

  // 滚动到指定菜品位置（优化版：使用jumpTo实现即时滚动）
  void _scrollToItem(int index) {
    if (!_selectedItemsScrollController.hasClients || selectedItems.isEmpty) {
      return;
    }
    
    // 延迟执行滚动，确保 ListView 已经更新
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_selectedItemsScrollController.hasClients) return;
      
      // 计算目标位置
      double itemHeight = 48.0;
      double targetOffset = index * itemHeight;
      
      // 获取当前滚动位置和可视区域
      double currentOffset = _selectedItemsScrollController.offset;
      double viewportHeight = _selectedItemsScrollController.position.viewportDimension;
      
      // 计算可见区域的范围
      double visibleStart = currentOffset;
      double visibleEnd = currentOffset + viewportHeight;
      
      // 计算目标项的范围
      double itemStart = targetOffset;
      double itemEnd = targetOffset + itemHeight;
      
      // 只有当目标项不完全可见时才滚动
      if (itemStart < visibleStart || itemEnd > visibleEnd) {
        // 计算滚动到中央的位置
        double centerOffset = (targetOffset - viewportHeight / 2 + itemHeight / 2).clamp(
          0.0, 
          _selectedItemsScrollController.position.maxScrollExtent
        );
        
        // 使用 jumpTo 实现即时滚动，无动画
        _selectedItemsScrollController.jumpTo(centerOffset);
      }
    });
  }

  // 清空选中项目
  void _clearSelectedItems() {
    setState(() {
      selectedItems.clear();
      _selectedItemIndex = null; // 清空选中索引
    });
    
    // 如果在口味模式，退出口味模式
    if (_isFlavorMode) {
      _exitFlavorMode();
    }
  }

  // 构建菜品网格页面
  Widget _buildMenuItemsPage(int pageIndex) {
    int startIndex = pageIndex * menuItemsPerPage;
    int endIndex = (startIndex + menuItemsPerPage).clamp(0, menuItems.length);
    List<Map<String, dynamic>> pageMenuItems = menuItems.sublist(startIndex, endIndex);
    
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          for (int rowIndex = 0; rowIndex < 4; rowIndex++)
            Expanded(
              child: Container(
                margin: EdgeInsets.only(bottom: rowIndex < 3 ? 4 : 0),
                child: Row(
                  children: [
                    for (int colIndex = 0; colIndex < 5; colIndex++)
                      _buildMenuItemSlot(pageMenuItems, rowIndex, colIndex, pageIndex),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 单独的菜品槽位构建方法
  Widget _buildMenuItemSlot(List<Map<String, dynamic>> pageMenuItems, int rowIndex, int colIndex, int pageIndex) {
    int itemIndex = rowIndex * 5 + colIndex;
    
    // 如果在副组别中，且是第一页的最后一个格子（索引19），显示返回按钮
    if (_currentParentCode != null && pageIndex == 0 && itemIndex == 19) {
      return Expanded(
        child: Container(
          margin: EdgeInsets.only(right: colIndex < 4 ? 4 : 0),
          child: _buildBackButton(),
        ),
      );
    }
    
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(right: colIndex < 4 ? 4 : 0),
        child: itemIndex >= pageMenuItems.length 
            ? const SizedBox() // 空占位
            : _buildMenuItemCard(pageMenuItems[itemIndex]),
      ),
    );
  }
  
  // 构建返回按钮
  Widget _buildBackButton() {
    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      color: Colors.grey[100],
      child: InkWell(
        onTap: _goBack,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
          child: Column(
            children: [
              // 上部：返回图标和文字
              Expanded(
                child: Align(
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.arrow_back,
                        size: 32,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '返回',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Colors.grey[700],
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              
              // 分隔线
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                height: 1,
                color: Colors.grey[400],
              ),
              
              // 下部：当前副组别名称
              if (_currentParentName != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(Icons.folder, size: 12, color: Colors.orange[700]),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _currentParentName!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange[700],
                          fontWeight: FontWeight.w500,
                          height: 1.0,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48, // 减小AppBar高度，默认是56
        title: Row(
          children: [
            const Text('POS点菜系统'),
            if (_selectedKeymapCode != null) ...[
              const SizedBox(width: 8),
              const Text('|', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _keymapList.firstWhere(
                    (k) => k['code'] == _selectedKeymapCode,
                    orElse: () => {'desc1': ''},
                  )['desc1'] ?? '',
                  style: const TextStyle(fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (_keymapList.isNotEmpty)
            IconButton(
              onPressed: _showKeymapSelectionDialog,
              icon: const Icon(Icons.swap_horiz),
              tooltip: '更换菜单',
            ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings),
            tooltip: '设置',
          ),
        ],
      ),
      body: _isLoadingData
          ? const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('正在加载类别和菜品数据...'),
                      SizedBox(height: 8),
                      Text(
                        '请稍候',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Row(
        children: [
          // 左侧：已选菜品 (33%)
          Expanded(
            flex: 33,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border(
                  right: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: Column(
                children: [
                  // 标题栏
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      border: Border(
                        bottom: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: const Text(
                      '已选菜品',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  
                  // 已选菜品列表
                  Expanded(
                    child: selectedItems.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_cart_outlined, 
                                     size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text('暂无选择菜品', 
                                     style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _selectedItemsScrollController,
                            padding: const EdgeInsets.all(8),
                            itemCount: selectedItems.length,
                            itemBuilder: (context, index) {
                              final item = selectedItems[index];
                              final itemName = item['name'] as String;
                              final itemId = item['id'] as String?; // 获取唯一ID
                              final isSelected = _selectedItemIndex == index;
                              
                              return Card(
                                key: ValueKey(itemId ?? '$itemName-$index'), // 使用唯一ID作为key
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                elevation: isSelected ? 5 : 1,
                                color: isSelected ? Colors.blue[100] : null,
                                shadowColor: isSelected ? Colors.blue.withOpacity(0.5) : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: isSelected 
                                      ? BorderSide(color: Colors.blue[700]!, width: 2)
                                      : BorderSide.none,
                                ),
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedItemIndex = index;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    child: Row(
                                      children: [
                                        // 选中指示器
                                        if (isSelected)
                                          Container(
                                            width: 4,
                                            height: 32,
                                            margin: const EdgeInsets.only(right: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.blue[700],
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: RichText(
                                                  maxLines: 3,
                                                  overflow: TextOverflow.visible,
                                                  text: TextSpan(
                                                    children: _buildItemNameSpans(
                                                      itemName,
                                                      isSelected,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '¥${(item['price'] as double).toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  color: isSelected ? Colors.blue[700] : Colors.orange[700],
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              width: 32,
                                              height: 32,
                                              child: IconButton(
                                                padding: EdgeInsets.zero,
                                                iconSize: 20,
                                                onPressed: () {
                                                  setState(() {
                                                    if (item['quantity'] > 1) {
                                                      item['quantity']--;
                                                    } else {
                                                      // 删除菜品
                                                      selectedItems.removeAt(index);
                                                      
                                                      // 如果删除的是当前选中的菜品，需要更新选中索引
                                                      if (_selectedItemIndex == index) {
                                                        // 如果还有其他菜品，选中前一个或后一个
                                                        if (selectedItems.isNotEmpty) {
                                                          _selectedItemIndex = (index > 0) ? index - 1 : 0;
                                                        } else {
                                                          // 没有菜品了，清空选中索引
                                                          _selectedItemIndex = null;
                                                        }
                                                      } else if (_selectedItemIndex != null && _selectedItemIndex! > index) {
                                                        // 如果删除的菜品在选中菜品之前，需要调整索引
                                                        _selectedItemIndex = _selectedItemIndex! - 1;
                                                      }
                                                      
                                                      // 如果在口味模式且没有菜品了，退出口味模式
                                                      if (_isFlavorMode && selectedItems.isEmpty) {
                                                        _exitFlavorMode();
                                                      }
                                                    }
                                                  });
                                                },
                                                icon: const Icon(Icons.remove_circle_outline),
                                                color: Colors.red,
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              child: Text(
                                                '${item['quantity']}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: isSelected ? Colors.blue[900] : null,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 32,
                                              height: 32,
                                              child: IconButton(
                                                padding: EdgeInsets.zero,
                                                iconSize: 20,
                                                onPressed: () {
                                                  setState(() {
                                                    item['quantity']++;
                                                  });
                                                },
                                                icon: const Icon(Icons.add_circle_outline),
                                                color: Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  
                  // 总计和结算
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '总计:',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '¥${totalAmount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.red[600],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // 口味/返回按钮
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isFlavorMode 
                                    ? _exitFlavorMode  // 口味模式下返回
                                    : (selectedItems.isEmpty ? null : _enterFlavorMode), // 正常模式下进入口味
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isFlavorMode ? Colors.blue : Colors.orange,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  minimumSize: const Size(0, 36),
                                ),
                                child: Text(
                                  _isFlavorMode ? '返回' : '口味',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // 清空按钮
                            Expanded(
                              child: ElevatedButton(
                                onPressed: selectedItems.isEmpty ? null : _clearSelectedItems,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  minimumSize: const Size(0, 36),
                                ),
                                child: const Text(
                                  '清空',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // 结算按钮
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: selectedItems.isEmpty ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  minimumSize: const Size(0, 36),
                                ),
                                child: const Text(
                                  '结算',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // 右侧：菜单选择 (67%)
          Expanded(
            flex: 67,
            child: Column(
              children: [
                // 菜单分类 (20%高度)
                Expanded(
                  flex: 20,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: Stack(
                      children: [
                        // 分类网格
                        PageView.builder(
                          controller: _categoryPageController ??= PageController(),
                          itemCount: totalCategoryPages,
                          onPageChanged: (index) {
                            setState(() {
                              categoryPageIndex = index;
                            });
                          },
                          itemBuilder: (context, pageIndex) {
                            int startIndex = pageIndex * categoriesPerPage;
                            int endIndex = (startIndex + categoriesPerPage).clamp(0, categories.length);
                            List<Map<String, dynamic>> pageCategories = categories.sublist(startIndex, endIndex);
                            
                            return _buildCategoryGrid(pageCategories, startIndex);
                          },
                        ),
                        
                        // 右侧翻页按钮（有多页时显示）
                        if (totalCategoryPages > 1)
                          Positioned(
                            right: 4,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Material(
                                color: Colors.blue.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(6),
                                elevation: 3,
                                child: InkWell(
                                  onTap: () {
                                    // 如果在最后一页，跳回第一页；否则下一页
                                    if (categoryPageIndex >= totalCategoryPages - 1) {
                                      _categoryPageController?.animateToPage(
                                        0,
                                        duration: const Duration(milliseconds: 300),
                                        curve: Curves.easeInOut,
                                      );
                                    } else {
                                      _categoryPageController?.nextPage(
                                        duration: const Duration(milliseconds: 300),
                                        curve: Curves.easeInOut,
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    width: 16,
                                    height: 60,
                                    child: Icon(
                                      // 最后一页显示循环图标，否则显示箭头
                                      categoryPageIndex >= totalCategoryPages - 1
                                          ? Icons.refresh
                                          : Icons.arrow_forward_ios,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                
                // 菜品列表 (80%高度)
                Expanded(
                  flex: 80,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    child: Stack(
                      children: [
                        // 菜品网格
                        PageView.builder(
                          controller: _menuPageController ??= PageController(),
                          scrollDirection: Axis.vertical, // 设置为垂直滑动
                          itemCount: totalMenuPages,
                          onPageChanged: (index) {
                            setState(() {
                              menuPageIndex = index;
                            });
                          },
                          itemBuilder: (context, pageIndex) => _buildMenuItemsPage(pageIndex),
                        ),
                        
                        // 右下角向下翻页按钮（有多页时显示）
                        if (totalMenuPages > 1)
                          Positioned(
                            right: 4,
                            bottom: 4,
                            child: Material(
                              color: Colors.blue.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(6),
                              elevation: 3,
                              child: InkWell(
                                onTap: () {
                                  // 如果在最后一页，跳回第一页；否则下一页
                                  if (menuPageIndex >= totalMenuPages - 1) {
                                    _menuPageController?.animateToPage(
                                      0,
                                      duration: const Duration(milliseconds: 500),
                                      curve: Curves.easeInOut,
                                    );
                                  } else {
                                    _menuPageController?.nextPage(
                                      duration: const Duration(milliseconds: 500),
                                      curve: Curves.easeInOut,
                                    );
                                  }
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  width: 60,
                                  height: 40,
                                  child: Icon(
                                    // 最后一页显示循环图标，否则显示向下箭头
                                    menuPageIndex >= totalMenuPages - 1
                                        ? Icons.refresh
                                        : Icons.arrow_downward,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}