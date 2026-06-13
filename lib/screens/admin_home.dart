import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../utils/app_colors.dart';
import '../widgets/home_scaffold.dart';
import '../widgets/menu_card.dart';
import 'categories_screen.dart';
import 'customers_screen.dart';
import 'products_screen.dart';

/// Admin bosh sahifasi: mahsulot va kategoriya boshqaruviga kirish.
class AdminHome extends StatelessWidget {
  /// Kirgan foydalanuvchi (salomlashish uchun).
  final UserModel user;

  const AdminHome({super.key, required this.user});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return HomeScaffold(
      user: user,
      menuCards: [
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
