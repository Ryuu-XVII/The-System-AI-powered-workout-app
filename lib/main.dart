import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'config/secrets.dart';
import 'theme/system_theme.dart';
import 'services/system_service.dart';
import 'screens/status_hud_screen.dart';
import 'screens/penalty_zone_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using the exact Google Cloud project credentials retrieved
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: SystemSecrets.firebaseApiKey,
      authDomain: "the-system-e57db.firebaseapp.com",
      projectId: "the-system-e57db",
      storageBucket: "the-system-e57db.firebasestorage.app",
      messagingSenderId: "868034281369",
      appId: "1:868034281369:web:b34db661fa44fa917c1d08",
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SystemService()..initialize(),
        ),
      ],
      child: const TheSystemApp(),
    ),
  );
}

class TheSystemApp extends StatelessWidget {
  const TheSystemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: SystemTheme.primaryGlow,
        scaffoldBackgroundColor: SystemTheme.primaryDark,
        colorScheme: const ColorScheme.dark(
          primary: SystemTheme.primaryGlow,
          secondary: SystemTheme.accentPurple,
          surface: SystemTheme.panelBg,
          error: SystemTheme.dangerGlow,
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return SystemTheme.successGlow;
            }
            return Colors.transparent;
          }),
          side: const BorderSide(color: Colors.white60),
        ),
      ),
      // Real-time navigation gatekeeper based on Firebase initialization and player status
      home: Consumer<SystemService>(
        builder: (context, system, child) {
          if (!system.initialized) {
            return const Scaffold(
              backgroundColor: SystemTheme.primaryDark,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: SystemTheme.primaryGlow),
                    SizedBox(height: 16),
                    Text(
                      "CONNECTING TO THE SYSTEM...",
                      style: TextStyle(
                        color: SystemTheme.primaryGlow,
                        fontFamily: 'Orbitron',
                        fontSize: 12,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final player = system.player;
          if (player == null) {
            return const Scaffold(
              backgroundColor: SystemTheme.primaryDark,
              body: Center(
                child: Text(
                  "CRITICAL ERROR: CANNOT ACCESS SYSTEM PROFILE.",
                  style: TextStyle(
                    color: SystemTheme.dangerGlow,
                    fontFamily: 'Orbitron',
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }

          // If failing daily quest timer, immediately load locked centipede desert screen!
          if (player.penaltyActive) {
            return const PenaltyZoneScreen();
          }

          // Default entrance dashboard
          return const StatusHudScreen();
        },
      ),
    );
  }
}
