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

class BusApp extends StatelessWidget {
  const BusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'College Bus Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorSchemeSeed: blue, scaffoldBackgroundColor: pageColor),
      home: const SplashScreen(),
    );
  }
}