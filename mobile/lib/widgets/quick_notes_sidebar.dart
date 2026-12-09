import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../theme/app_theme.dart';
import '../viewmodels/notes_viewmodel.dart';
import '../viewmodels/tasks_viewmodel.dart';

/// Xiaomi MIUI / HyperOS signature Floating Quick Notes Sidebar
class QuickNotesSidebar extends StatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onOpenVault;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenNewNote;

  const QuickNotesSidebar({
    super.key,
    required this.onClose,
    required this.onOpenVault,
    required this.onOpenSettings,
    required this.onOpenNewNote,
  });

  @override
  State<QuickNotesSidebar> createState() => _QuickNotesSidebarState();
}

class _QuickNotesSidebarState extends State<QuickNotesSidebar> {
  final _formKey = GlobalKey<FormState>();
  final _quickTextCtrl = TextEditingController();
  bool _isTaskMode = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _quickTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveQuickItem() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final text = _quickTextCtrl.text.trim();

    if (_isTaskMode) {
      await context.read<TasksViewModel>().addTask(text, priority: 'Orta');
    } else {
      final deltaJson = jsonEncode([
        {'insert': '$text\n'}
      ]);
      final title = text.length > 35 ? '${text.substring(0, 35)}...' : text;
      await context.read<NotesViewModel>().saveNote(
            Note(
              id: 0,
              userId: 0,
              title: '⚡ $title',
              contentJson: deltaJson,
              colorHex: '#FFF9E6',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );
    }

    if (mounted) {
      setState(() => _isSaving = false);
      _quickTextCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isTaskMode ? 'Hızlı görev eklendi!' : 'Hızlı not kaydedildi!'),
          backgroundColor: AppTheme.xiaomiOrange,
          duration: const Duration(seconds: 2),
        ),
      );
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = (MediaQuery.of(context).size.width * 0.82).clamp(260.0, 340.0);

    return Stack(
      children: [
        // Dimmed backdrop
        GestureDetector(
          onTap: widget.onClose,
          child: Container(color: Colors.black.withValues(alpha: 0.35)),
        ),
        // Floating Xiaomi card panel docked to left edge
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: maxWidth,
            margin: const EdgeInsets.only(left: 10, top: 60, bottom: 60),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(4, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.xiaomiOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.bolt, color: AppTheme.xiaomiOrange, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Xiaomi Hızlı Kenar Çubuğu',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Mode switcher: Quick Note vs Quick Task
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Hızlı Not')),
                          selected: !_isTaskMode,
                          selectedColor: AppTheme.xiaomiOrange.withValues(alpha: 0.2),
                          onSelected: (_) => setState(() => _isTaskMode = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Hızlı Görev')),
                          selected: _isTaskMode,
                          selectedColor: AppTheme.xiaomiOrange.withValues(alpha: 0.2),
                          onSelected: (_) => setState(() => _isTaskMode = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Form(
                    key: _formKey,
                    child: TextFormField(
                      controller: _quickTextCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: _isTaskMode
                            ? 'Hızlı görev yazın...'
                            : 'Aklınızdakini hemen not alın...',
                        filled: true,
                        fillColor: const Color(0xFFF7F7F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Lütfen bir içerik giriniz.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.xiaomiOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _isSaving ? null : _saveQuickItem,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Icon(_isTaskMode ? Icons.check_circle_outline : Icons.save_outlined),
                      label: Text(_isTaskMode ? 'Görevi Ekle' : 'Notu Kaydet'),
                    ),
                  ),
                  const Divider(height: 24),
                  const Text(
                    'Hızlı Kısayollar',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  _shortcutTile(
                    icon: Icons.edit_note,
                    color: AppTheme.xiaomiOrange,
                    title: 'Zengin Metin / Çizim / Sesli Not',
                    onTap: () {
                      widget.onClose();
                      widget.onOpenNewNote();
                    },
                  ),
                  _shortcutTile(
                    icon: Icons.fingerprint,
                    color: Colors.deepPurple,
                    title: 'Gizli Kasa (Biyometrik)',
                    onTap: () {
                      widget.onClose();
                      widget.onOpenVault();
                    },
                  ),
                  _shortcutTile(
                    icon: Icons.settings_outlined,
                    color: Colors.blueGrey,
                    title: 'Hesap & API Sunucu Ayarları',
                    onTap: () {
                      widget.onClose();
                      widget.onOpenSettings();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _shortcutTile({
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, size: 18, color: color),
        ),
        title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
