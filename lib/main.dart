import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/app_state.dart';
import 'theme/terra_theme.dart';
import 'screens/shell.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final appState = AppState();
            appState.initSocket(); 
            return appState;
          },
        ),
      ],
      child: const MediaNestApp(),
    ),
  );
}

class MediaNestApp extends StatelessWidget {
  const MediaNestApp({super.key});

  @override
  Widget build(BuildContext context) {
   
    final appState = context.watch<AppState>();

    return MaterialApp(
      title: 'MediaNest',
      debugShowCheckedModeBanner: false,
      theme: TerraTheme.themeData,
      darkTheme: TerraTheme.darkThemeData,
      
  
      themeMode: appState.currentTheme, 
      
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/main': (context) => const MainShell(),
        '/home': (context) => const MainShell(),
      },
    );
  }
}