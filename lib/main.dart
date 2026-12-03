import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'features/auth/auth_injection.dart';
import 'features/locale/locale_injection.dart';
import 'features/theme/theme_injection.dart';
import 'features/tracking/tracking_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Injection.init();
  registerThemeDependencies(sl);
  registerLocaleDependencies(sl);
  registerAuthDependencies(sl);
  registerTrackingDependencies(sl);
  runApp(const YdanBiadApp());
}
