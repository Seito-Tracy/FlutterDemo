import 'package:flutter/material.dart';

class KeyMapPage extends StatefulWidget {
  const KeyMapPage({super.key});

  @override
  State<KeyMapPage> createState() => _KeyMapPageState();
}

class _KeyMapPageState extends State<KeyMapPage> {
  // 假数据
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> menuItems = [];
  
  int selectedCategoryIndex = 0;
  int categoryPageIndex = 0;
  int menuPageIndex = 0;
  
  static const int categoriesPerPage = 12; // 2行×6列
  static const int menuItemsPerPage = 20; // 4行×5列
  
  int totalCategoryPages = 0;
  int totalMenuPages = 0;
  
  PageController? _categoryPageController;
  PageController? _menuPageController;
  
  @override
  void initState() {
    super.initState();
    _categoryPageController = PageController();
    _menuPageController = PageController();
    
    debugPrint('========== KeyMap 页面初始化开始 ==========');
    final initStartTime = DateTime.now();
    
    _initializeFakeData();
    
    // 在下一帧渲染完成后测量时间
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final initEndTime = DateTime.now();
      final totalDuration = initEndTime.difference(initStartTime);
      debugPrint('========== KeyMap 页面渲染完成 ==========');
      debugPrint('从初始化到首次渲染完成总耗时: ${totalDuration.inMilliseconds}ms');
      debugPrint('==========================================');
    });
  }
  
  @override
  void dispose() {
    _categoryPageController?.dispose();
    _menuPageController?.dispose();
    super.dispose();
  }
  
  // 初始化假数据
  void _initializeFakeData() {
    final startTime = DateTime.now();
    debugPrint('========== 开始生成假数据 ==========');
    
    // 创建20个类别
    categories = List.generate(20, (index) {
      return {
        'code': 'CAT${(index + 1).toString().padLeft(3, '0')}',
        'name': '类别${index + 1}',
      };
    });
    
    debugPrint('生成了 ${categories.length} 个类别');
    
    // 为第一个类别创建菜品
    _createMenuItemsForCategory(0);
    
    totalCategoryPages = (categories.length / categoriesPerPage).ceil();
    totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);
    debugPrint('========== 假数据生成完成 ==========');
    debugPrint('总耗时: ${duration.inMilliseconds}ms');
    debugPrint('类别数: ${categories.length}');
    debugPrint('当前类别菜品数: ${menuItems.length}');
  }
  
  // 为指定类别创建菜品
  void _createMenuItemsForCategory(int categoryIndex) {
    if (categoryIndex < 0 || categoryIndex >= categories.length) return;
    
    final startTime = DateTime.now();
    debugPrint('---------- 开始生成类别 $categoryIndex 的菜品 ----------');
    
    final category = categories[categoryIndex];
    final categoryName = category['name'] as String;
    
    // 每个类别生成50个菜品
    List<Map<String, dynamic>> items = List.generate(50, (i) {
      return {
        'code': '${category['code']}_${i.toString().padLeft(3, '0')}',
        'name': '$categoryName-菜品${i + 1}',
        'type': 'food',
      };
    });
    
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);
    
    debugPrint('生成了 ${items.length} 个菜品');
    debugPrint('耗时: ${duration.inMilliseconds}ms');
    
    setState(() {
      menuItems = items;
      menuPageIndex = 0;
      totalMenuPages = (menuItems.length / menuItemsPerPage).ceil();
    });
    
    debugPrint('setState 完成，总页数: $totalMenuPages');
    debugPrint('---------- 类别 $categoryIndex 菜品生成完成 ----------');
  }
  
  // 切换类别
  void _switchToCategory(int categoryIndex) {
    if (categoryIndex < 0 || categoryIndex >= categories.length) return;
    
    final startTime = DateTime.now();
    debugPrint('========== 切换到类别 $categoryIndex ==========');
    
    setState(() {
      selectedCategoryIndex = categoryIndex;
    });
    
    _createMenuItemsForCategory(categoryIndex);
    
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);
    debugPrint('切换类别总耗时: ${duration.inMilliseconds}ms');
    debugPrint('========================================');
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('KeyMap 餐牌管理'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Row(
        children: [
          // 左侧：已选列表 (33%)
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
                      color: Colors.purple[100],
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
                  
                  // 已选列表（暂时为空）
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shopping_cart_outlined, 
                               size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('暂无选择菜品', 
                               style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // 右侧：类别和菜品 (67%)
          Expanded(
            flex: 67,
            child: Column(
              children: [
                // 类别区域 (20%高度)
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
                        // 类别网格
                        PageView.builder(
                          controller: _categoryPageController,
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
                        
                        // 右侧翻页按钮
                        if (totalCategoryPages > 1)
                          Positioned(
                            right: 4,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Material(
                                color: Colors.purple.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(6),
                                elevation: 3,
                                child: InkWell(
                                  onTap: () {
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
                
                // 菜品区域 (80%高度)
                Expanded(
                  flex: 80,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    child: Stack(
                      children: [
                        // 菜品网格
                        PageView.builder(
                          controller: _menuPageController,
                          scrollDirection: Axis.vertical,
                          itemCount: totalMenuPages,
                          onPageChanged: (index) {
                            setState(() {
                              menuPageIndex = index;
                            });
                          },
                          itemBuilder: (context, pageIndex) => _buildMenuItemsPage(pageIndex),
                        ),
                        
                        // 右下角翻页按钮
                        if (totalMenuPages > 1)
                          Positioned(
                            right: 4,
                            bottom: 4,
                            child: Material(
                              color: Colors.purple.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(6),
                              elevation: 3,
                              child: InkWell(
                                onTap: () {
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
  
  // 构建类别网格
  Widget _buildCategoryGrid(List<Map<String, dynamic>> pageCategories, int startIndex) {
    debugPrint('>>> 渲染类别页面: 起始索引 $startIndex, 数量 ${pageCategories.length}');
    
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
  
  // 构建单个类别项
  Widget _buildCategoryItem(List<Map<String, dynamic>> pageCategories, int startIndex, int rowIndex, int colIndex) {
    int itemIndex = rowIndex * 6 + colIndex;
    if (itemIndex >= pageCategories.length) {
      return const Expanded(child: SizedBox());
    }
    
    final category = pageCategories[itemIndex];
    final globalIndex = startIndex + itemIndex;
    final isSelected = selectedCategoryIndex == globalIndex;
    final categoryName = category['name'] ?? '';
    
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(right: colIndex < 5 ? 4 : 0),
        child: Material(
          elevation: isSelected ? 4 : 1,
          borderRadius: BorderRadius.circular(8),
          color: isSelected ? Colors.purple[100] : Colors.white,
          child: InkWell(
            onTap: () => _switchToCategory(globalIndex),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Center(
                child: Text(
                  categoryName,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? Colors.purple[800] : Colors.black87,
                    fontSize: 13,
                    height: 1.1,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  
  // 构建菜品网格页面
  Widget _buildMenuItemsPage(int pageIndex) {
    debugPrint('>>> 渲染菜品页面: $pageIndex');
    
    int startIndex = pageIndex * menuItemsPerPage;
    int endIndex = (startIndex + menuItemsPerPage).clamp(0, menuItems.length);
    List<Map<String, dynamic>> pageMenuItems = menuItems.sublist(startIndex, endIndex);
    
    debugPrint('    页面 $pageIndex: 渲染 ${pageMenuItems.length} 个菜品 (索引 $startIndex-${endIndex-1})');
    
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
                      _buildMenuItemSlot(pageMenuItems, rowIndex, colIndex),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  // 构建菜品槽位
  Widget _buildMenuItemSlot(List<Map<String, dynamic>> pageMenuItems, int rowIndex, int colIndex) {
    int itemIndex = rowIndex * 5 + colIndex;
    
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(right: colIndex < 4 ? 4 : 0),
        child: itemIndex >= pageMenuItems.length 
            ? const SizedBox()
            : _buildMenuItemCard(pageMenuItems[itemIndex]),
      ),
    );
  }
  
  // 构建菜品卡片
  Widget _buildMenuItemCard(Map<String, dynamic> item) {
    final itemName = item['name'] as String;
    final itemCode = item['code'] as String;
    
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      color: Colors.grey[50],
      child: InkWell(
        onTap: () {
          // 点击菜品的处理
          _showItemDetails(item);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
          child: Column(
            children: [
              // 上部：菜品名称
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
              
              // 分隔线
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                height: 1,
                color: Colors.grey[400],
              ),
              
              // 下部：code（只显示后四位）
              Text(
                itemCode.length > 4 
                    ? itemCode.substring(itemCode.length - 4) 
                    : itemCode,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.0,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // 显示菜品详情
  void _showItemDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item['name']),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDetailRow('代码', item['code']),
            _buildDetailRow('名称', item['name']),
            _buildDetailRow('类别', categories[selectedCategoryIndex]['name']),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
