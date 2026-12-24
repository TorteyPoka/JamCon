import 'package:flutter/material.dart';

import 'app/app.dart';
import 'services/auth_service.dart';
import 'services/backend/backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Backend.connect();
  runApp(const JamConApp());
  await AuthService.instance.restore();
}
