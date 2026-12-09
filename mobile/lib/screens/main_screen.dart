import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/notes_viewmodel.dart';
import '../viewmodels/scheduler_viewmodel.dart';
import '../viewmodels/tasks_viewmodel.dart';
import '../widgets/quick_notes_sidebar.dart';
import 'admin_screen.dart';
import 'note_editor_screen.dart';
import 'notes_screen.dart';
import 'scheduler_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';
import 'vault_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _showQuickSidebar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    final auth = context.read<AuthViewModel>();
    context.read<NotesViewModel>().loadAll();
    context.read<TasksViewModel>().loadTasks();
    context.read<SchedulerViewModel>().loadAll();
    if (auth.isAdmin) {
      context.read<AdminViewModel>().loadAll();
    }
  }

  void _openVault() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const VaultScreen()),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openNewNote() {
    final categories = context.read<NotesViewModel>().categories;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(categories: categories),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthViewModel>().isAdmin;

    final screens = <Widget>[
      const NotesScreen(),
      const TasksScreen(),
      const SchedulerScreen(),
      if (isAdmin) const AdminScreen(),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.note_alt_outlined),
        activeIcon: Icon(Icons.note_alt),
        label: 'Notlar',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.check_box_outlined),
        activeIcon: Icon(Icons.check_box),
        label: 'Görevler',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.calendar_month_outlined),
        activeIcon: Icon(Icons.calendar_month),
        label: 'Zamanlayıcı',
      ),
      if (isAdmin)
        const BottomNavigationBarItem(
          icon: Icon(Icons.admin_panel_settings_outlined),
          activeIcon: Icon(Icons.admin_panel_settings),
          label: 'Yönetici',
        ),
    ];

    final safeIndex = _currentIndex >= screens.length ? 0 : _currentIndex;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: safeIndex,
            children: screens,
          ),

          // Xiaomi Signature Floating Quick Notes Edge Handle (Left Edge: Tap or Swipe Right)
          if (!_showQuickSidebar)
            Positioned(
              left: 0,
              top: MediaQuery.of(context).size.height * 0.34,
              child: GestureDetector(
                onTap: () => setState(() => _showQuickSidebar = true),
                onHorizontalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 100) {
                    setState(() => _showQuickSidebar = true);
                  }
                },
                child: Container(
                  width: 14,
                  height: 64,
                  alignment: Alignment.centerLeft,
                  color: Colors.transparent,
                  child: Container(
                    width: 6,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppTheme.xiaomiOrange,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(6),
                        bottomRight: Radius.circular(6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.xiaomiOrange.withValues(alpha: 0.45),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Interactive Floating Quick Notes Sidebar Overlay
          if (_showQuickSidebar)
            QuickNotesSidebar(
              onClose: () => setState(() => _showQuickSidebar = false),
              onOpenVault: _openVault,
              onOpenSettings: _openSettings,
              onOpenNewNote: _openNewNote,
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200, width: 0.8)),
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: (idx) => setState(() => _currentIndex = idx),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.xiaomiOrange,
          unselectedItemColor: Colors.grey.shade500,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          elevation: 0,
          items: navItems,
        ),
      ),
    );
  }
}
