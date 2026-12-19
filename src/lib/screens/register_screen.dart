import 'package:flutter/material.dart';

import 'auth/login_register_screen.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LoginRegisterScreen(initialTabIndex: 1);
}
