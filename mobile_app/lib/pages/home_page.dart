import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../services/api_service.dart';
import 'item_detail_page.dart';
import 'scan_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _recentItems = [];
  List<Map<String, dynamic>> _searchResults = [];
  bool _loading = true;
  bool _searching = false;

  int _totalItems = 0;
  int _totalWarehouses = 0;
  int _activeItems = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final itemsRes = await ApiService.getItems(pageSize: 1);
      final whRes = await ApiService.getWarehouses(pageSize: 1);
      final activeRes = await ApiService.getItems(pageSize: 1, status: 'active');
      final recentRes = await ApiService.getItems(pageSize: 4);
      final recent = (recentRes['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      setState(() {
        _totalItems = itemsRes['data']?['total'] ?? 0;
        _totalWarehouses = whRes['data']?['total'] ?? 0;
        _activeItems = activeRes['data']?['total'] ?? 0;
        _recentItems = recent;
      });
    } catch (_) {
      // silently fail
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searching = false;
        _searchResults = [];
      });
      return;
    }
    setState(() {
      _searching = true;
      _loading = true;
    });
    try {
      final res = await ApiService.getItems(name: query, pageSize: 100);
      final items = (res['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _searchResults = items;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
      setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    await _loadAll();
  }

  Future<void> _startScan() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F4),
      appBar: AppBar(
        title: Text('首页', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: InputDecoration(
                          hintText: '搜索物品名称...',
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF888888)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 20),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _search('');
                                  },
                                )
                              : null,
                        ),
                        onChanged: _search,
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _startScan,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF006838),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.document_scanner, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),

              // Search results or default content
              if (_searching)
                _buildSearchResults()
              else
                _buildDefaultContent(),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: Color(0xFF006838))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text('搜索结果', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
              const Spacer(),
              Text('${_searchResults.length} 项', style: TextStyle(fontSize: 14, color: Colors.grey[400])),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_searchResults.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 12),
                  Text('未找到相关物品', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                ],
              ),
            ),
          )
        else
          AnimationLimiter(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _searchResults.length,
              itemBuilder: (context, i) {
                final item = _searchResults[i];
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
      ],
    );
  }

  Widget _buildDefaultContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Data overview
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('数据概览', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
              Text('实时', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Stats cards
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  _totalItems.toString(),
                  '全部物品',
                  Icons.inventory_2_rounded,
                  const Color(0xFF006838),
                  '',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  _activeItems.toString(),
                  '在架物品',
                  Icons.check_circle_rounded,
                  const Color(0xFF22C55E),
                  _totalItems > 0 ? '${(_activeItems / _totalItems * 100).toStringAsFixed(1)}%' : '',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildWarehouseCard(_totalWarehouses),
        ),
        const SizedBox(height: 24),

        // Recent items
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '最近物品',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
          ),
        ),
        const SizedBox(height: 12),

        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_recentItems.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: Text('暂无物品', style: TextStyle(color: Colors.grey))),
          )
        else
          AnimationLimiter(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _recentItems.length,
              itemBuilder: (context, i) {
                final item = _recentItems[i];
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
      ],
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon, Color color, String extra) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF666666))),
              Text(extra, style: TextStyle(fontSize: 11, color: Colors.grey[400])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseCard(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB74D).withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warehouse, color: Color(0xFFF57C00), size: 24),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.trending_up, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text('活跃', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('$count', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFFF57C00))),
          const Text('仓库数量', style: TextStyle(fontSize: 14, color: Color(0xFF666666))),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (i) => Expanded(
              child: Container(
                height: 6,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF57C00).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            )),
          ),
        ],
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
