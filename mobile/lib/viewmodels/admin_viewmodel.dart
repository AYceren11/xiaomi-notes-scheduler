import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class AdminViewModel extends ChangeNotifier {
  final ApiService _api = ApiService();

  Map<String, dynamic>? _stats;
  List<UserItem> _users = [];
  List<Map<String, dynamic>> _allNotes = [];
  List<Map<String, dynamic>> _auditLogs = [];
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get stats => _stats;
  List<UserItem> get users => _users;
  List<Map<String, dynamic>> get allNotes => _allNotes;
  List<Map<String, dynamic>> get auditLogs => _auditLogs;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _api.getAdminStats(),
        _api.getAdminUsers(),
        _api.getAdminNotes(),
        _api.getAuditLogs(),
      ]);
      _stats = results[0] as Map<String, dynamic>;
      _users = results[1] as List<UserItem>;
      _allNotes = results[2] as List<Map<String, dynamic>>;
      _auditLogs = results[3] as List<Map<String, dynamic>>;
    } catch (_) {
      _error = 'Yönetici verileri yüklenemedi. Admin yetkisi ve API bağlantısını kontrol edin.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> createUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      await _api.createUser(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
      );
      await loadAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleUserStatus(int userId) async {
    try {
      await _api.toggleUserStatus(userId);
      await loadAll();
    } catch (_) {}
  }

  Future<void> changeUserRole(int userId, String role) async {
    try {
      await _api.changeUserRole(userId, role);
      await loadAll();
    } catch (_) {}
  }

  Future<void> deleteUser(int userId) async {
    try {
      await _api.deleteUser(userId);
      await loadAll();
    } catch (_) {}
  }

  Future<void> deleteNote(int noteId) async {
    try {
      await _api.deleteAdminNote(noteId);
      await loadAll();
    } catch (_) {}
  }

  void clear() {
    _stats = null;
    _users = [];
    _allNotes = [];
    _auditLogs = [];
    notifyListeners();
  }
}
