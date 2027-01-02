import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'auth.dart';
import 'firebase_options.dart';
import 'splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const BusApp());
}

const _background = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A1028), Color(0xFF1E1B4B), Color(0xFF0C3A5B)],
  ),
);

// Gives every page its own gradient, so pages never show through each other
class _GradientPages extends PageTransitionsBuilder {
  const _GradientPages();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation,
      child: DecoratedBox(decoration: _background, child: child),
    );
  }
}

class BusApp extends StatelessWidget {
  const BusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF60A5FA),
      onPrimary: const Color(0xFF0A1028),
      secondary: const Color(0xFF22D3EE),
      surface: const Color(0xFF17204A),
    );
    final round = BorderRadius.circular(20);
    return MaterialApp(
      title: 'College Bus Tracker',
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          DecoratedBox(decoration: _background, child: child),
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: Colors.transparent,
        pageTransitionsTheme: PageTransitionsTheme(builders: {
          for (final p in TargetPlatform.values) p: const _GradientPages(),
        }),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0x1AFFFFFF),
          indicatorColor: Color(0x553B82F6),
        ),
        cardTheme: CardThemeData(
          color: const Color(0x1FFFFFFF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: round,
            side: const BorderSide(color: Color(0x40FFFFFF)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 50),
            shape: RoundedRectangleBorder(borderRadius: round),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}