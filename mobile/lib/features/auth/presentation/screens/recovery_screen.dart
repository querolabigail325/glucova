import 'package:flutter/material.dart';

import '../../../../shared/widgets/auth_form.dart';

class RecoveryScreen extends StatelessWidget {
  const RecoveryScreen({super.key});
  @override
  Widget build(BuildContext context) => const AuthForm(mode: AuthMode.recovery);
}
