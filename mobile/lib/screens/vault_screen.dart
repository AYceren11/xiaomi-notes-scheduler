import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../services/biometric_service.dart';
import '../theme/app_theme.dart';
import '../viewmodels/notes_viewmodel.dart';
import '../widgets/note_card.dart';
import 'note_editor_screen.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final BiometricService _biometric = BiometricService();
  final TextEditingController _pinCtrl = TextEditingController();
  final _pinFormKey = GlobalKey<FormState>();

  bool _isUnlocked = false;
  bool _biometricAvailable = false;
  String? _pinError;

  @override
  void initState() {
    super.initState();
    _initAuth();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _initAuth() async {
    final avail = await _biometric.isBiometricAvailable();
    if (mounted) setState(() => _biometricAvailable = avail);
    if (avail) {
      await _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await _biometric.authenticateBiometric();
    if (ok && mounted) {
      setState(() {
        _isUnlocked = true;
        _pinError = null;
      });
      await context.read<NotesViewModel>().loadVaultNotes();
    }
  }

  Future<void> _verifyPin() async {
    if (!_pinFormKey.currentState!.validate()) return;
    final ok = await _biometric.verifyPin(_pinCtrl.text.trim());
    if (ok && mounted) {
      setState(() {
        _isUnlocked = true;
        _pinError = null;
      });
      _pinCtrl.clear();
      await context.read<NotesViewModel>().loadVaultNotes();
    } else if (mounted) {
      setState(() => _pinError = 'Hatalı PIN kodu! (Varsayılan PIN: 1234)');
    }
  }

  Future<void> _openEditor([Note? note]) async {
    final vm = context.read<NotesViewModel>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          note: note,
          categories: vm.categories,
          defaultVault: true,
        ),
      ),
    );
    if (mounted) {
      await vm.loadVaultNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotesViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gizli Kasa (Private Vault)'),
        actions: [
          if (_isUnlocked)
            IconButton(
              tooltip: 'Kasayı Kilitle',
              icon: const Icon(Icons.lock_outline, color: Colors.deepPurple),
              onPressed: () => setState(() => _isUnlocked = false),
            ),
        ],
      ),
      body: !_isUnlocked
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.fingerprint,
                          size: 48,
                          color: Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Şifreli Gizli Kasa',
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Özel notlarınıza erişmek için parmak izi / yüz tanıma veya Kasa PIN kodunuzu doğrulayın.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      if (_biometricAvailable) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _tryBiometric,
                            icon: const Icon(Icons.fingerprint),
                            label: const Text('Parmak İzi / Face ID ile Aç'),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('veya PIN ile', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      Form(
                        key: _pinFormKey,
                        child: TextFormField(
                          controller: _pinCtrl,
                          obscureText: true,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: 'Kasa PIN Kodu (Varsayılan: 1234)',
                            prefixIcon: const Icon(Icons.lock_outline),
                            errorText: _pinError,
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().length < 4) {
                              return 'En az 4 haneli PIN giriniz.';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _verifyPin(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.xiaomiOrange,
                            side: const BorderSide(color: AppTheme.xiaomiOrange),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _verifyPin,
                          icon: const Icon(Icons.vpn_key_outlined),
                          label: const Text('PIN ile Kasayı Aç'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : vm.isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.deepPurple))
              : vm.vaultNotes.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.enhanced_encryption_outlined,
                              size: 64, color: Colors.deepPurple.shade200),
                          const SizedBox(height: 12),
                          Text(
                            'Gizli kasada henüz not yok',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: vm.loadVaultNotes,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 88),
                        itemCount: vm.vaultNotes.length,
                        itemBuilder: (context, idx) {
                          final note = vm.vaultNotes[idx];
                          return NoteCard(
                            note: note,
                            isGrid: false,
                            onTap: () => _openEditor(note),
                            onTogglePin: () => vm.togglePin(note.id),
                            onToggleVault: () => vm.toggleVault(note.id),
                            onDelete: () => vm.deleteNote(note.id, fromVault: true),
                          );
                        },
                      ),
                    ),
      floatingActionButton: _isUnlocked
          ? FloatingActionButton(
              heroTag: 'vault_fab',
              backgroundColor: Colors.deepPurple,
              onPressed: () => _openEditor(),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
    );
  }
}
