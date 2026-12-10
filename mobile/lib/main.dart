import 'features/auth/data/session.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  session.restore();
  runApp(const ProviderScope(child: GlucovaApp()));
}
