import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/api_service.dart';
import 'item_edit_page.dart';

class ItemDetailPage extends StatefulWidget {
  final int itemId;
  const ItemDetailPage({super.key, required this.itemId});

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  Map<String, dynamic>? _item;
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;
  int _quantity = 0;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getItem(widget.itemId);
      final logsRes = await ApiService.getOperationLogs(widget.itemId);
      final logs = (logsRes['data']?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _item = res['data'];
        _logs = logs;
        _quantity = res['data']['quantity'] ?? 0;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _parseAttributes() {
    final attrs = _item?['attributes'];
    if (attrs == null || attrs.toString().isEmpty) return [];
    try {
      final list = jsonDecode(attrs) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final opTypeMap = {'create': '创建物品', 'update': '更新数量', 'offshelf': '下架物品', 'delete': '删除物品'};
    final opIconMap = {'create': Icons.add_circle, 'update': Icons.update, 'offshelf': Icons.remove_circle, 'delete': Icons.delete};
    final opColorMap = {'create': const Color(0xFF22C55E), 'update': const Color(0xFF3B82F6), 'offshelf': const Color(0xFFF59E0B), 'delete': const Color(0xFFEF4444)};

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F4),
      appBar: AppBar(
        title: Text('物品详情', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
        actions: [
          GestureDetector(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ItemEditPage(item: _item!)),
              );
              if (result == true) _loadDetail();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF006838).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit, size: 18, color: Color(0xFF006838)),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF006838)))
          : _item == null
              ? const Center(child: Text('加载失败'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top summary card
                      _buildTopCard(),
                      const SizedBox(height: 16),

                      // Basic info
                      _buildSectionTitle('基本信息'),
                      _buildInfoCard([
                        _buildInfoRow('名称', _item!['name']),
                        const Divider(height: 1),
                        _buildInfoRow('编码', _item!['code'] ?? 'N/A'),
                        const Divider(height: 1),
                        _buildInfoRow('数量', '$_quantity'),
                        const Divider(height: 1),
                        _buildStatusRow(),
                      ]),
                      const SizedBox(height: 16),

                      // Physical attributes
                      _buildSectionTitle('物理属性'),
                      _buildInfoCard([
                        _buildInfoRow('重量', '${_item!['weight']} kg'),
                        const Divider(height: 1),
                        _buildInfoRow('尺寸', '${_item!['length']} × ${_item!['width']} × ${_item!['height']} cm'),
                      ]),
                      const SizedBox(height: 16),

                      // Custom attributes
                      ..._buildAttributesSection(),

                      // Images
                      if (_item!['image_urls'] != null && _item!['image_urls'].isNotEmpty) ...[
                        _buildSectionTitle('样例图片'),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: SizedBox(
                            height: 140,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: _item!['image_urls'].split(',').map((url) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.network(
                                      url.trim(),
                                      width: 140,
                                      height: 140,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 140,
                                        height: 140,
                                        color: const Color(0xFFEEF0E8),
                                        child: const Icon(Icons.broken_image, size: 32, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Operation logs
                      _buildSectionTitle('操作日志'),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _logs.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: Center(child: Text('暂无操作记录', style: TextStyle(color: Colors.grey))),
                              )
                            : AnimationLimiter(
                                child: Column(
                                  children: AnimationConfiguration.toStaggeredList(
                                    duration: const Duration(milliseconds: 200),
                                    childAnimationBuilder: (widget) => SlideAnimation(
                                      verticalOffset: 15,
                                      child: FadeInAnimation(child: widget),
                                    ),
                                    children: _logs.asMap().entries.map((entry) {
                                      final i = entry.key;
                                      final log = entry.value;
                                      return _buildLogItem(opTypeMap, opIconMap, opColorMap, log, i < _logs.length - 1);
                                    }).toList(),
                                  ),
                                ),
                              ),
                      ),

                      // QR code
                      _buildQrCodeSection(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildTopCard() {
    final isActive = _item!['status'] == 'active';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _item!['name'] ?? '',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _item!['code'] ?? 'N/A',
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isActive ? '在架' : '已下架',
                      style: TextStyle(
                        fontSize: 13,
                        color: isActive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GestureDetector(
                onTap: _quantity > 0 ? _decrementQty : null,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _quantity > 0 ? const Color(0xFFEEF0E8) : Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.remove, color: Color(0xFF006838), size: 20),
                ),
              ),
              Column(
                children: [
                  Text(
                    '$_quantity',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF006838)),
                  ),
                  Text('当前数量', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                ],
              ),
              GestureDetector(
                onTap: _incrementQty,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFF006838),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[500])),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildStatusRow() {
    final isActive = _item!['status'] == 'active';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text('状态', style: TextStyle(fontSize: 14, color: Colors.grey[500])),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isActive ? '在架' : '已下架',
                  style: TextStyle(
                    fontSize: 13,
                    color: isActive ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAttributesSection() {
    final attrs = _parseAttributes();
    if (attrs.isEmpty) return [];
    return [
      _buildSectionTitle('自定义属性'),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: attrs.map((attr) {
            final key = attr.keys.first;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$key: ${attr[key]}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF006838)),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _buildLogItem(Map<String, String> opTypeMap, Map<String, IconData> opIconMap, Map<String, Color> opColorMap, Map<String, dynamic> log, bool showDivider) {
    final opType = log['operation_type'] ?? '';
    final color = opColorMap[opType] ?? Colors.grey;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  opIconMap[opType] ?? Icons.circle,
                  size: 14,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      opTypeMap[opType] ?? opType,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    if (log['remark'] != null && log['remark'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          log['remark'],
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                      ),
                    if (log['field_changed'] != null && log['field_changed'].isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${log['field_changed']}: ${log['old_value']} → ${log['new_value']}',
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                _formatDate(log['created_at']),
                style: TextStyle(fontSize: 12, color: Colors.grey[400]),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildQrCodeSection() {
    final qrData = jsonEncode({
      'type': 'storekeeper_item',
      'id': _item!['id'],
      'name': _item!['name'],
      'code': _item!['code'] ?? '',
      'quantity': _quantity,
      'status': _item!['status'],
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _buildSectionTitle('物品二维码'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Center(
                child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200.0,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF006838),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF006838),
                  ),
                ),
              ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  '扫描二维码查看物品信息',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _incrementQty() async {
    setState(() => _quantity++);
    // In production, call API to update quantity
  }

  Future<void> _decrementQty() async {
    if (_quantity > 0) setState(() => _quantity--);
  }
}
