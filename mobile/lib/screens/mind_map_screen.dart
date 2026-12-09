import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/external_data.dart';
import '../theme/app_theme.dart';

class MindMapScreen extends StatefulWidget {
  final String? initialMindMapJson;
  final String defaultRootTitle;

  const MindMapScreen({
    super.key,
    this.initialMindMapJson,
    this.defaultRootTitle = 'Ana Fikir',
  });

  @override
  State<MindMapScreen> createState() => _MindMapScreenState();
}

class _MindMapScreenState extends State<MindMapScreen> {
  late MindMapNode _root;
  String? _selectedNodeId;

  static const _nodeColors = [
    '#FF6900',
    '#2196F3',
    '#4CAF50',
    '#9C27B0',
    '#E91E63',
    '#009688',
  ];

  @override
  void initState() {
    super.initState();
    _loadRoot();
  }

  void _loadRoot() {
    if (widget.initialMindMapJson != null && widget.initialMindMapJson!.trim().isNotEmpty) {
      try {
        _root = MindMapNode.fromJson(
          Map<String, dynamic>.from(jsonDecode(widget.initialMindMapJson!) as Map),
        );
        _selectedNodeId = _root.id;
        return;
      } catch (_) {}
    }

    _root = MindMapNode(
      id: 'root',
      text: widget.defaultRootTitle.trim().isEmpty ? 'Ana Fikir' : widget.defaultRootTitle.trim(),
      colorHex: '#FF6900',
      children: [
        MindMapNode(id: 'c1', text: 'Alt Başlık 1', colorHex: '#2196F3'),
        MindMapNode(id: 'c2', text: 'Alt Başlık 2', colorHex: '#4CAF50'),
      ],
    );
    _selectedNodeId = _root.id;
  }

  MindMapNode? _findNode(MindMapNode current, String id) {
    if (current.id == id) return current;
    for (final child in current.children) {
      final found = _findNode(child, id);
      if (found != null) return found;
    }
    return null;
  }

  bool _deleteNode(MindMapNode parent, String targetId) {
    final idx = parent.children.indexWhere((c) => c.id == targetId);
    if (idx != -1) {
      parent.children.removeAt(idx);
      return true;
    }
    for (final child in parent.children) {
      if (_deleteNode(child, targetId)) return true;
    }
    return false;
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppTheme.xiaomiOrange;
    }
  }

  void _showNodeEditor(MindMapNode node, {bool isAddingChild = false}) {
    final formKey = GlobalKey<FormState>();
    final ctrl = TextEditingController(text: isAddingChild ? '' : node.text);
    String colorHex = isAddingChild
        ? _nodeColors[(node.children.length + 1) % _nodeColors.length]
        : node.colorHex;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isAddingChild ? 'Alt Dal Ekle' : 'Düğümü Düzenle'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Düğüm Metni',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Metin boş olamaz.' : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: _nodeColors.map((hex) {
                    final c = _parseColor(hex);
                    final isSel = hex == colorHex;
                    return GestureDetector(
                      onTap: () => setDlgState(() => colorHex = hex),
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: c,
                        child: isSel
                            ? const Icon(Icons.check, size: 15, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.xiaomiOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                setState(() {
                  if (isAddingChild) {
                    final newChild = MindMapNode(
                      id: 'n_${DateTime.now().microsecondsSinceEpoch}',
                      text: ctrl.text.trim(),
                      colorHex: colorHex,
                    );
                    node.isCollapsed = false;
                    node.children.add(newChild);
                    _selectedNodeId = newChild.id;
                  } else {
                    node.text = ctrl.text.trim();
                    node.colorHex = colorHex;
                  }
                });
                Navigator.pop(ctx);
              },
              child: Text(isAddingChild ? 'Ekle' : 'Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTree(MindMapNode node, {bool isRoot = false}) {
    final isSelected = node.id == _selectedNodeId;
    final color = _parseColor(node.colorHex);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => setState(() => _selectedNodeId = node.id),
          onDoubleTap: () => _showNodeEditor(node),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: isRoot ? 18 : 14,
              vertical: isRoot ? 12 : 9,
            ),
            decoration: BoxDecoration(
              color: isRoot ? color : color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? Colors.black87 : color,
                width: isSelected ? 2.5 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  node.text,
                  style: TextStyle(
                    color: isRoot ? Colors.white : const Color(0xFF1E1E1E),
                    fontWeight: isRoot ? FontWeight.bold : FontWeight.w600,
                    fontSize: isRoot ? 15 : 13,
                  ),
                ),
                if (node.children.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => setState(() => node.isCollapsed = !node.isCollapsed),
                    child: Icon(
                      node.isCollapsed ? Icons.add_circle : Icons.remove_circle_outline,
                      size: 16,
                      color: isRoot ? Colors.white : color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!node.isCollapsed && node.children.isNotEmpty) ...[
          Container(width: 22, height: 2, color: color.withValues(alpha: 0.6)),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: node.children.map((child) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 2,
                      color: _parseColor(child.colorHex).withValues(alpha: 0.6),
                    ),
                    _buildTree(child),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedNodeId != null ? _findNode(_root, _selectedNodeId!) : _root;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: const Text('Zihin Haritası'),
        actions: [
          IconButton(
            tooltip: 'Kaydet',
            icon: const Icon(Icons.check, color: AppTheme.xiaomiOrange),
            onPressed: () {
              Navigator.pop(context, jsonEncode(_root.toJson()));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppTheme.xiaomiOrange.withValues(alpha: 0.08),
            child: const Text(
              'İpucu: Yakınlaştırmak/kaydırmak için parmaklarınızı kullanın. Bir düğüme dokunup alt dal ekleyin veya düzenleyin.',
              style: TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              constrained: false,
              boundaryMargin: const EdgeInsets.all(400),
              minScale: 0.4,
              maxScale: 2.5,
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: _buildTree(_root, isRoot: true),
              ),
            ),
          ),
          if (selected != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.xiaomiOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _showNodeEditor(selected, isAddingChild: true),
                        icon: const Icon(Icons.account_tree, size: 18),
                        label: const Text('Alt Dal Ekle'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _showNodeEditor(selected),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Düzenle'),
                    ),
                    if (selected.id != _root.id) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Düğümü Sil',
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _deleteNode(_root, selected.id);
                            _selectedNodeId = _root.id;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
