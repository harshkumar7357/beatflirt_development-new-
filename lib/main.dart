// import 'package:beatflirt/screens/login_page.dart';
import 'package:beatflirt/screens/splash_screen.dart';
import 'package:flutter/cupertino.dart';
// import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
// import 'package:beatflirt/beatflirt_landing_page.dart';

void main() {
  // WidgetsFlutterBinding.ensureInitialized();
  // await Firebase.initializeApp();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      debugShowMaterialGrid: false,
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: child,
        );
      },
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFFF4FA),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF3B0827),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: Colors.pink,
          selectionColor: Colors.pink.withValues(alpha: 0.5),
          selectionHandleColor: Colors.pink,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 1.5),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Colors.black,
        ),
      ),

      title: "Application",
      // initialRoute: AppPages.INITIAL,
      // getPages: AppPages.routes,
      // home: LoginPage()
      // home: const LoginPage(),
      // home: const BeatFlirtLandingPage(),
      home: const SplashScreen(),
    );
  }
}
