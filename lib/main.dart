import 'package:fe_menko/pages/admin/adminHomePage.dart';
import 'package:fe_menko/pages/cashier/cashierHomePage.dart';
import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'splash/splashScreen.dart';
import 'pages/loginPage.dart';

class MenkoApp extends StatelessWidget {
  const MenkoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MENKO Noodle House',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginPage(),
        '/admin-home': (context) => const AdminHomePage(),
        '/cashier-home': (context) => const CashierHomePage(),
      },
    );
  }
}

void main() {
  runApp(const MenkoApp());
}