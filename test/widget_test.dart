// Asosiy widget testi.
//
// Login ekrani Firebase'siz ham qurilishi va asosiy elementlarni
// ko'rsatishini tekshiramiz (AuthGate Firebase init talab qilgani uchun
// bu yerda to'g'ridan-to'g'ri LoginScreen'ni sinaymiz).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/screens/login_screen.dart';

void main() {
  testWidgets('Login ekranida Kirish tugmasi ko‘rinadi',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Kirish'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Parol'), findsOneWidget);
  });
}
