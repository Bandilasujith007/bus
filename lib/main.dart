import 'package:material_ui/material_ui.dart';
import 'auth.dart';

void main() => runApp(const BusApp());

class BusApp extends StatelessWidget {
  const BusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'College Bus Tracker',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const LoginScreen(),
    );
  }
}
void open(BuildContext context, Widget screen) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

// Screen 1: choose who is using the app
class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('College Bus Tracker')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_bus, size: 96),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => open(context, const StudentScreen()),
              child: const Text('Student / Faculty'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => open(context, const DriverScreen()),
              child: const Text('Driver'),
            ),
          ],
        ),
      ),
    );
  }
}

// Screen 2: map area and stop list (dummy data for now)
class StudentScreen extends StatelessWidget {
  const StudentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track Bus')),
      body: Column(
        children: [
          Container(
            height: 220,
            width: double.infinity,
            color: Colors.grey.shade300,
            alignment: Alignment.center,
            child: const Text('Live map comes here'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: 20,
              itemBuilder: (context, i) => ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text('Stop ${i + 1}'),
                subtitle: const Text('Time: --:--'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Screen 3: driver starts and ends the trip
class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  bool onTrip = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(onTrip ? 'Trip is running' : 'Trip not started'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => setState(() => onTrip = !onTrip),
              child: Text(onTrip ? 'End trip' : 'Start trip'),
            ),
          ],
        ),
      ),
    );
  }
}