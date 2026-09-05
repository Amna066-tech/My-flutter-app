import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  // Ensure Flutter engine binding is initialized before native services
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase with current platform options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Safely load .env file for Gemini API Key (Prevents crash if missing)
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("⚠️ Could not load .env file: $e");
  }

  // 3. Initialize Notification/Alarm Service
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint("⚠️ Could not initialize NotificationService: $e");
  }

  // 4. Run the Medicare Application
  runApp(const MedicareApp());
}

class MedicareApp extends StatelessWidget {
  const MedicareApp({super.key});

  // Global Theme Color Constants
  static const Color primaryNavy = Color(0xFF0F3866);
  static const Color slateBackground = Color(0xFF6E7883);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Medicare App',
      theme: ThemeData(
        useMaterial3: true,

        // Primary Color Scheme
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryNavy,
          primary: primaryNavy,
          secondary: primaryNavy,
        ),

        // Default Background Color across all screens
        scaffoldBackgroundColor: slateBackground,

        // AppBar Styling
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryNavy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),

        // Floating Action Buttons (+)
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primaryNavy,
          foregroundColor: Colors.white,
          elevation: 4,
        ),

        // Bottom Navigation Bar Styling
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: primaryNavy,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),

        // Primary Elevated Buttons Styling
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryNavy,
            foregroundColor: Colors.white,
            elevation: 2,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        // Input Fields Styling (TextFormField)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryNavy, width: 2),
          ),
        ),
      ),

      // Auth State Routing
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Show Loading Screen while checking auth status
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: slateBackground,
              body: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }

          // If logged in, navigate to Main Navigation (Tabs)
          if (snapshot.hasData && snapshot.data != null) {
            return const MainNavigationScreen();
          }

          // If not logged in, navigate to Login Screen
          return const LoginScreen();
        },
      ),
    );
  }
}