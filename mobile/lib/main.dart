import 'package:flutter/material.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO(Supabase): initialize Supabase here
  // await Supabase.initialize(url: 'YOUR_URL', anonKey: 'YOUR_ANON_KEY');
  runApp(const JamConApp());
}
