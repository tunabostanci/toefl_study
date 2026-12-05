import 'package:flutter/material.dart';

import 'colors.dart';
import 'data/content.dart';
import 'data/db.dart';
import 'logic/app_state.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Content.load();
  await AppDb.I.open();
  await AppState.I.restore();
  runApp(const GunlukSinavApp());
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: cobalt,
    brightness: b,
    primary: dark ? const Color(0xFF8FA2FF) : cobalt,
    secondary: coral,
    surface: dark ? const Color(0xFF182046) : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        dark ? const Color(0xFF0E1330) : const Color(0xFFEEF1FB),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class GunlukSinavApp extends StatelessWidget {
  const GunlukSinavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Günlük İngilizce Sınavı',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: ListenableBuilder(
        listenable: AppState.I,
        builder: (context, _) =>
            AppState.I.loggedIn ? const HomeShell() : const LoginScreen(),
      ),
    );
  }
}
