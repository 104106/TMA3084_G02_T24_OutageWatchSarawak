import 'package:flutter/material.dart';

import 'auth/login_register_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LoginRegisterScreen(initialTabIndex: 0);
}
