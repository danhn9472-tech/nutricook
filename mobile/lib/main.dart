import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/auth/login_screen.dart';
import 'screens/navigation/main_navigation_screen.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}
  runApp(const FoodieLocketApp());
}

class FoodieLocketApp extends StatefulWidget {
  const FoodieLocketApp({super.key});

  @override
  State<FoodieLocketApp> createState() => _FoodieLocketAppState();
}

class _FoodieLocketAppState extends State<FoodieLocketApp> {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    _appState.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _appState,
      builder: (context, _) {
        Widget home;
        if (!_appState.isInitialized) {
          home = const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            ),
          );
        } else if (_appState.isAuthenticated) {
          home = const MainNavigationScreen();
        } else {
          home = const LoginScreen();
        }

        return MaterialApp(
          title: 'NutriCook',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: home,
        );
      },
    );
  }
}
