import 'package:flutter/material.dart';

import 'app.dart';
import 'core/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only the fast SharedPreferences restoration runs before the first frame, so
  // the splash paints immediately. Verifying the token with Laravel happens in
  // the background once the splash is on screen.
  final state = AppState();
  await state.restorePreferences();

  runApp(UniStoreApp(state: state));
}