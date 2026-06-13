import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_constants.dart';
import 'admin_home.dart';
import 'director_home.dart';
import 'login_screen.dart';
import 'seller_home.dart';

/// Ilovaning "yo'l boshlovchisi" (router).
///
/// Ish tartibi:
/// 1. Foydalanuvchi kirgan-kirmaganini auth oqimi orqali kuzatadi.
/// 2. Kirmagan bo'lsa → `LoginScreen`.
/// 3. Kirgan bo'lsa → Firestore'dan rolini o'qiydi va mos bosh ekranga
///    yo'naltiradi (Sotuvchi / Admin / Boshliq).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Auth holati hali aniqlanmagan — yuklanish belgisi
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final user = snapshot.data;

        // Kirmagan — login ekrani
        if (user == null) {
          return const LoginScreen();
        }

        // Kirgan — rolini Firestore'dan aniqlaymiz
        return _RoleRouter(uid: user.uid);
      },
    );
  }
}

/// Firestore'dan foydalanuvchi rolini o'qib, mos bosh ekranni ochadi.
///
/// Profil STREAM orqali kuzatiladi (bir martalik o'qish emas):
/// 1) registratsiyada Auth akkaunt yaratilgach Firestore hujjati bir necha
///    lahzadan keyin yoziladi — hujjat kelishi bilan ekran o'zi almashadi;
/// 2) admin keyinchalik rolni o'zgartirsa, foydalanuvchi ekrani real
///    vaqtda yangi rolga mos almashadi.
class _RoleRouter extends StatelessWidget {
  final String uid;
  const _RoleRouter({required this.uid});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return StreamBuilder<UserModel?>(
      stream: firestore.streamUser(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final userModel = snapshot.data;

        // Xatolik bo'lsa (masalan Firestore qoidalari ruxsat bermasa —
        // permission-denied) yoki hujjat topilmasa, sababini ko'rsatamiz.
        if (snapshot.hasError) {
          return _ProfileError(uid: uid, error: snapshot.error);
        }
        if (userModel == null) {
          return _ProfileError(uid: uid, error: null);
        }

        // Rolga qarab tegishli bosh ekran
        switch (userModel.role) {
          case UserRole.seller:
            return SellerHome(user: userModel);
          case UserRole.admin:
            return AdminHome(user: userModel);
          case UserRole.director:
            return DirectorHome(user: userModel);
        }
      },
    );
  }
}

/// Umumiy yuklanish ekrani.
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Foydalanuvchi profili (rol) o'qilmaganida ko'rsatiladigan ekran.
///
/// [error] — Firestore'dan kelgan istisno (bo'lsa). `permission-denied`
/// bo'lsa, bu xavfsizlik qoidalari muammosi ekanini aniq ko'rsatamiz.
class _ProfileError extends StatelessWidget {
  final String uid;
  final Object? error;
  const _ProfileError({required this.uid, required this.error});

  @override
  Widget build(BuildContext context) {
    // Xatoning turini aniqlaymiz, shunda foydalanuvchiga to'g'ri sabab chiqadi.
    final isPermissionDenied =
        error is FirebaseException &&
        (error as FirebaseException).code == 'permission-denied';

    final String title;
    final String message;
    if (isPermissionDenied) {
      title = 'Ruxsat berilmadi';
      message =
          'Firestore xavfsizlik qoidalari "${AppConstants.usersCollection}" '
          'hujjatini o‘qishga ruxsat bermayapti (permission-denied). '
          'firestore.rules ni tekshiring va joylang.';
    } else if (error != null) {
      title = 'Xatolik';
      message = 'Profilni o‘qishda xatolik: $error';
    } else {
      title = 'Profil topilmadi';
      message =
          'Bu hisob uchun "${AppConstants.usersCollection}" kolleksiyasida '
          'rol belgilanmagan. Administrator bilan bog‘laning.';
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 72, color: Colors.orange),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'UID: $uid',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => AuthService().signOut(),
                child: const Text('Chiqish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
