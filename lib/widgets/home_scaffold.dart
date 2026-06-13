import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/app_constants.dart';

/// Rol bosh sahifalari uchun umumiy shablon: AppBar (chiqish tugmasi bilan),
/// salomlashish kartasi va menyu kartalari grid'i.
///
/// AdminHome va DirectorHome shu widgetga faqat o'z kartalarini beradi —
/// dizayn bir joyda turadi.
class HomeScaffold extends StatelessWidget {
  /// Kirgan foydalanuvchi (salomlashish va rol belgisi uchun).
  final UserModel user;

  /// Menyu kartalari (MenuCard ro'yxati).
  final List<Widget> menuCards;

  const HomeScaffold({
    super.key,
    required this.user,
    required this.menuCards,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Chiqish',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ----- Salomlashish kartasi -----
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: theme.colorScheme.primary,
                        child: Icon(
                          Icons.person,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Assalomu alaykum, '
                              '${user.fullName.isNotEmpty ? user.fullName : user.email}!',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.role.label,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ----- Menyu kartalari -----
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  // Eng uzun 2 qatorli tavsif ham to'liq sig'sin
                  mainAxisExtent: 164,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                children: menuCards,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
