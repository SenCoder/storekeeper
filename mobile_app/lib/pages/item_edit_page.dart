import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ItemEditPage extends StatefulWidget {
  final Map<String, dynamic> item;
  const ItemEditPage({super.key, required this.item});

  @override
  State<ItemEditPage> createState() => _ItemEditPageState();
}

class _ItemEditPageState extends State<ItemEditPage> {
  late TextEditingController _nameCtrl;
  late TextEditingController _codeCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _lengthCtrl;
  late TextEditingController _widthCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _imageUrlsCtrl;
  int _quantity = 0;
  int _originalQuantity = 0;
  bool _loading = false;
  int _changeCount = 0;
  String? _errorMsg;

  List<Map<String, dynamic>> _attributes = [];
  List<Map<String, dynamic>> _originalAttributes = [];

  // Track original values
  String? _originalName;
  String? _originalCode;
  double _originalWeight = 0;
  double _originalLength = 0;
  double _originalWidth = 0;
  double _originalHeight = 0;
  String _originalImageUrls = '';

  @override
  void initState() {
    super.initState();
    try {
      _nameCtrl = TextEditingController(text: widget.item['name']);
      _codeCtrl = TextEditingController(text: widget.item['code'] ?? '');
      _quantity = (widget.item['quantity'] as num?)?.toInt() ?? 0;
      _originalQuantity = _quantity;
      _weightCtrl = TextEditingController(text: '${(widget.item['weight'] as num?)?.toDouble() ?? 0.0}');
      _lengthCtrl = TextEditingController(text: '${(widget.item['length'] as num?)?.toDouble() ?? 0.0}');
      _widthCtrl = TextEditingController(text: '${(widget.item['width'] as num?)?.toDouble() ?? 0.0}');
      _heightCtrl = TextEditingController(text: '${(widget.item['height'] as num?)?.toDouble() ?? 0.0}');
      _imageUrlsCtrl = TextEditingController(text: widget.item['image_urls'] ?? '');

      _originalName = widget.item['name'];
      _originalCode = widget.item['code'] ?? '';
      _originalWeight = (widget.item['weight'] as num?)?.toDouble() ?? 0.0;
      _originalLength = (widget.item['length'] as num?)?.toDouble() ?? 0.0;
      _originalWidth = (widget.item['width'] as num?)?.toDouble() ?? 0.0;
      _originalHeight = (widget.item['height'] as num?)?.toDouble() ?? 0.0;
      _originalImageUrls = widget.item['image_urls'] ?? '';

      final attrs = widget.item['attributes'];
      if (attrs != null && attrs is String && attrs.isNotEmpty) {
        try {
          final list = jsonDecode(attrs) as List;
          _attributes = list.map((e) => Map<String, dynamic>.from(e)).toList();
        } catch (_) {
          _attributes = [];
        }
      }
      _originalAttributes = List.from(_attributes);

      // Calculate initial change count
      _changeCount = _calculateChangeCount();

      _nameCtrl.addListener(_countChanges);
      _codeCtrl.addListener(_countChanges);
      _weightCtrl.addListener(_countChanges);
      _lengthCtrl.addListener(_countChanges);
      _widthCtrl.addListener(_countChanges);
      _heightCtrl.addListener(_countChanges);
      _imageUrlsCtrl.addListener(_countChanges);
    } catch (e, stack) {
      _errorMsg = 'initState 错误: $e\n$stack';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _imageUrlsCtrl.dispose();
    super.dispose();
  }

  int _calculateChangeCount() {
    int count = 0;
    if (_nameCtrl.text != _originalName) count++;
    if (_codeCtrl.text != _originalCode) count++;
    if (_quantity != _originalQuantity) count++;
    if ((double.tryParse(_weightCtrl.text) ?? 0.0) != _originalWeight) count++;
    if ((double.tryParse(_lengthCtrl.text) ?? 0.0) != _originalLength) count++;
    if ((double.tryParse(_widthCtrl.text) ?? 0.0) != _originalWidth) count++;
    if ((double.tryParse(_heightCtrl.text) ?? 0.0) != _originalHeight) count++;
    if (_imageUrlsCtrl.text != _originalImageUrls) count++;

    // Attribute changes
    if (_attributes.length != _originalAttributes.length) {
      count++;
    } else {
      for (int i = 0; i < _attributes.length; i++) {
        if (i < _originalAttributes.length) {
          if (_attributes[i].toString() != _originalAttributes[i].toString()) {
            count++;
            break;
          }
        } else {
          count++;
          break;
        }
      }
    }
    return count;
  }

  void _countChanges() {
    final count = _calculateChangeCount();
    if (mounted && _changeCount != count) {
      setState(() => _changeCount = count);
    }
  }

  Future<void> _save() async {
    if (_changeCount == 0) {
      Navigator.pop(context, false);
      return;
    }
    setState(() => _loading = true);
    try {
      final attrsJson = _attributes.isNotEmpty ? jsonEncode(_attributes) : null;

      await ApiService.updateItem(
        widget.item['id'],
        {
          'name': _nameCtrl.text,
          'code': _codeCtrl.text,
          'quantity': _quantity,
          'weight': double.tryParse(_weightCtrl.text) ?? 0,
          'length': double.tryParse(_lengthCtrl.text) ?? 0,
          'width': double.tryParse(_widthCtrl.text) ?? 0,
          'height': double.tryParse(_heightCtrl.text) ?? 0,
          'image_urls': _imageUrlsCtrl.text,
          if (attrsJson != null) 'attributes': attrsJson,
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _offshelf() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('确认下架'),
        content: Text('确定要下架物品"${widget.item['name']}"吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF006838)),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      await ApiService.offshelfItem(widget.item['id']);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addAttribute() async {
    final keyCtrl = TextEditingController();
    final valueCtrl = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('添加属性'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(labelText: '属性名', hintText: '请输入属性名'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueCtrl,
              decoration: const InputDecoration(labelText: '属性值', hintText: '请输入属性值'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF006838)),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (result == true && keyCtrl.text.trim().isNotEmpty) {
      setState(() {
        _attributes.add({keyCtrl.text.trim(): valueCtrl.text.trim()});
      });
      _countChanges();
    }
    keyCtrl.dispose();
    valueCtrl.dispose();
  }

  void _removeAttribute(int index) {
    setState(() {
      _attributes.removeAt(index);
    });
    _countChanges();
  }

  void _updateAttribute(int index, String oldKey, String newKey, String newValue) {
    setState(() {
      if (oldKey.isNotEmpty) {
        _attributes[index].remove(oldKey);
      }
      _attributes[index][newKey] = newValue;
    });
    _countChanges();
  }

  List<String> get _imageList {
    final urls = (widget.item['image_urls'] ?? '').toString();
    return urls.split(',').where((u) => u.trim().isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMsg != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9F4),
        appBar: AppBar(title: const Text('编辑物品')),
        body: Center(child: Text(_errorMsg!, style: const TextStyle(fontSize: 12))),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F4),
      appBar: AppBar(
        title: Text('编辑物品', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
        actions: [
          if (widget.item['status'] == 'active')
            TextButton(
              onPressed: _loading ? null : _offshelf,
              child: const Text('下架', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w500)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top image card
            _buildTopCard(),
            const SizedBox(height: 20),

            // Physical attributes
            _buildSectionTitle('物理属性'),
            _buildInfoCard([
              _buildInfoRow('重量', '${_weightCtrl.text} kg', 'weight'),
              const Divider(height: 1),
              _buildDimensionsRow(),
            ]),
            const SizedBox(height: 16),

            // Custom attributes
            _buildCustomAttributesSection(),
            const SizedBox(height: 16),

            // Sample images
            _buildImagesSection(),
          ],
        ),
      ),
      bottomNavigationBar: _changeCount > 0
          ? Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(context).padding.bottom + 12,
              ),
              child: FilledButton(
                onPressed: _loading ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF006838),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                child: _loading
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('保存 $_changeCount 项修改', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            )
          : null,
    );
  }

  Widget _buildTopCard() {
    final isActive = widget.item['status'] == 'active';
    final imageUrls = (widget.item['image_urls'] ?? '').toString();
    final urls = imageUrls.split(',').where((u) => u.trim().isNotEmpty).toList();

    return Container(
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
          // Image area
          Stack(
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF0E8),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: urls.isNotEmpty
                    ? ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                        child: Image.network(
                          urls.first.trim(),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 200,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.inventory_2, size: 48, color: Colors.grey[300]),
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(Icons.inventory_2, size: 48, color: Colors.grey[300]),
                      ),
              ),
              // Status pill
              Positioned(
                top: 12,
                right: 12,
                child: Container(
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
              ),
            ],
          ),
          // Name and code
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.item['name'] ?? '',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.item['code'] ?? 'N/A',
                  style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          // Quantity controls
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                GestureDetector(
                  onTap: _quantity > 0 ? () {
                    setState(() => _quantity--);
                    _countChanges();
                  } : null,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _quantity > 0 ? const Color(0xFFEEF0E8) : Colors.grey[200],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.remove, color: _quantity > 0 ? const Color(0xFF006838) : Colors.grey[400], size: 20),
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
                  onTap: () {
                    setState(() => _quantity++);
                    _countChanges();
                  },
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
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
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

  Widget _buildInfoRow(String label, String value, String field) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[500]))),
          const Spacer(),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _weightCtrl,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          Text(' kg', style: TextStyle(fontSize: 13, color: Colors.grey[400])),
        ],
      ),
    );
  }

  Widget _buildDimensionsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text('尺寸', style: TextStyle(fontSize: 14, color: Colors.grey[500]))),
          const Spacer(),
          SizedBox(
            width: 56,
            child: TextField(
              controller: _lengthCtrl,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: Color(0xFF006838)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          Text(' × ', style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          SizedBox(
            width: 56,
            child: TextField(
              controller: _widthCtrl,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: Color(0xFF006838)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          Text(' × ', style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          SizedBox(
            width: 56,
            child: TextField(
              controller: _heightCtrl,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: Color(0xFF006838)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          Text(' cm', style: TextStyle(fontSize: 13, color: Colors.grey[400])),
        ],
      ),
    );
  }

  Widget _buildCustomAttributesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('自定义属性'),
            Row(
              children: [
                if (_attributes.isNotEmpty)
                  Text('点击直接编辑', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                TextButton.icon(
                  onPressed: _addAttribute,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('添加', style: TextStyle(fontSize: 13)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF006838),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ],
            ),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: _attributes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: _addAttribute,
                      icon: const Icon(Icons.add, size: 18, color: Color(0xFF006838)),
                      label: const Text('添加属性', style: TextStyle(color: Color(0xFF006838))),
                    ),
                  ),
                )
              : Column(
                  children: List.generate(_attributes.length, (i) {
                    final attr = _attributes[i];
                    final key = attr.keys.firstOrNull ?? '';
                    final value = attr[key] ?? '';
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              // Key chip
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _editAttribute(i, key, value),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEF0E8),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      key.isEmpty ? '点击编辑' : key,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: key.isEmpty ? Colors.grey[400] : const Color(0xFF1A1A1A),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Value chip
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _editAttribute(i, key, value),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEF0E8),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      value.toString().isEmpty ? '点击编辑' : value.toString(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: value.toString().isEmpty ? Colors.grey[400] : const Color(0xFF1A1A1A),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Delete button
                              GestureDetector(
                                onTap: () => _removeAttribute(i),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEBEE),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 14, color: Color(0xFFEF4444)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < _attributes.length - 1) const Divider(height: 1),
                      ],
                    );
                  }),
                ),
        ),
      ],
    );
  }

  Future<void> _editAttribute(int index, String oldKey, String oldValue) async {
    final keyCtrl = TextEditingController(text: oldKey);
    final valueCtrl = TextEditingController(text: oldValue);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('编辑属性'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(labelText: '属性名', hintText: '请输入属性名'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueCtrl,
              decoration: const InputDecoration(labelText: '属性值', hintText: '请输入属性值'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF006838)),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (result == true) {
      _updateAttribute(index, oldKey, keyCtrl.text, valueCtrl.text);
    }
    keyCtrl.dispose();
    valueCtrl.dispose();
  }

  Widget _buildImagesSection() {
    final urls = _imageList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('样例图片'),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (urls.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: urls.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                urls[i].trim(),
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEEF0E8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(Icons.broken_image, size: 32, color: Colors.grey),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _removeImage(i),
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _addImage,
                  icon: const Icon(Icons.add, size: 16, color: Color(0xFF006838)),
                  label: const Text('添加图片', style: TextStyle(color: Color(0xFF006838))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF006838)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _removeImage(int index) {
    final urls = _imageList;
    urls.removeAt(index);
    _imageUrlsCtrl.text = urls.join(',');
    setState(() {});
    _countChanges();
  }

  Future<void> _addImage() async {
    final ctrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('添加图片'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: '图片URL',
            hintText: '请输入图片URL',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF006838)),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (result == true && ctrl.text.trim().isNotEmpty) {
      final urls = _imageList;
      urls.add(ctrl.text.trim());
      _imageUrlsCtrl.text = urls.join(',');
      setState(() {});
      _countChanges();
    }
    ctrl.dispose();
  }
}
