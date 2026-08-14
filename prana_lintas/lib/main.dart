import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/routes/app_pages.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Paksa orientasi portrait (sesuai UI SOS)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar transparan dengan ikon putih
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const PranaLintasApp());
}

class PranaLintasApp extends StatelessWidget {
  const PranaLintasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Prana Lintas — Sistem Darurat P2P',
      debugShowCheckedModeBanner: false,

      // === THEME ===
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD32F2F),
          secondary: Color(0xFFE65100),
          surface: Color(0xFF1E1E1E),
          onPrimary: Color(0xFFF3F4F6),
          onSecondary: Color(0xFFF3F4F6),
          onSurface: Color(0xFFF3F4F6),
        ),
        textTheme: GoogleFonts.atkinsonHyperlegibleTextTheme(
          ThemeData.dark().textTheme,
        ).apply(
          bodyColor: const Color(0xFFF3F4F6),
          displayColor: const Color(0xFFF3F4F6),
        ),
        // Ukuran font standar (tidak di-override di ThemeData)
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Color(0xFFF3F4F6)),
          titleTextStyle: TextStyle(
            color: Color(0xFFF3F4F6),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: GoogleFonts.atkinsonHyperlegible(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E1E1E),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
        ),
      ),

      // === LOCALE ===
      locale: const Locale('id', 'ID'),

      // === ROUTING ===
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,

      // === DEFAULT TRANSITION ===
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 250),
    );
  }
}
