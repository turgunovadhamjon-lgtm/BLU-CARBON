import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_constants.dart';

/// ⚠️ VAQTINCHALIK REGISTRATSIYA EKRANI — FAQAT TEST UCHUN!
///
/// Maqsad: Firebase Console'ga kirmasdan ilovaning o'zidan test
/// foydalanuvchi (jumladan direktor) yaratish. Foydalanuvchi o'zi rol
/// tanlaydi — bu PRODUCTION uchun XAVFLI va qabul qilinmaydi.
///
/// O'chirish tartibi (production'dan oldin):
/// 1) `utils/app_constants.dart` da `kEnableSelfRegister = false` qiling —
///    login ekranidagi havola darhol yo'qoladi;
/// 2) keyin bu faylni, `AuthService.signUp` metodini va firestore.rules'dagi
///    "users create" ruxsatini olib tashlang.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  UserRole _role = UserRole.seller;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  /// Akkaunt yaratadi: avval Firebase Auth, keyin users/{uid} hujjati.
  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      // 1) Firebase Auth akkaunti
      final user = await _authService.signUp(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (user == null) {
        throw AuthException('Akkaunt yaratilmadi. Qayta urinib ko‘ring.');
      }

      // 2) Firestore'da profil (rol bilan) — shu hujjat yozilishi bilan
      // AuthGate'dagi stream uni ko'radi va to'g'ri ekranga o'tkazadi.
      await _firestoreService.upsertUser(
        UserModel(
          uid: user.uid,
          email: _emailCtrl.text.trim(),
          fullName: _nameCtrl.text.trim(),
          role: _role,
        ),
      );

      // 3) Login oqimiga qaytamiz — AuthGate (ildizda) allaqachon
      // kirgan foydalanuvchini ko'rib, bosh ekranni ko'rsatadi.
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } on DataException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorText = 'Kutilmagan xatolik. Qayta urinib ko‘ring.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ro‘yxatdan o‘tish')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Test rejimi haqida ogohlantirish
                    Card(
                      color: theme.colorScheme.tertiaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.science_outlined,
                              color: theme.colorScheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Test rejimi: rolni o‘zingiz tanlaysiz. '
                                'Bu imkoniyat keyin o‘chiriladi.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ----- Ism -----
                    TextFormField(
                      controller: _nameCtrl,
                      enabled: !_isLoading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Ism',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Ism kiriting' : null,
                    ),
                    const SizedBox(height: 16),

                    // ----- Email -----
                    TextFormField(
                      controller: _emailCtrl,
                      enabled: !_isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (v) {
                        final email = v?.trim() ?? '';
                        if (email.isEmpty) return 'Email kiriting';
                        // Oddiy format tekshiruvi: x@y.z
                        final ok = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email);
                        if (!ok) return 'Email formati noto‘g‘ri';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // ----- Parol -----
                    TextFormField(
                      controller: _passwordCtrl,
                      enabled: !_isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Parol',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Parol kiriting';
                        if (v.length < 6) {
                          return 'Parol kamida 6 belgi bo‘lsin';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // ----- Parolni tasdiqlash -----
                    TextFormField(
                      controller: _confirmCtrl,
                      enabled: !_isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Parolni tasdiqlang',
                        prefixIcon: Icon(Icons.lock_reset_outlined),
                      ),
                      validator: (v) =>
                          v != _passwordCtrl.text ? 'Parollar mos emas' : null,
                    ),
                    const SizedBox(height: 16),

                    // ----- Rol tanlash (faqat test rejimida!) -----
                    DropdownButtonFormField<UserRole>(
                      initialValue: _role,
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: UserRole.values
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r.label),
                            ),
                          )
                          .toList(),
                      onChanged: _isLoading
                          ? null
                          : (v) => setState(() => _role = v!),
                    ),

                    // ----- Xato xabari -----
                    if (_errorText != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorText!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // ----- Yaratish tugmasi -----
                    FilledButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Akkaunt yaratish'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
