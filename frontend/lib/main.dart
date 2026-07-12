import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';

void main() async {
  // Ensure Flutter engine bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive local database
  await Hive.initFlutter();

  // Open required Hive boxes
  await Hive.openBox(AppConstants.userDataBox);
  await Hive.openBox(AppConstants.studyStatsBox);
  await Hive.openBox(AppConstants.materialsBox);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: const EvaApp(),
    ),
  );
}

class EvaApp extends StatelessWidget {
  const EvaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return MaterialApp(
      title: 'EVA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light, // EVA uses white/clean theme
      home: authService.isAuthenticated 
          ? const DashboardScreen() 
          : const LoginScreen(),
    );
  }
}
