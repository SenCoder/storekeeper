import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'item_detail_page.dart';

class WarehousePage extends StatefulWidget {
  const WarehousePage({super.key});

  @override
  State<WarehousePage> createState() => _WarehousePageState();
}

class _WarehousePageState extends State<WarehousePage> {
  List<Map<String, dynamic>> _warehouses = [];
  List<Map<String, dynamic>> _items = [];
  int? _selectedWarehouseId;
  bool _selectAll = true;
  bool _loading = false;
  List<Map<String, dynamic>> _recentWarehouses = [];
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> get _filteredItems {
    if (_searchQuery.isEmpty) return _items;
    final q = _searchQuery.toLowerCase();
    return _items.where((item) {
      final name = (item['name'] ?? '').toString().toLowerCase();
      final code = (item['code'] ?? '').toString().toLowerCase();
      return name.contains(q) || code.contains(q);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadWarehouses();
    _loadRecentWarehouses();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRecentWarehouses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentIds = prefs.getStringList('recent_warehouses') ?? [];
      if (recentIds.isNotEmpty && _warehouses.isNotEmpty) {
        _recentWarehouses = _warehouses.where((w) => recentIds.contains(w['id'].toString())).toList();
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _saveRecentWarehouse(int warehouseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentIds = prefs.getStringList('recent_warehouses') ?? [];
      recentIds.remove(warehouseId.toString());
      recentIds.insert(0, warehouseId.toString());
      if (recentIds.length > 5) recentIds.removeRange(5, recentIds.length);
      await prefs.setStringList('recent_warehouses', recentIds);
      await _loadRecentWarehouses();
    } catch (_) {}
  }

  Future<void> _loadWarehouses() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getWarehouses(pageSize: 100);
      final warehouses = (res['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _warehouses = warehouses;
      });
      _loadAllItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadAllItems() async {
    _searchCtrl.clear();
    setState(() {
      _selectAll = true;
      _selectedWarehouseId = null;
      _searchQuery = '';
      _loading = true;
    });
    try {
      final res = await ApiService.getItems(pageSize: 100);
      final items = (res['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() => _items = items);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectWarehouse(Map<String, dynamic> warehouse) async {
    _searchCtrl.clear();
    setState(() {
      _selectAll = false;
      _selectedWarehouseId = warehouse['id'];
      _searchQuery = '';
      _loading = true;
    });
    try {
      final res = await ApiService.getItems(warehouseId: warehouse['id'].toString(), pageSize: 100);
      final items = (res['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() => _items = items);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectRecentWarehouse(Map<String, dynamic> warehouse) async {
    await _saveRecentWarehouse(warehouse['id']);
    _selectWarehouse(warehouse);
  }

  void _showWarehouseSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WarehouseSelector(
        warehouses: _warehouses,
        selectedId: _selectedWarehouseId,
        onSelectAll: () {
          _loadAllItems();
          Navigator.pop(context);
        },
        onSelect: (warehouse) {
          _saveRecentWarehouse(warehouse['id']);
          _selectWarehouse(warehouse);
          Navigator.pop(context);
        },
        recentWarehouses: _recentWarehouses,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F4),
      appBar: AppBar(
        title: Text('仓库', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
      ),
      body: _warehouses.isEmpty && !_loading
          ? const Center(child: Text('暂无仓库', style: TextStyle(color: Colors.grey)))
          : Column(
              children: [
                // Warehouse selector bar
                GestureDetector(
                  onTap: _showWarehouseSelector,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF0E8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFF006838)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selectAll ? '全部仓库' : (_warehouses.firstWhere((w) => w['id'] == _selectedWarehouseId, orElse: () => {'name': ''})['name'] ?? ''),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          '${_items.length} 件',
                          style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                        ),
                        const Icon(Icons.expand_more, size: 18, color: Color(0xFF888888)),
                      ],
                    ),
                  ),
                ),
                // Recent warehouse chips
                if (_recentWarehouses.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildRecentChip('全部', null),
                          const SizedBox(width: 8),
                          ..._recentWarehouses.map((w) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildRecentChip(w['name'], w['id']),
                          )),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const Divider(height: 1),
                // Search bar
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF0E8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: '搜索物品',
                      hintStyle: TextStyle(fontSize: 15, color: Colors.grey[400]),
                      prefixIcon: Icon(Icons.search, size: 18, color: Colors.grey[400]),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: Icon(Icons.clear, size: 18, color: Colors.grey[400]),
                            )
                          : null,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
              ),
                // Items list
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFF006838)))
                      : _filteredItems.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(_searchQuery.isNotEmpty ? Icons.search_off : Icons.inventory_2_outlined, size: 64, color: Colors.grey[300]),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchQuery.isNotEmpty ? '未找到相关物品' : (_selectAll ? '暂无物品' : '该仓库暂无物品'),
                                    style: TextStyle(color: Colors.grey[400]),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () async {
                                setState(() => _searchQuery = '');
                                _searchCtrl.clear();
                                if (_selectAll) {
                                  await _loadAllItems();
                                } else if (_selectedWarehouseId != null) {
                                  final w = _warehouses.firstWhere((wh) => wh['id'] == _selectedWarehouseId);
                                  _selectWarehouse(w);
                                }
                              },
                              child: AnimationLimiter(
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _filteredItems.length,
                                  itemBuilder: (context, i) {
                                    final item = _filteredItems[i];
                                    final imageUrls = (item['image_urls'] as String?)?.split(',').where((u) => u.trim().isNotEmpty).toList() ?? [];
                                    return AnimationConfiguration.staggeredList(
                                      position: i,
                                      duration: const Duration(milliseconds: 300),
                                      child: SlideAnimation(
                                        verticalOffset: 20,
                                        child: FadeInAnimation(
                                          child: _buildItemCard(item, imageUrls),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildRecentChip(String label, int? id) {
    final isSelected = id == null ? _selectAll : _selectedWarehouseId == id;
    return GestureDetector(
      onTap: () {
        if (id == null) {
          _loadAllItems();
        } else {
          final w = _warehouses.firstWhere((wh) => wh['id'] == id);
          _selectRecentWarehouse(w);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF006838) : const Color(0xFFEEF0E8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.access_time, size: 12, color: Colors.white),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item, List<String> imageUrls) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF0E8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageUrls.isNotEmpty
                ? Image.network(
                    imageUrls.first.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2, size: 28, color: Color(0xFF888888)),
                  )
                : const Icon(Icons.inventory_2, size: 28, color: Color(0xFF888888)),
          ),
        ),
        title: Text(item['name'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        subtitle: Text(
          '编码: ${item['code'] ?? 'N/A'} · 数量: ${item['quantity']}',
          style: TextStyle(fontSize: 13, color: Colors.grey[500]),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: item['status'] == 'offshelf'
                ? const Color(0xFFFFEBEE)
                : const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: item['status'] == 'offshelf' ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                item['status'] == 'offshelf' ? '已下架' : '在架',
                style: TextStyle(
                  fontSize: 12,
                  color: item['status'] == 'offshelf' ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ItemDetailPage(itemId: item['id'])),
        ),
      ),
    );
  }
}

class _WarehouseSelector extends StatefulWidget {
  final List<Map<String, dynamic>> warehouses;
  final int? selectedId;
  final VoidCallback onSelectAll;
  final Function(Map<String, dynamic>) onSelect;
  final List<Map<String, dynamic>> recentWarehouses;

  const _WarehouseSelector({
    required this.warehouses,
    required this.selectedId,
    required this.onSelectAll,
    required this.onSelect,
    required this.recentWarehouses,
  });

  @override
  State<_WarehouseSelector> createState() => _WarehouseSelectorState();
}

class _WarehouseSelectorState extends State<_WarehouseSelector> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.warehouses;
  }

  void _filter(String query) {
    setState(() {
      if (query.isEmpty) {
        _filtered = widget.warehouses;
      } else {
        _filtered = widget.warehouses.where((w) =>
          w['name'].toString().toLowerCase().contains(query.toLowerCase()),
        ).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9F4),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
            child: Row(
              children: [
                const Text('选择仓库', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, size: 24, color: Color(0xFF888888)),
                ),
              ],
            ),
          ),
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: '搜索仓库名...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF888888)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
          const Divider(height: 1),
          // List
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 8),
              children: [
                // All warehouses
                _buildOption(null, '全部仓库', widget.warehouses.length, true),
                // Recent warehouses
                if (widget.recentWarehouses.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text('最近使用', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      ],
                    ),
                  ),
                  ...widget.recentWarehouses.map((w) => _buildOption(w['id'], w['name'], w['item_count'] ?? 0, false)),
                ],
                // Divider
                if (widget.recentWarehouses.isNotEmpty) const Divider(height: 1),
                // Warehouse list
                ..._filtered.map((w) => _buildOption(w['id'], w['name'], w['item_count'] ?? 0, false)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(int? id, String name, int count, bool isAll) {
    final isSelected = isAll ? widget.selectedId == null : widget.selectedId == id;
    return GestureDetector(
      onTap: () {
        if (id == null) {
          widget.onSelectAll();
        } else {
          final warehouse = widget.warehouses.firstWhere((w) => w['id'] == id);
          widget.onSelect(warehouse);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8F0E8) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSelected ? const Color(0xFF006838) : Colors.grey[300]!,
                  width: 2,
                ),
                shape: BoxShape.circle,
                color: isSelected ? const Color(0xFF006838) : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? const Color(0xFF006838) : const Color(0xFF1A1A1A),
                ),
              ),
            ),
            Text(
              '$count 件',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}
