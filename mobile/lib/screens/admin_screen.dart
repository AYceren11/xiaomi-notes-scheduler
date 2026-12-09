import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddUserDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'User';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Yeni Kullanıcı Ekle'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ad Soyad',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'En az 2 karakter giriniz.' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-posta',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final e = v?.trim() ?? '';
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
                        return 'Geçerli bir e-posta giriniz.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Şifre',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 6) ? 'Şifre en az 6 karakter olmalıdır.' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Rol: '),
                      const Spacer(),
                      DropdownButton<String>(
                        value: role,
                        items: const [
                          DropdownMenuItem(value: 'User', child: Text('Kullanıcı (User)')),
                          DropdownMenuItem(value: 'Admin', child: Text('Yönetici (Admin)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setDlgState(() => role = v);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.xiaomiOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx);
                final ok = await this.context.read<AdminViewModel>().createUser(
                      fullName: nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      password: passCtrl.text,
                      role: role,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(ok ? 'Kullanıcı oluşturuldu!' : 'Kullanıcı oluşturulamadı.'),
                      backgroundColor: ok ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Oluştur'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                Text(
                  title,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (!auth.isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Yetkisiz Erişim: Bu ekran yalnızca Yönetici (Admin) rolüne açıktır.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final vm = context.watch<AdminViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yönetici Paneli (Admin)'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: vm.loadAll),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.xiaomiOrange,
          indicatorColor: AppTheme.xiaomiOrange,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart, size: 18), text: 'İstatistikler'),
            Tab(icon: Icon(Icons.people_outline, size: 18), text: 'Kullanıcılar'),
            Tab(icon: Icon(Icons.shield_outlined, size: 18), text: 'İçerik & Loglar'),
          ],
        ),
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.xiaomiOrange))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildStatsTab(vm),
                _buildUsersTab(vm, auth.user?.id ?? 0),
                _buildContentAndLogsTab(vm),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'admin_fab',
        tooltip: 'Yeni Kullanıcı Ekle',
        onPressed: _showAddUserDialog,
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }

  Widget _buildStatsTab(AdminViewModel vm) {
    final s = vm.stats ?? {};
    final totalTasks = (s['totalTasks'] ?? 0) as int;
    final completedTasks = (s['completedTasks'] ?? 0) as int;
    final ratio = totalTasks > 0 ? completedTasks / totalTasks : 0.0;

    return RefreshIndicator(
      onRefresh: vm.loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.deepPurple.shade100),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_user, color: Colors.deepPurple.shade700, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'JWT Rol Koruması Aktif: Bu yönetim ekranı yalnızca "Admin" rolüne açıktır.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 650 ? 3 : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.85,
                children: [
                  _buildStatCard('Toplam Kullanıcı', '${s['totalUsers'] ?? 0}',
                      Icons.people_alt_outlined, Colors.blue),
                  _buildStatCard('Aktif Kullanıcı', '${s['activeUsers'] ?? 0}',
                      Icons.person_outline, Colors.teal),
                  _buildStatCard('Toplam Not', '${s['totalNotes'] ?? 0}',
                      Icons.note_outlined, AppTheme.xiaomiOrange),
                  _buildStatCard('Kasa Notları', '${s['vaultNotes'] ?? 0}',
                      Icons.lock_outline, Colors.deepPurple),
                  _buildStatCard('Toplam Görev', '$totalTasks',
                      Icons.check_box_outlined, Colors.indigo),
                  _buildStatCard('Zamanlayıcı', '${s['totalSchedules'] ?? 0}',
                      Icons.calendar_month_outlined, Colors.green),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Görev Tamamlama Oranı',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const Spacer(),
                    Text(
                      '${(ratio * 100).toStringAsFixed(0)}% ($completedTasks / $totalTasks)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.xiaomiOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade200,
                    color: AppTheme.xiaomiOrange,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab(AdminViewModel vm, int currentAdminId) {
    return RefreshIndicator(
      onRefresh: vm.loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 88),
        itemCount: vm.users.length,
        itemBuilder: (context, idx) {
          final u = vm.users[idx];
          final isSelf = u.id == currentAdminId;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: u.isAdmin
                    ? Colors.deepPurple.withValues(alpha: 0.14)
                    : AppTheme.xiaomiOrange.withValues(alpha: 0.14),
                child: Icon(
                  u.isAdmin ? Icons.admin_panel_settings : Icons.person,
                  color: u.isAdmin ? Colors.deepPurple : AppTheme.xiaomiOrange,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      u.fullName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: u.isActive ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      u.isActive ? 'Aktif' : 'Pasif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: u.isActive ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                '${u.email} • ${u.role}\nNot: ${u.notesCount} | Görev: ${u.tasksCount} | Plan: ${u.schedulesCount}',
                style: const TextStyle(fontSize: 12),
              ),
              isThreeLine: true,
              trailing: isSelf
                  ? const Chip(label: Text('Siz', style: TextStyle(fontSize: 11)))
                  : PopupMenuButton<String>(
                      onSelected: (act) {
                        if (act == 'toggle') vm.toggleUserStatus(u.id);
                        if (act == 'role') vm.changeUserRole(u.id, u.isAdmin ? 'User' : 'Admin');
                        if (act == 'delete') vm.deleteUser(u.id);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(u.isActive ? 'Hesabı Pasif Yap' : 'Hesabı Aktif Yap'),
                        ),
                        PopupMenuItem(
                          value: 'role',
                          child: Text(u.isAdmin ? 'Standart Kullanıcı Yap' : 'Yönetici (Admin) Yap'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Kullanıcıyı Sil', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContentAndLogsTab(AdminViewModel vm) {
    final df = DateFormat('dd MMM HH:mm', 'tr_TR');
    return RefreshIndicator(
      onRefresh: vm.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
        children: [
          Text(
            'Sistemdeki Tüm Notlar (${vm.allNotes.length}) — İçerik Yönetimi',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...vm.allNotes.map((n) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  n['isVault'] == true ? Icons.lock : Icons.description_outlined,
                  color: n['isVault'] == true ? Colors.deepPurple : AppTheme.xiaomiOrange,
                ),
                title: Text(
                  n['title']?.toString() ?? 'Başlıksız',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  'Yazar: ${n['authorName']} (${n['categoryName']})',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: IconButton(
                  tooltip: 'İçeriği Kaldır',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => vm.deleteNote(n['id'] as int),
                ),
              ),
            );
          }),
          const SizedBox(height: 18),
          Text(
            'Sistem Denetim Günlüğü (Audit Logs - ${vm.auditLogs.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: vm.auditLogs.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final log = vm.auditLogs[idx];
                final ts = DateTime.tryParse(log['timestamp']?.toString() ?? '');
                return ListTile(
                  dense: true,
                  leading: const CircleAvatar(
                    radius: 15,
                    backgroundColor: Color(0xFFF3F3F3),
                    child: Icon(Icons.history, size: 16, color: Colors.grey),
                  ),
                  title: Text(
                    log['action']?.toString() ?? '',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${log['userName'] ?? 'Sistem'} • ${log['entityName']} #${log['recordId']} • ${log['ipAddress']}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Text(
                    ts != null ? df.format(ts.toLocal()) : '',
                    style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
