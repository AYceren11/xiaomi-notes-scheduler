import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'storage_service.dart';

class BiometricService {
  static final BiometricService _instance = BiometricService._internal();
  factory BiometricService() => _instance;
  BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();
  final StorageService _storage = StorageService();

  Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    if (kIsWeb) return false;
    try {
      final available = await isBiometricAvailable();
      if (!available) return false;
      return await _auth.authenticate(
        localizedReason: 'Gizli Kasaya erişmek için parmak izi veya yüz tanıma doğrulaması yapın',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> verifyPin(String pin) async {
    final saved = await _storage.getVaultPin();
    return pin.trim() == saved;
  }

  Future<void> updatePin(String newPin) async {
    await _storage.saveVaultPin(newPin.trim());
  }
}
