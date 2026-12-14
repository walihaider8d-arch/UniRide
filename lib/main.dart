import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const UniRideApp());
}

class UniRideApp extends StatelessWidget {
  const UniRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniRide',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/login',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/login':
            final initialEmail = settings.arguments as String?;
            return MaterialPageRoute<void>(
              builder: (_) => LoginScreen(initialEmail: initialEmail),
              settings: settings,
            );
          case '/register':
            return MaterialPageRoute<void>(
              builder: (_) => const RegisterScreen(),
              settings: settings,
            );
          case '/home':
            final userName = settings.arguments as String? ?? 'Student';
            return MaterialPageRoute<void>(
              builder: (_) => HomeScreen(userName: userName),
              settings: settings,
            );
          default:
            return MaterialPageRoute<void>(builder: (_) => const LoginScreen());
        }
      },
    );
  }
}
