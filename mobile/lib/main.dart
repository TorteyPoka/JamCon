import 'package:flutter/material.dart';

import 'app/app.dart';
import 'services/appearance_service.dart';
import 'services/auth_service.dart';
import 'services/backend/backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppearanceService.instance.restore();
  await Backend.connect();
  runApp(const JamConApp());
  await AuthService.instance.restore();
}
