import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../utils/app_colors.dart';
import '../widgets/home_scaffold.dart';
import '../widgets/menu_card.dart';
import 'categories_screen.dart';
import 'customers_screen.dart';
import 'dashboard_screen.dart';
import 'debtors_screen.dart';
import 'products_screen.dart';
import 'sales_history_screen.dart';

/// Boshliq (direktor) bosh sahifasi: hisobotlar (kelajakda) hamda
/// mahsulot va kategoriya boshqaruviga kirish.
class DirectorHome extends StatelessWidget {
  /// Kirgan foydalanuvchi (salomlashish uchun).
  final UserModel user;

  const DirectorHome({super.key, required this.user});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return HomeScaffold(
      user: user,
      menuCards: [
        MenuCard(
          icon: Icons.insights_outlined,
          title: 'Dashboard',
          subtitle: 'Tushum, foyda va sotuv statistikasi',
          color: AppColors.warning,
          onTap: () => _push(context, const DashboardScreen()),
        ),
        MenuCard(
          icon: Icons.receipt_long_outlined,
          title: 'Sotuvlar',
          subtitle: 'Barcha cheklar va bugungi tushum',
          color: AppColors.success,
          onTap: () => _push(context, SalesHistoryScreen(user: user)),
        ),
        MenuCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Qarzdorlar',
          subtitle: 'Ochiq qarzlar va to‘lovlarni qabul qilish',
          color: AppColors.error,
          onTap: () => _push(context, DebtorsScreen(user: user)),
        ),
        MenuCard(
          icon: Icons.inventory_2_outlined,
          title: 'Mahsulotlar',
          subtitle: 'Ombor: qo‘shish, tahrirlash, qoldiqlar',
          color: AppColors.primary,
          onTap: () => _push(context, const ProductsScreen()),
        ),
        MenuCard(
          icon: Icons.category_outlined,
          title: 'Kategoriyalar',
          subtitle: 'Mahsulot guruhlarini boshqarish',
          color: AppColors.secondary,
          onTap: () => _push(context, const CategoriesScreen()),
        ),
        MenuCard(
          icon: Icons.people_outline,
          title: 'Mijozlar',
          subtitle: 'Mijozlar bazasi va qarzlari',
          color: AppColors.secondary,
          onTap: () => _push(context, const CustomersScreen()),
        ),
      ],
    );
  }
}
